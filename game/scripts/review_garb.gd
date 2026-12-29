class_name ReviewGarb
extends RefCounted
## --check=garb (on --demo=city): what people have on. A woman who fishes, hunts or washes tin is a woman in working
## dress, of every community, grown and old, with the tools of the trade in the same hands as the men. The outfit
## sets (Outfits): the table, the figures of all thirty (none falls back, none is yellow, the grades of one
## community are told apart, no pose breaks the one-mesh rule), and what a villager who owns one wears when: the set by
## day and night, working dress during the day's work at the trades that have one, the set again in the evening and
## all day at a feast. Clothes change on the same figure (what is held, mood, seat and place stay), never where the
## player can see it happen, and never in the player's hand, in an act of a feast, in the sick-bed or with a load.
## The set goes into the save and comes out of it; a save from before loads as it always did.

static var _bad: Array = []

static func _ok(what: String, yes: bool) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		_bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _run(g: Game, secs: float) -> void:
	for k in int(ceil(secs / 0.05)):
		g.agents.tick(0.05)

static func _rig(u: Agents.Unit) -> Anim.Rig:
	return u.node.get_meta(&"rig")

## How many vertices of a figure have (about) this colour.
static func _coloured(mesh: ArrayMesh, c: Color, within := 0.02) -> int:
	var n := 0
	for col: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if absf(col.r - c.r) + absf(col.g - c.g) + absf(col.b - c.b) < within:
			n += 1
	return n

## Has the old one grey hair where the grown one has dark (whatever cloth is over it)?
static func _greyer(old: ArrayMesh, grown: ArrayMesh) -> bool:
	return _coloured(old, Chars.ELDER_HAIR, 0.12) > _coloured(grown, Chars.ELDER_HAIR, 0.12) + 10

## How far two figures are apart in their colours: the share of one (0..1) that is coloured otherwise than the other.
## Each vertex goes into a coarse box of colour; skin, hair and the face are the same on both and count for nothing.
const APART := 0.2
const GILT := 0.08
const POSES := ["idle", "walk", "stroll", "run", "carry", "carry_head", "carry_pole", "carry_log", "sit_bench", "sit_floor", "squat", "sleep",
	"solat", "doa", "incense", "kneel_pray", "aarti", "offer", "miring", "bless", "joget", "kolattam", "sumazau", "magavau", "ngajat", "dance_free",
	"lantern_walk", "paddle_l", "paddle_r", "talk", "eat", "tuak_toast"]

static func _boxes(mesh: ArrayMesh) -> Dictionary:
	var out := {}
	var cols: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for col: Color in cols:
		var k := int(col.r * 5.99) * 36 + int(col.g * 5.99) * 6 + int(col.b * 5.99)
		out[k] = float(out.get(k, 0.0)) + 1.0 / cols.size()
	return out

static func _apart(a: ArrayMesh, b: ArrayMesh) -> float:
	var x := _boxes(a)
	var y := _boxes(b)
	var d := 0.0
	for k: int in x:
		d += absf(float(x[k]) - float(y.get(k, 0.0)))
	for k: int in y:
		if not x.has(k):
			d += float(y[k])
	return d * 0.5

static func _yellow(col: Color) -> bool:
	return col.h > 0.11 and col.h < 0.2 and col.s > 0.55 and col.v > 0.7

## The share of a figure's cloth (all of its surface that is not skin) that is yellow: gold thread, brass, a yellow cloth.
## By area, as the eye has it: a string of small beads is many corners and little cloth.
static func _yellow_share(mesh: ArrayMesh, skin: Color) -> float:
	var arr := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n := 0.0
	var of := 0.0
	for t in range(0, idx.size(), 3):
		var area := (vs[idx[t + 1]] - vs[idx[t]]).cross(vs[idx[t + 2]] - vs[idx[t]]).length() / 6.0
		for k in 3:
			var col := cols[idx[t + k]]
			if absf(col.r - skin.r) + absf(col.g - skin.g) + absf(col.b - skin.b) < 0.02:
				continue
			of += area
			if _yellow(col):
				n += area
	return n / maxf(0.000001, of)

## The meshes that are the person: all that is drawn and skinned to the bones (one: clothes, hair and headgear are in it).
static func _own(n: Node) -> int:
	return _skinned(n)

## How many skinned meshes a person is made of (one).
static func _skinned(n: Node) -> int:
	var k := 0
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).skin != null and (c as MeshInstance3D).visible:
			k += 1
		k += _skinned(c)
	return k

## What is drawn for one person: the meshes that show.
static func _draws(n: Node) -> int:
	var k := 0
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null:
			k += 1
		k += _draws(c)
	return k

## Who lives here, as far as a save and a look can tell: sorted, one line each.
static func _census(a: Agents) -> PackedStringArray:
	var out: PackedStringArray = []
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			out.append("%d %s %s %s %d %d %d %s %s %s" % [u.pid, u.role, u.comm, u.fem, u.variant, u.nm, u.age, u.kind, u.togs, (_rig(u).body.mesh as ArrayMesh).get_instance_id()])
	out.sort()
	return out

static func _camera(m: Node, at: Vector2, zoom: float) -> void:
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = zoom
	m.rig.refresh()

# ---------- the figures ----------

static func _figures() -> void:
	print("the women at work")
	var trades := {"nelayan": "jeti", "pemburu": "pemburu", "pelombong": "lombong"}
	var wrong: PackedStringArray = []
	var seen := {}
	var n := 0
	for trade: String in trades:
		for c: String in D.COMM:
			var woman: String = D.COMM_INFO[c]["f"]
			var man: String = D.COMM_INFO[c]["m"]
			for age in [1, 2]:
				for v in 3:
					n += 1
					var w := Chars._meshes(trade, v, age, "", woman)
					var hers := Chars._meshes(woman, v, age)
					var his := Chars._meshes(trade, v, age, "", man)
					var why := ""
					if not bool(w["female"]) or bool(his["female"]):
						why = "not a woman, or he is one"
					elif w["mesh"] == his["mesh"] or w["mesh"] == Chars._meshes(trade, v, age)["mesh"]:
						why = "the man's figure"
					elif (w["mesh"] as ArrayMesh).get_surface_count() != 1:
						why = "more than one surface"
					elif w["skin"] != hers["skin"] or w["me"] != woman or _coloured(w["mesh"], w["skin"]) < 40:
						why = "not her own face and skin"
					elif seen.has((w["mesh"] as ArrayMesh).get_instance_id()):
						why = "the same figure as another"
					seen[(w["mesh"] as ArrayMesh).get_instance_id()] = true
					# the tools of the trade: in the hands where the man has them
					var fw := Chars.make(trade, v, age, "", woman)
					var fm := Chars.make(trade, v, age, "", man)
					var rw: Anim.Rig = fw.get_meta(&"rig")
					var rm: Anim.Rig = fm.get_meta(&"rig")
					if why == "" and (not rw.female or rw.kind != trade or rw.own != rm.own or rw.own == "" or rw.folk != rm.folk):
						why = "her tool is '%s', his '%s'" % [rw.own, rm.own]
					for what: String in ["@own", "@tool", "@load", "@weapon"]:
						if why == "" and Chars.item_for(rw, what) != Chars.item_for(rm, what):
							why = "%s: '%s', his '%s'" % [what, Chars.item_for(rw, what), Chars.item_for(rm, what)]
					for anim: String in ["idle", "walk", "rod_cast", "mine", "pan", "spear_throw", "carry"]:
						if why == "" and Chars.anim_info(anim).size() > 0:
							Chars.pose(fw, anim, 0.4)
							Chars.pose(fm, anim, 0.4)
							if rw.ids != rm.ids:
								why = "%s: she holds %s, he %s" % [anim, rw.ids, rm.ids]
							elif _draws(fw) != _draws(fm):
								why = "%s: %d things drawn for her, %d for him" % [anim, _draws(fw), _draws(fm)]
					fw.free()
					fm.free()
					if why != "":
						wrong.append("%s %s age %d look %d: %s" % [c, trade, age, v, why])
	_ok("fisher, hunter and miner of every community, grown and old, in three looks: %d women, each a woman of her own face and skin in working dress, one figure of one surface, the tools where the men have them (%s)" % [n, ", ".join(wrong) if not wrong.is_empty() else "none wrong"], wrong.is_empty() and n == 90)
	# a Chinese shopkeeper's dress is the Nyonya's, a woman's already: hers stays hers
	var ny := Chars._meshes("nyonya", 1, 1, "", "cina_f")
	_ok("the Chinese woman who keeps the shop is a Nyonya with her own skin", bool(ny["female"]) and ny["skin"] == Chars._meshes("cina_f", 1)["skin"])
	# nothing changed for anybody else: the old names, the old figures
	var plain := Chars._meshes("petani_f", 1)
	_ok("without a set and in one's own dress the figure is the one it always was (the same mesh by the old name and by the new call)", plain == Chars._meshes("petani_f", 1, 1, "", "petani_f") and plain == Chars._meshes("petani_f", 1, 1, "", "") and Chars._cache.has("petani_f:1:1") and Chars.face_key("petani_f", 1, 1) == "who:petani_f:1:1")

	print("the outfit sets")
	var per := {}
	var built := 0
	var names_ok := true
	for id: String in Outfits.SETS:
		var s: Dictionary = Outfits.SETS[id]
		per["%s %s" % [s["comm"], s["fem"]]] = int(per.get("%s %s" % [s["comm"], s["fem"]], 0)) + 1
		built += int(Outfits.built(id))
		names_ok = names_ok and id == Outfits.id(s["comm"], s["fem"], s["grade"]) and (s["name"] as Array).size() == 3 and str(s["garment"]) != "" and str(s["headgear"]) != ""
		for t: String in s["name"]:
			names_ok = names_ok and t.strip_edges() != ""
	_ok("thirty sets: three grades for the men and the women of each of the five communities, each with a name in three languages, a garment and its headgear (%d sets, %d groups)" % [Outfits.SETS.size(), per.size()], Outfits.SETS.size() == 30 and per.size() == 10 and per.values().min() == 3 and names_ok)
	wrong = []
	seen = {}
	var close: PackedStringArray = []
	var nearest := 1.0
	var figures := 0
	for c: String in D.COMM:
		for fem: bool in [false, true]:
			var kind: String = D.COMM_INFO[c]["f" if fem else "m"]
			for age in [1, 2]:
				for v in 3:
					var own := Chars._meshes(kind, v, age)
					var of_grade: Array = []
					for grade in 3:
						var id := Outfits.id(c, fem, grade)
						var w := Chars._meshes(kind, v, age, id)
						var why := ""
						if not Outfits.built(id) or Outfits.figure(id, kind) != id:
							why = "not built (it falls back)"
						elif w["mesh"] == own["mesh"] or seen.has((w["mesh"] as ArrayMesh).get_instance_id()):
							why = "not a figure of its own"
						elif (w["mesh"] as ArrayMesh).get_surface_count() != 1:
							why = "more than one surface"
						elif w["skin"] != own["skin"] or bool(w["female"]) != fem or _coloured(w["mesh"], w["skin"]) < 40:
							why = "not their own face and skin"
						elif age == 2 and not _greyer(w["mesh"], Chars._meshes(kind, v, 1, id)["mesh"]):
							why = "an elder without grey hair"
						seen[(w["mesh"] as ArrayMesh).get_instance_id()] = true
						figures += 1
						of_grade.append(w["mesh"])
						if why != "":
							wrong.append("%s age %d look %d: %s" % [id, age, v, why])
					# the three grades of one person: told apart by cloth and by headgear, not by a trim alone
					for pair: Array in [[0, 1], [1, 2], [0, 2]]:
						var d := _apart(of_grade[pair[0]], of_grade[pair[1]])
						nearest = minf(nearest, d)
						if d < APART:
							close.append("%s %s age %d look %d, grades %d and %d: %.2f" % [c, "women" if fem else "men", age, v, pair[0], pair[1], d])
	_ok("all thirty sets are figures of their own, none falls back on another: grown and old, in three looks, %d figures of one surface with the wearer's skin, the old ones grey (%s)" % [figures, ", ".join(wrong) if not wrong.is_empty() else "none wrong"], wrong.is_empty() and built == 30 and figures == 180)
	_ok("the three grades of each community's men and of its women are told apart by their cloth: at least %.2f of a figure is coloured otherwise (the nearest two: %.2f; %s)" % [APART, nearest, ", ".join(close) if not close.is_empty() else "none too near"], close.is_empty())
	var yellow: PackedStringArray = []
	var listed := 0
	for id: String in Outfits.SETS:
		for part: String in ["top", "bottom", "cloth"]:
			for hex: String in (Outfits.SETS[id] as Dictionary).get(part, []):
				var col := MB.C(hex)
				listed += 1
				if _yellow(col):
					yellow.append("%s %s %s" % [id, part, hex])
	# and on the figures themselves: how much of one is yellow cloth (gold thread and brass are narrow trim)
	var gilt: PackedStringArray = []
	var most := 0.0
	for id: String in Outfits.SETS:
		var s: Dictionary = Outfits.SETS[id]
		var kind: String = D.COMM_INFO[s["comm"]]["f" if s["fem"] else "m"]
		for v in 3:
			var share := _yellow_share(Chars._meshes(kind, v, 1, id)["mesh"], Chars._meshes(kind, v, 1, id)["skin"])
			most = maxf(most, share)
			if share > GILT:
				gilt.append("%s look %d: %.2f" % [id, v, share])
	_ok("no cloth of a set is yellow, the ruler's colour: none of the %d colours of the table (%s), and on no figure is more than %.2f of the cloth yellow or gold (the most: %.3f; %s)" % [listed, ", ".join(yellow) if not yellow.is_empty() else "none", GILT, most, ", ".join(gilt) if not gilt.is_empty() else "none over"], yellow.is_empty() and gilt.is_empty() and listed == 270)
	# every pose in every set: still the one figure of one surface, and nothing more is drawn than for the same person in everyday dress
	var broke: PackedStringArray = []
	var posed := 0
	var most_drawn := 0
	for id: String in Outfits.SETS:
		var s: Dictionary = Outfits.SETS[id]
		var kind: String = D.COMM_INFO[s["comm"]]["f" if s["fem"] else "m"]
		var worn := Chars.make(kind, 1, 1, id)
		var plain_ := Chars.make(kind, 1, 1)
		var rw: Anim.Rig = worn.get_meta(&"rig")
		var mesh: Mesh = rw.body.mesh
		Chars.pose(worn, "idle", 0.0)
		var base := _draws(worn)   # the figure and its shadow, the hands empty
		for thing: String in rw.ids:
			base -= int(thing != "" and thing != "none")
		for anim: String in POSES:
			if Chars.anim_info(anim).is_empty():
				broke.append("no such pose: " + anim)
				continue
			for t: float in [0.15, 0.6]:
				Chars.pose(worn, anim, t * float(Chars.anim_info(anim).get("len", 1.0)))
				Chars.pose(plain_, anim, t * float(Chars.anim_info(anim).get("len", 1.0)))
				posed += 1
				var held := 0   # what the pose puts in the hands, on the head or beside them
				for thing: String in rw.ids:
					held += int(thing != "" and thing != "none")
				if rw.body.mesh != mesh or (rw.body.mesh as ArrayMesh).get_surface_count() != 1 or _skinned(worn) != 1 or _draws(worn) > base + held:
					broke.append("%s %s: %d drawn (%d with empty hands, %d things held), %d in everyday dress, %d skinned" % [id, anim, _draws(worn), base, held, _draws(plain_), _skinned(worn)])
				most_drawn = maxi(most_drawn, _own(worn))
		worn.free()
		plain_.free()
	_ok("walking, running, carrying, sitting, sleeping, praying, dancing and paddling in every set: %d poses, each still the one figure of one surface (%d skinned mesh), and nothing drawn besides but what the pose puts in the hands (%s)" % [posed, most_drawn, ", ".join(broke) if not broke.is_empty() else "none broke"], broke.is_empty() and most_drawn == 1 and posed == 30 * POSES.size() * 2)
	_ok("a set is only for its own people, and children keep their own dress", Outfits.figure("cina_f_good", "petani_f") == "" and Chars._meshes("petani_f", 0, 1, "cina_f_good") == Chars._meshes("petani_f", 0) and Chars._meshes("petani_f", 0, 0, "melayu_f_good") == Chars._meshes("petani_f", 0, 0))

# ---------- in the kampung ----------

## Somebody for the part: of this community, a woman or a man, grown, free, with a house that has a door.
static func _pick(g: Game, comm: String, fem: bool, taken: Array) -> Agents.Unit:
	var a := g.agents
	for housed: bool in [true, false]:
		for u in a.folk:
			if u.comm == comm and u.fem == fem and u.age == 1 and not taken.has(u) and u.ill <= 0.0 and u.director == null and not u.led and (not housed or a.has_door(u.home)):
				return u
	return null

## Gives them this work as the game does (Agents.sync dresses them for it).
static func _work(g: Game, u: Agents.Unit, id: String) -> bool:
	var a := g.agents
	var b: Game.Bld = null
	for q in g.blds:
		if q.id == id and q.workers > 0:
			b = q
	if b == null:
		return false
	for o in a.folk:   # (somebody else leaves that post, so that the next sync lets them keep it)
		if o.work == b and o != u:
			a._quit(o)
			break
	if u.work != null:
		a._quit(u)
	a._hire(u, b)
	a._reskin(u, a._kind(u))
	return u.work == b

## One more of them at the same work, beside whoever is there (for the pictures).
static func _beside(g: Game, u: Agents.Unit, mate: Agents.Unit) -> void:
	var a := g.agents
	for o in a.folk:
		if o.work == mate.work and o != mate and o != u:
			a._quit(o)
			break
	if u.work != null:
		a._quit(u)
	a._hire(u, mate.work)
	a._reskin(u, a._kind(u))
	u.slot = 1 - mate.slot if mate.slot < 2 else 0

static func _calm(g: Game) -> void:
	g.peace = true
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.fest.stop_all(true)
	g.fest.today = {}

static func _shoot(m: Node, name_: String) -> void:
	Engine.time_scale = 0.02   # (drawn in software a frame takes long: the kampung stands nearly still meanwhile)
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await RenderingServer.frame_post_draw
	var path := str(m.arg("shot")).replace(".png", "_%s.png" % name_) if name_ != "" else str(m.arg("shot"))
	m.get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	print("GARB picture ", path)

## With a window, --shot=<file> and --pick=<what>: pictures instead of the check.
##   jeti, pemburu, lombong   a woman of that trade at her work beside a man of it (--who=<community> for hers,
##                            --wait=<seconds> first, --until=back for the hunters at their lodge, --then=follow for the player's own view)
##   card                     the card of a villager who has a set on (--who, --sex=m, --n=<grade>, --then=work for one who is at work; --lang as usual)
##   door                     the end of work with the camera close: home, in by the door, out in the set (<file>_1..5.png)
##   evening                  six neighbours in their sets before the Palace
##   street                   an evening before the Palace: all five communities in their sets, in threes (--t=<hour>, --dx/--dz where, as the camera
##                            sees it: to the right and away, --cols=<threes in a row>, --zoom, --alone=1 for nobody else in it)
static func _film(m: Node, what: String) -> void:
	var g: Game = m.game
	var a := g.agents
	RenderingServer.render_loop_enabled = false   # (drawn in software a frame takes seconds)
	_calm(g)
	g.sky.t = 0.22
	m.rig.enabled = false
	m.rig._has_goal = false
	m.ui.visible = what == "card"
	var zoom := float(m.arg("zoom", "4.6"))
	var comm: String = m.arg("who", "melayu")
	if what in ["jeti", "pemburu", "lombong"]:
		var w := _pick(g, comm if D.may_work(comm, what) else "melayu", true, [])
		var man := _pick(g, "melayu" if comm != "melayu" else "cina", false, [w])
		if w == null or man == null or not _work(g, w, what):
			print("GARB nobody for ", what)
			return
		_beside(g, man, w)
		var b := w.work
		for u: Agents.Unit in [w, man]:
			u.pos = g.door(b) + Vector2(0.4 if u == w else -0.4, 0.6)
			u.path = PackedVector2Array()
			u.state = "idle"
			u.timer = 0.0
			u.node.visible = true
		var secs := float(m.arg("wait", "14"))
		var t := 0.0
		while t < secs:
			a.tick(0.05)
			t += 0.05
		while m.arg("until") == "back" and t < 600.0 and not (t > 30.0 and w.pos.distance_to(g.door(b)) < 3.0 and man.pos.distance_to(g.door(b)) < 3.0 and w.path.is_empty() and man.path.is_empty()):
			a.tick(0.05)   # (the hunters: until both are back at the lodge)
			t += 0.05
		var mid := (w.pos + man.pos) * 0.5 if w.pos.distance_to(man.pos) < zoom * 0.9 else w.pos
		_camera(m, mid, zoom)
		await _frames(m, 3)
		_camera(m, mid, zoom)
		if m.arg("then") == "follow":   # as the player sees her who follows her: the window through whatever stands before her
			m.ui.visible = true
			m.rig.enabled = true
			m.walk.open(w)
			m.walk.follow()
			Engine.time_scale = 0.25
			await _frames(m, 150)
			Engine.time_scale = 1.0
			m.rig.zoom = zoom
		print("GARB %s: she %s (%s, %s, %s) at %s, he %s (%s, %s) at %s" % [what, w.kind, a._own_kind(w), w.anim, w.state, w.pos, man.kind, man.anim, man.state, man.pos])
		await _shoot(m, "")
	elif what == "card":
		var u := _pick(g, comm, m.arg("sex", "f") == "f", [])
		if m.arg("then") == "work":   # the other line: a fisher at work, the set waits
			_work(g, u, "jeti")
		elif u.work != null and Agents.WORK_DRESS.has(u.work.id):
			a._quit(u)
		a.give_garb(u, Outfits.id(u.comm, u.fem, int(m.arg("n", "1"))), true)
		var free := a.open_near(g.door(g.find("istana")) + Vector2(0, 1.5), 2.5)
		u.pos = free if free != Vector2.INF else g.door(g.find("istana")) + Vector2(0.4, 1.2)
		u.path = PackedVector2Array()
		u.state = "idle"
		u.node.visible = true
		u.timer = 30.0
		_camera(m, u.pos + Vector2(0.0, 0.6), zoom)
		for k in 10:
			a.tick(0.05)
		m.walk.open(u)
		Engine.time_scale = 0.02
		RenderingServer.render_loop_enabled = true
		for k in 24:   # (the portrait is drawn in its own time)
			await RenderingServer.frame_post_draw
		print("GARB card of %s: %s, wearing '%s', lines %s" % [a.name_of(u), u.kind, u.togs, m.walk.about(u)])
		await _shoot(m, "")
	elif what == "door":
		var x := _pick(g, comm, true, [])
		if x == null or not _work(g, x, "jeti"):
			return
		a.give_garb(x, Outfits.id(x.comm, true, int(m.arg("n", "1"))), true)
		var start: Vector2 = a.open_near(g.door(x.home) + Vector2(0, 3.5), 2.0)
		x.pos = start if start != Vector2.INF else g.door(x.home) + Vector2(0.5, 3.0)
		x.path = PackedVector2Array()
		x.state = "idle"
		x.node.visible = true
		g.sky.t = 0.3
		_run(g, 0.4)
		g.sky.t = float(m.arg("t", "0.505"))
		m.ui.visible = true   # as the player sees her who follows her: the window through whatever stands before her
		m.rig.enabled = true
		m.walk.open(x)
		m.walk.follow()
		var shots := 0
		var at := {}   # what has been pictured
		var secs := 0.0
		var since := 0.0
		while secs < 150.0 and shots < 6:
			await m.get_tree().process_frame   # (the kampung runs by itself)
			var dt: float = m.get_process_delta_time()
			secs += dt
			since += dt
			m.rig.zoom = zoom
			var now := ""
			if x.state == "change" and since > 2.5:
				now = "home"
			elif x.state == "enter" and x.door == 1 and x.timer < 0.45:
				now = "in"
			elif x.state == "exit" and x.door == 0 and x.node.visible and x.shrink > 0.8:
				now = "out"
			elif x.state == "exit" and x.door == 1 and x.timer < 0.45:
				now = "shut"
			elif x.state == "exit" and x.door == 2 and x.lift < 0.12:
				now = "steps"
			elif at.has("steps") and x.state != "exit" and since > 1.6:
				now = "away"
			if now != "" and not at.has(now):
				at[now] = true
				since = 0.0
				shots += 1
				print("GARB door %d %s: %s over %s, state %s, watched %s, %.1f s, %d changes seen" % [shots, now, x.togs, x.kind, x.state, a.watched(x), secs, a.garb_pops])
				await _shoot(m, "%d" % shots)
	elif what == "evening":
		var ist := g.find("istana")
		var k := 0
		var mid := Vector2.ZERO
		for c: String in ["melayu", "cina"]:
			for fem: bool in [false, true]:
				for grade in 3:
					var u := _pick(g, c, fem, [])
					if u == null:
						continue
					for o in a.folk:   # (the same person only once)
						if o.comm == c and o.fem == fem and o.age == 1 and o.garb == "" and o.director == null:
							u = o
							break
					if u.work != null:
						a._quit(u)
					a.give_garb(u, Outfits.id(c, fem, grade), true)
					# two rows on the open pavement: the men behind, the women before them
					u.pos = g.door(ist) + Vector2(float(m.arg("dx", "-3.4")), float(m.arg("dz", "4.0"))) + Vector2(0.8 * ((k % 3) + (3 if c == "cina" else 0)) - (0.4 if fem else 0.0), 0.0) + Vector2(-0.6, 0.6) * (1.0 if fem else 0.0)
					u.path = PackedVector2Array()
					u.state = "idle"
					u.timer = 60.0
					u.node.visible = true
					u.node.rotation.y = 0.0
					mid += u.pos
					k += 1
		g.sky.t = float(m.arg("t", "0.3"))
		_run(g, 0.1)
		_camera(m, mid / maxf(k, 1.0), zoom)
		await _frames(m, 3)
		_camera(m, mid / maxf(k, 1.0), zoom)
		print("GARB evening: %d in their sets" % k)
		await _shoot(m, "")
	elif what == "street":
		# an evening in the street before the Palace: neighbours of all five communities in their sets, three grades of the
		# men and of the women of each where so many live here, standing together in threes, talking, or strolling by
		var ist := g.find("istana")
		var taken: Array = []
		var per := {}
		for grade in 3:
			for fem: bool in [false, true]:
				for c: String in D.COMM:
					var u: Agents.Unit = null
					for o in a.folk:
						if o.comm == c and o.fem == fem and o.age == (2 if grade == 2 and m.arg("old") != "" else 1) and o.garb == "" and o.director == null and o.ill <= 0.0 and not o.led and not taken.has(o):
							u = o
							break
					if u == null:
						continue
					taken.append(u)
					per[c] = int(per.get(c, 0)) + 1
					if u.work != null:
						a._quit(u)
					a.give_garb(u, Outfits.id(c, fem, grade), true)
		# threes of different people: whoever comes next in a round of the communities
		var order: Array = []
		for k in taken.size():
			order.append(taken[(k * 7) % taken.size()] if taken.size() % 7 != 0 else taken[k])
		# laid out as the camera sees it: rows across the picture, the second row behind the first and half a step aside
		_camera(m, g.door(ist), zoom)
		await _frames(m, 2)
		var cam: Camera3D = m.get_viewport().get_camera_3d()
		var rt := Vector2(cam.global_transform.basis.x.x, cam.global_transform.basis.x.z).normalized()
		var fw := Vector2(-cam.global_transform.basis.z.x, -cam.global_transform.basis.z.z).normalized()
		var o0: Vector2 = g.door(ist) + rt * float(m.arg("dx", "-4.5")) + fw * float(m.arg("dz", "-6.0"))
		var cols := int(m.arg("cols", "5"))
		var rows := ceili(ceilf(order.size() / 3.0) / cols)
		var centres: Array = []
		for gi in ceili(order.size() / 3.0):
			var c0 := o0 + rt * (2.0 * ((gi % cols) - (cols - 1) * 0.5) + (0.9 if (gi / cols) % 2 == 1 else 0.0)) + fw * (1.8 * ((gi / cols) - (rows - 1) * 0.5))
			var free := a.open_near(c0, 1.4)
			centres.append(free if free != Vector2.INF else c0)
		for k in order.size():
			var u: Agents.Unit = order[k]
			var ang := TAU * (k % 3) / 3.0 + 0.5 + 0.7 * (k / 3)
			u.pos = (centres[k / 3] as Vector2) + Vector2(cos(ang), sin(ang)) * 0.42
			u.path = PackedVector2Array()
			u.state = "idle"
			u.timer = 600.0
			u.node.visible = true
		g.sky.t = float(m.arg("t", "0.53"))
		_run(g, 0.1)
		if m.arg("alone") != "":   # only they: whoever else is about steps out of the picture
			for l: Array[Agents.Unit] in [a.folk, a.kin]:
				for o: Agents.Unit in l:
					if not taken.has(o) and is_instance_valid(o.node):
						o.node.visible = false
		for k in order.size():
			var u: Agents.Unit = order[k]
			var to := (centres[k / 3] as Vector2) - u.pos
			u.node.rotation.y = atan2(to.x, to.y)
			u.anim = ["talk", "listen", "laugh", "listen", "talk", "idle", "wave", "listen", "talk"][(k * 2 + k / 3) % 9]
			Chars.set_seed(u.node, 0)
			Chars.pose(u.node, u.anim, 0.4 + 0.37 * k)
		var mid := o0
		_camera(m, mid, zoom)
		await _frames(m, 3)
		_camera(m, mid, zoom)
		print("GARB street: %d in their sets (%s)" % [order.size(), per])
		await _shoot(m, "")

static func check(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	_bad = []
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "" and m.arg("pick") != "":
		await _film(m, m.arg("pick"))
		return
	_figures()

	print("in the kampung")
	_calm(g)
	g.sky.t = 0.2
	_camera(m, Vector2(2, 2), 40.0)   # far off: nobody is being watched
	await _frames(m, 3)
	_run(g, 2.0)
	var before := _census(a)
	var old_save: Dictionary = JSON.parse_string(g.save_text())

	# the women at work, in the game: each trade, a woman of each community that lives here
	var taken: Array = []
	var tried := 0
	var wrong: PackedStringArray = []
	for id: String in ["jeti", "pemburu", "lombong"]:
		for c: String in D.COMM:
			var u := _pick(g, c, true, [])
			if u == null or not D.may_work(c, id) or g.find(id) == null:
				continue
			var was := u.work
			var node := u.node
			var own := a._own_kind(u)
			var skin: Color = Chars._meshes(own, u.variant, u.age)["skin"]
			if not _work(g, u, id):
				continue
			tried += 1
			var r := _rig(u)
			var d := Chars._meshes(u.kind, u.variant, u.age, "", own)
			if u.kind == own or not r.female or u.node != node or r.body.mesh != d["mesh"] or d["skin"] != skin or not is_instance_valid(node):
				wrong.append("%s at %s: kind %s, woman %s" % [c, id, u.kind, r.female])
			if Walk.face_key(u) != Chars.face_key(u.kind, u.variant, u.age, "", own) or not Walk.face_key(u).ends_with(":" + own):
				wrong.append("%s at %s: her portrait is %s" % [c, id, Walk.face_key(u)])
			a._quit(u)
			if was != null:
				a._hire(u, was)
			a._reskin(u, a._kind(u))
			if u.kind != (own if was == null or not ["jeti", "pemburu", "lombong", "kedai"].has(was.id) else u.kind) or u.node != node:
				wrong.append("%s back from %s: %s" % [c, id, u.kind])
	_ok("given the work in the game, %d women of the communities here are women in the dress of the trade, on the figure they had, and their portrait is theirs (%s)" % [tried, ", ".join(wrong) if not wrong.is_empty() else "none wrong"], wrong.is_empty() and tried >= 3)

	# --- somebody who owns a set ---
	var x := _pick(g, "melayu", true, taken)    # a fisherwoman: work clothes by day
	taken.append(x)
	var y := _pick(g, "melayu", false, taken)   # a man without such a trade: the set all day
	taken.append(y)
	if x == null or y == null or not _work(g, x, "jeti"):
		_ok("a Malay woman with a house for the jetty and a Malay man are found in the demo kampung", false)
		print("GARB %d wrong: %s" % [_bad.size(), ", ".join(_bad)])
		return
	if y.work != null and Agents.WORK_DRESS.has(y.work.id):
		a._quit(y)
		a._reskin(y, a._kind(y))
	var xs := "melayu_f_good"
	var ys := "melayu_m_fine"
	var x_node := x.node
	var y_node := y.node
	var y_mesh: Mesh = _rig(y).body.mesh
	var y_skin: Color = Chars._meshes(y.kind, y.variant, y.age)["skin"]
	var y_surfaces := RenderingServer.mesh_get_surface_count(y_mesh.get_rid())
	# what he holds, how he feels, how he sits and where he stands
	Chars.set_item(y.node, "r", "fan")
	Chars.set_mood(y.node, "happy")
	Chars.set_seat(y.node, "stool")
	Chars.pose(y.node, "idle", 0.3)
	var y_draws := _draws(y.node)
	var y_at := y.node.global_transform
	var y_seed := _rig(y).seed
	var y_ids := _rig(y).ids.duplicate()
	a.garb_pops = 0
	a.give_garb(y, ys)
	a.give_garb(x, xs)
	var ry := _rig(y)
	var set_mesh: Dictionary = Chars._meshes(y.kind, y.variant, y.age, ys)
	_ok("given a set with the camera far off, he has it on at once: the same figure in the scene, another mesh (%s, %s)" % [y.togs, y.kind], y.togs == ys and y.garb == ys and y.node == y_node and is_instance_valid(y_node) and ry.body.mesh == set_mesh["mesh"] and ry.body.mesh != y_mesh and y.kind == a._own_kind(y))
	Chars.pose(y.node, "idle", 0.3)
	_ok("he keeps what he holds (%s), his mood (%s), his seat (%d) and his place; his face and skin are his own" % [ry.ids[0], ry.mood, ry.sit], ry.fixed[0] == "fan" and ry.ids == y_ids and ry.mood == "happy" and ry.sit == Anim.STOOL and y.node.global_transform.is_equal_approx(y_at) and ry.seed == y_seed and set_mesh["skin"] == y_skin and set_mesh["me"] == y.kind and not bool(set_mesh["female"]))
	_ok("one mesh of one surface is drawn for him as before (%d things drawn, %d before; %d surface)" % [_draws(y.node), y_draws, ry.body.mesh.get_surface_count()], _draws(y.node) == y_draws and ry.body.mesh.get_surface_count() == y_surfaces and y_surfaces == 1 and ry.body.material_override == null and ry.body.mesh.surface_get_material(0) == y_mesh.surface_get_material(0))
	Chars.set_item(y.node, "r", "")
	Chars.set_mood(y.node, "")
	Chars.set_seat(y.node, "")
	_ok("the fisherwoman is given one during her working day: work clothes win (%s, set on: '%s'), and the set is hers (%s)" % [x.kind, x.togs, x.garb], x.kind == "nelayan" and x.togs == "" and x.garb == xs and a.dressed(x) and _rig(x).female)

	# the card and the portrait
	var lines: PackedStringArray = []
	var card_ok := true
	var lang := L.lang
	for k in 3:
		L.lang = k
		var mine := ""
		var hers := ""
		for e: Array in m.walk.about(y):
			if e[0] == "garb":
				mine = e[1]
		for e: Array in m.walk.about(x):
			if e[0] == "garb":
				hers = e[1]
		lines.append(mine)
		card_ok = card_ok and mine == L.t("garb_on", [Outfits.name_of(ys)]) and mine.contains(str(Outfits.SETS[ys]["name"][k])) and hers == L.t("garb_later", [Outfits.name_of(xs)]) and mine != hers
	L.lang = 1
	card_ok = card_ok and lines[1] == "Wearing: Silk coat and keris" and lines[0] != lines[1] and lines[1] != lines[2] and lines[0] != lines[2]
	L.lang = lang
	var none := true
	for u in a.folk:
		if u.garb == "":
			for e: Array in m.walk.about(u):
				none = none and e[0] != "garb"
	_ok("his card says what he wears in three languages (%s), hers that it waits for the end of work; nobody without a set has the line; the icon is drawn" % " / ".join(lines), card_ok and none and Glyphs.has("garb"))
	var keys: Array = m.thumbs.all_keys()
	var baked_w := 0
	var baked_s := 0
	for key: String in keys:
		var p := key.split(":")
		if p[0] == "who" and p.size() == 6:
			baked_w += int(p[4] == "" and Outfits.WORK.has(p[1]))
			baked_s += int(p[4] != "")
	_ok("his portrait is of him in the set (%s), hers of her at work (%s); the portraits of the women at work (%d) and of the sets (%d) are among those made when the game is built" % [Walk.face_key(y), Walk.face_key(x), baked_w, baked_s],
		Walk.face_key(y) == "who:%s:%d:%d:%s:" % [y.kind, posmod(y.variant, VillageDress.count(y.kind, y.age)) % 3, y.age, ys] and keys.has(Walk.face_key(y)) and keys.has(Walk.face_key(x)) and m.thumbs._known(Walk.face_key(y)) and baked_w == 90 and baked_s == 180)

	# by day and in the evening, out of sight
	_run(g, 1.0)
	_ok("by day, the camera far off: she works in working dress, he wears the set", x.kind == "nelayan" and x.togs == "" and y.togs == ys)
	g.sky.t = 0.53
	_run(g, 1.5)
	_ok("in the evening she has the set on (%s over %s), on the same figure, a woman with her own skin" % [x.togs, x.kind], x.togs == xs and x.kind == "petani_f" and x.node == x_node and _rig(x).female and Chars._meshes(x.kind, x.variant, x.age, xs)["skin"] == Chars._meshes("petani_f", x.variant, x.age)["skin"] and _rig(x).body.mesh == Chars._meshes(x.kind, x.variant, x.age, xs)["mesh"])
	g.sky.t = 0.2
	_run(g, 1.5)
	_ok("next working day she is in working dress again (%s)" % x.kind, x.kind == "nelayan" and x.togs == "")
	g.fest.today = Festival.entry("raya")
	_run(g, 1.5)
	_ok("on the day of her people's feast she wears the set all day (%s at the hour %.2f), and he his" % [x.togs, g.sky.t], x.togs == xs and y.togs == ys and a.dressed(x))
	g.fest.today = Festival.entry("cny")
	_run(g, 1.5)
	_ok("on the feast of other people she works in working dress (%s)" % x.kind, x.kind == "nelayan" and x.togs == "")
	g.fest.today = {}
	_ok("none of these changes was where the player could see it (%d seen)" % a.garb_pops, a.garb_pops == 0)

	# never before the player's eyes: the camera close to her as the day's work ends
	g.sky.t = 0.3
	_run(g, 3.0)
	var start: Vector2 = a.open_near(g.door(x.home), 5.0)
	x.pos = start if start != Vector2.INF else g.door(x.home) + Vector2(0.5, 3.0)
	x.path = PackedVector2Array()
	x.state = "idle"
	_camera(m, x.pos, 5.0)
	await _frames(m, 2)
	_camera(m, x.pos, 5.0)
	g.sky.t = 0.3
	_run(g, 0.5)
	var near0 := a.watched(x)
	g.sky.t = 0.51
	var held := 0          # steps she was watched in working dress after the end of work
	var states := {}
	var hidden := 0
	var seen_swap := 0
	var secs := 0.0
	var was_togs := x.togs
	while secs < 240.0 and not (x.togs == xs and x.state != "exit" and x.state != "enter"):
		_camera(m, x.pos, 5.0)   # the camera goes with her
		var w := a.watched(x)
		a.tick(0.05)
		g.sky.t = 0.51           # (the evening stands still for as long as she needs)
		secs += 0.05
		states[x.state] = true
		hidden += int(not x.node.visible)
		if x.togs == "" and w:
			held += 1
		if x.togs != was_togs and w and x.node.visible:
			seen_swap += 1
		was_togs = x.togs
	_ok("the camera close to her at the end of work: she is watched (%s), keeps her working dress while she is (%d steps), goes home (%s), in by the door, and comes out in the set after %.0f s; the change itself was behind the door (%d steps out of sight, %d changes seen)" % [near0, held, ", ".join(states.keys()), secs, hidden, seen_swap],
		near0 and held > 20 and x.togs == xs and states.has("change") and states.has("enter") and states.has("exit") and hidden > 0 and seen_swap == 0 and a.garb_pops == 0 and x.node == x_node)
	_ok("after it she is on her feet at her own door and goes on with her evening (%s, lift %.2f, shrink %.2f)" % [x.state, x.lift, x.shrink], x.node.visible and x.shrink == 1.0 and not x.swap and x.pos.distance_to(g.door(x.home)) < 6.0)

	# and where a change may never be
	_camera(m, Vector2(2, 2), 40.0)
	await _frames(m, 2)
	g.sky.t = 0.3
	_run(g, 0.3)   # (she is in the set, and should be in working dress: only the reasons below keep her from it)
	var kept: PackedStringArray = []
	var st := x.state
	for why: String in ["led", "director", "lying", "pack", "rite", "greeting", "haul"]:
		match why:
			"led": x.led = true
			"director": x.director = g.fest
			"lying": x.lying = true
			"pack": x.pack = "padi"
			"rite": x.rite = "cium"
			"greeting": x.gr = 1.0
			"haul": x.state = "haul"
		if a._change(x) or x.togs != xs:
			kept.append(why)
		x.led = false
		x.director = null
		x.lying = false
		x.pack = ""
		x.rite = ""
		x.gr = 0.0
		x.state = st
	_ok("no change in the player's hand, in an act of a feast, in the sick-bed, with a load, in a custom or a greeting (%s)" % [", ".join(kept) if not kept.is_empty() else "none happened"], kept.is_empty() and x.togs == xs)
	var changed: bool = a._change(x)
	_ok("free again and out of sight, she changes for work (%s)" % x.kind, changed and x.kind == "nelayan" and x.togs == "")
	_camera(m, y.pos, 5.0)
	await _frames(m, 2)
	_camera(m, y.pos, 5.0)
	y.node.visible = true
	_run(g, 0.2)
	_camera(m, y.pos, 5.0)
	a._survey(0.0)
	var y_watched := a.watched(y)
	a.give_garb(y, "melayu_m_plain")
	_ok("a new set given while the camera is on him (%s) is not on him yet (%s)" % [y_watched, y.togs], y_watched and y.togs == ys and y.garb == "melayu_m_plain" and not a.dressed(y) and a.garb_pops == 0)
	a.give_garb(y, ys, true)
	_camera(m, Vector2(2, 2), 40.0)
	await _frames(m, 2)

	# children and elders
	var kid: Agents.Unit = null
	var elder: Agents.Unit = null
	for u in a.kin:
		if u.age == 0 and kid == null:
			kid = u
		if u.age == 2 and u.comm in ["melayu", "cina"] and elder == null:
			elder = u
	if kid != null:
		var km: Mesh = _rig(kid).body.mesh
		a.give_garb(kid, Outfits.id(kid.comm, kid.fem, 1), true)
		_ok("a child is given nothing: its own dress, and no set to its name", kid.garb == "" and kid.togs == "" and _rig(kid).body.mesh == km)
	var es := ""
	if elder != null:
		es = Outfits.id(elder.comm, elder.fem, 1)
		var en := elder.node
		a.give_garb(elder, es, true)
		_ok("an elder at home wears a set too: grey, and on the same figure (%s)" % es, elder.togs == es and elder.node == en and _rig(elder).body.mesh == Chars._meshes(elder.kind, elder.variant, 2, es)["mesh"] and _rig(elder).age == 2)
	_ok("a child and an elder of the family are in the demo kampung", kid != null and elder != null)
	y.age = 2   # he grows old in his set (Hayat makes him again)
	Chars.set_mood(y.node, "happy")
	a.relook(y)
	_ok("grown old, he is made again in the same set, grey, with the same mood", y.togs == ys and _rig(y).age == 2 and _rig(y).mood == "happy" and _rig(y).body.mesh == Chars._meshes(y.kind, y.variant, 2, ys)["mesh"] and _greyer(_rig(y).body.mesh, Chars._meshes(y.kind, y.variant, 1, ys)["mesh"]))
	Chars.set_mood(y.node, "")
	y.age = 1
	a.relook(y)

	# --- the save ---
	print("the save")
	var d: Dictionary = JSON.parse_string(g.save_text())
	var rows := 0
	var with := 0
	for e: Array in d["folk"]:
		rows += int(e.size() == 13 and typeof(e[12]) == TYPE_STRING)
		with += int(e.size() == 13 and str(e[12]) != "")
	var krows := 0
	var kwith := 0
	for e: Array in d["kin"]:
		krows += int(e.size() == 10 and typeof(e[9]) == TYPE_STRING)
		kwith += int(e.size() == 10 and str(e[9]) != "")
	_ok("the set is one more field at the end of each villager's record: %d of %d villagers, %d of %d of the family, %d and %d of them with a set" % [rows, (d["folk"] as Array).size(), krows, (d["kin"] as Array).size(), with, kwith],
		rows == (d["folk"] as Array).size() and krows == (d["kin"] as Array).size() and with == 2 and kwith == int(elder != null) and rows > 10)
	var xp := x.pid
	var yp := y.pid
	var ep := elder.pid if elder != null else -1
	g.sky.t = 0.3
	a.clear_all()
	a.remember(d)
	g.recompute()
	_run(g, 0.5)
	var x2: Agents.Unit = null
	var y2: Agents.Unit = null
	var e2: Agents.Unit = null
	var others := 0
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			if u.pid == xp:
				x2 = u
			elif u.pid == yp:
				y2 = u
			elif u.pid == ep:
				e2 = u
			elif u.garb != "" or u.togs != "":
				others += 1
	_ok("saved and loaded by day: he has his set on (%s), she owns hers and is in working dress (%s, %s), the elder at home wears theirs, nobody else has one" % [y2.togs if y2 != null else "gone", x2.garb if x2 != null else "gone", x2.kind if x2 != null else ""],
		x2 != null and y2 != null and y2.garb == ys and y2.togs == ys and _rig(y2).body.mesh == Chars._meshes(y2.kind, y2.variant, y2.age, ys)["mesh"] and x2.garb == xs and x2.togs == "" and x2.kind == "nelayan" and _rig(x2).female and (elder == null or (e2 != null and e2.togs == es)) and others == 0)
	g.sky.t = 0.53
	a.clear_all()
	a.remember(d)
	g.recompute()
	_run(g, 0.5)
	x2 = null
	for u in a.folk:
		if u.pid == xp:
			x2 = u
	_ok("loaded in the evening she has it on (%s)" % [x2.togs if x2 != null else "gone"], x2 != null and x2.togs == xs and x2.kind == "petani_f")
	# a save from before there were sets: the same people in the same clothes
	var trimmed := 0
	for e: Array in old_save["folk"]:
		e.resize(12)
		trimmed += 1
	for e: Array in old_save["kin"]:
		e.resize(9)
	g.sky.t = 0.2
	a.clear_all()
	a.remember(old_save)
	g.recompute()
	_run(g, 0.5)
	var after := _census(a)
	var diff := 0
	for k in mini(before.size(), after.size()):
		diff += int(before[k] != after[k])
	if diff > 0:
		for k in mini(before.size(), after.size()):
			if before[k] != after[k]:
				print("    was %s\n    now %s" % [before[k], after[k]])
				break
	var bare := 0
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			bare += int(u.garb == "" and u.togs == "")
	_ok("a save from before the sets (%d records cut back to their old length) loads as it did: the same %d people in the same clothes and figures (%d differ), nobody with a set" % [trimmed, after.size(), diff],
		diff == 0 and before.size() == after.size() and bare == after.size() and trimmed > 10)
	_ok("nothing changed before the player's eyes in all of this (%d)" % a.garb_pops, a.garb_pops == 0)
	print("GARB all well" if _bad.is_empty() else "GARB %d wrong: %s" % [_bad.size(), ", ".join(_bad)])
