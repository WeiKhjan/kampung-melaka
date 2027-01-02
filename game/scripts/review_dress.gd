class_name ReviewDress
extends RefCounted
## Review and check of the cloth stall (ClothStall): what is sold there, to whom, and what it does for the kampung.
##   --stall=<step>[,<plain>,<dyed>,<fine>]   for a picture: a stall in the middle of the kampung, staffed, with so much
##                       cloth, and the first customer held at that step: look, unroll, measure, offer, tie, show
##                       (unroll:0.6 = when 0.6 of it is over); "stock": nobody at the counter; "run": left to itself;
##                       "eve": the day before the feast of the largest community; "ship": the keeper on the way back
##   --stall=worn,<0..1> that share of the grown people in bought sets, as after some days with a stall ("worn,0": none);
##                       "worn,0.8,18": and 18 of them stood about before the palace
##   --stall=week,7,18   seven whole days with loom, Dye Yard and stall at work, then 18 people of the first day before
##                       the palace; and <picture>_day1.png: the same people there before it all (--wait=99999 --steady=20)
##   --stall=panel       the panel of the stall; --stall=who: the card of somebody in a bought set;
##                       --stall=card: a villager one walks as, at the stall, with the sets on offer
##   --check=dress       everything above as rules (see the parts below)


static var _bad := 0
static var _stock: Array[int] = [6, 6, 4]
static var _froze := false

static func _ok(good: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1

# ---------- the scene ----------

## The stall, standing at once: the one there is, or a new one on the nearest free ground to the palace.
static func put(g: Game, near := 5.0, id := ClothStall.ID) -> Game.Bld:
	var b := g.find(id)
	if b != null:
		return b
	var home: Vector3 = g.find("istana").center() if g.find("istana") != null else Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	var best := Vector2i(-1, -1)
	var far := 1e9
	for i in range(2, Terrain.N - 4):
		for j in range(2, Terrain.N - 5):
			var d := Vector2(i + 1 - home.x, j + 1 - home.z).length()
			if d < far and d > near and g.can_place(id, i, j) == "" and g.can_place(id, i, j + 2) == "":
				far = d
				best = Vector2i(i, j)
	return ReviewWood.built(g, id, best) if best.x >= 0 else null

static func fill(b: Game.Bld, l: Array[int]) -> void:
	for k in 3:
		b.stock[D.STALL_GOODS[k]] = float(l[k])

## Its keeper behind the counter at once.
static func keep(g: Game, b: Game.Bld) -> Agents.Unit:
	var lies := b.stock.duplicate()
	ReviewWood.staff(g, b)
	b.stock = lies   # (staffed, but with the cloth it had)
	g.agents.sync()
	for u in g.agents.folk:
		if u.work == b:
			g.agents._leave_place(u)
			u.pos = g.agents._world(b, ClothStall.KEEPER.x, ClothStall.KEEPER.y)
			u.node.position = Vector3(u.pos.x, u.node.position.y, u.pos.y)
			u.node.visible = true
			u.path = PackedVector2Array()
			u.pi = 0
			u.walking = false
			u.lift = 0.0
			u.timer = 0.0
			u.state = "work"
			u.beat = null
			return u
	return null

## Free people with nothing in hand, stood near the stall's front: as many as asked for. `who` picks them.
static func near(g: Game, b: Game.Bld, n: int, who := Callable()) -> Array[Agents.Unit]:
	var out: Array[Agents.Unit] = []
	var a = g.agents
	for l: Array[Agents.Unit] in [a.kin, a.folk]:
		for u in l:
			if out.size() >= n or not ClothStall.buys(u) or u.work == b or u.director != null or u.led or u.ill > 0.0 or u.held or g.selling.of(u) != null or (who.is_valid() and not who.call(u)):
				continue
			if u.role == "villager" and u.work != null and g.on_shift(u.work):
				continue
			calm(g, u, a.clear_spot(g.door(b) + Vector2(-1.5 + out.size() * 0.7, 0.8 + 0.3 * (out.size() % 2))))
			out.append(u)
	return out

static func calm(g: Game, u: Agents.Unit, at: Vector2) -> void:
	var a = g.agents
	if u.role == "kin":
		a.kith._leave_scene(u)
	a._leave_place(u)
	u.pos = at
	u.node.position = Vector3(at.x, u.node.position.y, at.y)
	u.path = PackedVector2Array()
	u.pi = 0
	u.pack = ""
	u.node.visible = true
	u.walking = false
	u.lying = false
	u.lift = 0.0
	u.gr = 0.0
	u.state = "idle"
	u.timer = 6.0

static func _dry(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 99999.0

## The day before the great feast of `comm`, in the afternoon.
static func eve(g: Game, comm: String, t := 0.42) -> bool:
	for k in range(1, 70):
		var e: Dictionary = g.fest.on_day(g.day + k)
		if e.get("major", false) and (e["comm"] as Array) == [comm]:
			g.day += k - 1
			g.sky.t = t
			g.fest.today = g.fest.on_day(g.day)
			g.fest.tomorrow = e
			return true
	return false

## Dressed as after some days with a stall: a share of the grown people own a set, plain, good and fine as it falls.
static func wear(g: Game, part: float) -> void:
	var l = g.stall.grown()
	for k in l.size():
		var u = l[k]
		if fposmod(k * 0.618, 1.0) < part:
			g.agents.give_garb(u, Outfits.id(u.comm, u.fem, 0 if k % 6 == 0 and Outfits.as_plain(g.agents._own_kind(u), u.variant, u.age) else [1, 2, 1][k % 3]), true)
			g.stall.days[u.pid] = [u.garb, maxi(1, g.day - k % 7)]

## The cloth chain of a town, standing and staffed: fibre, loom, Dye Yard and stall. (`stall` false: all but the stall.)
static func works(g: Game, stall := true) -> Game.Bld:
	for id: String in ["pondok_serat", "tenun", "celup"]:
		var w := put(g, 5.0, id)
		if w != null:
			ReviewCloth.staff(g, w)
			w.stock.clear()   # (they begin with nothing)
	var b: Game.Bld = null
	if stall:
		b = put(g)
		keep(g, b)
	return b

## The town lives on for so many days, by itself. `short`: of every day only from the afternoon to the end of the
## evening's trade (a check has no time for more); the workshops then make about a sixth of what they make in a whole one.
static func days(m: Node, n: float, short := false, pace := 18.0) -> void:
	var g: Game = m.game
	var till := g.day + int(n)
	var each := g.day
	while g.day < till:
		Engine.time_scale = pace
		await Review._frame(m)
		if short and g.sky.t > D.SLEEP_AT and g.sky.t < 0.98:
			g.sky.t = 0.98
		elif short and g.sky.t > 0.02 and g.sky.t < 0.42:
			g.sky.t = 0.42
		if g.day != each:
			each = g.day
			print("    day %d: %s sets, stock %s, dyed %d plain %d in the stores, %d fine fetched" % [each, str(g.stall.grades()), str(g.find(ClothStall.ID).stock) if g.find(ClothStall.ID) != null else "-", int(g.res["kain_celup"]), int(g.res["kain"]), g.stall.swaps])
	Engine.time_scale = 1.0

## So many grown people of all five communities, women and men by turns, stood about before the palace: always the
## same ones at the same places, so that two pictures can be laid side by side.
static func street_folk(g: Game, n: int) -> Array[Agents.Unit]:
	var pick: Array[Agents.Unit] = []
	for q in n:
		for u in g.stall.grown():
			if u.comm == D.COMM[q % 5] and u.fem == ((q / 5 + q) % 2 == 0) and not u in pick and not u.led and u.director == null:
				pick.append(u)
				break
	return pick

static func street(m: Node, pick: Array[Agents.Unit]) -> void:
	var g: Game = m.game
	var ist := g.find("istana")
	var mid := g.door(ist) + Vector2(1.2, 2.6) if ist != null else Vector2(Terrain.N, Terrain.N) * 0.5
	for q in pick.size():
		var row := q / 6
		calm(g, pick[q], g.agents.clear_spot(mid + Vector2(-2.6 + (q % 6) * 1.0 + 0.4 * (row % 2) + 0.15 * sin(q * 2.3), -1.3 + row * 1.05 + 0.2 * cos(q * 1.7))))
		pick[q].timer = 90.0
		pick[q].node.rotation.y = 0.6 + 0.5 * sin(q * 1.9)
	if m.arg("at") == "":
		m.rig.target = Vector3(mid.x, ist.center().y + 0.4 if ist != null else 0.4, mid.y)
		m.rig.refresh()

static var _aim := Vector3.INF   # where the camera looked for the first picture: the next one is taken from the same place

## One picture of these people where they stand, the others out of sight: a second to settle undrawn, then a few drawn frames.
static func _picture(m: Node, file: String, pick: Array[Agents.Unit]) -> void:
	for q in 20:
		await Review._frame(m)
	var g: Game = m.game
	var hid: Array[Agents.Unit] = []
	var mid := Vector3.ZERO
	for u in g.agents.folk:
		if u in pick:
			mid += u.node.position / pick.size()
		elif u.node.visible:
			u.node.visible = false
			hid.append(u)
	m.ui.visible = false
	if _aim == Vector3.INF:
		_aim = mid + Vector3(0.0, 0.3, 0.0)
	m.rig.target = _aim
	m.rig.refresh()
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(file)
	RenderingServer.render_loop_enabled = false
	for u in hid:
		if is_instance_valid(u.node):
			u.node.visible = true

static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var w := how.split(",")
	var step := w[0].get_slice(":", 0)
	var upto := float(w[0].get_slice(":", 1)) if w[0].contains(":") else 0.5
	_dry(g)
	if step in ["week", "week0"]:   # so many days as the town lives them, with a stall or ("week0") without one; then the street
		var who := street_folk(g, int(w[2]) if w.size() > 2 else 18)
		var pids: Array = who.map(func(u: Agents.Unit) -> int: return u.pid)
		works(g, step == "week")
		if step == "week":   # the same people at the same places on the first day: <picture>_day1.png
			_dry(g)
			g.sky.t = 0.45
			street(m, who)
			await _picture(m, m.arg("shot").get_basename() + "_day1.png", who)
		await days(m, float(w[1]) if w.size() > 1 else 7.0, false, 6.0)
		print("WEEK day %d, sets plain/good/fine %s of %d grown, well dressed %.1f" % [g.day, str(g.stall.grades()), g.stall.grown().size(), g.stall.joy()])
		var there: Array[Agents.Unit] = []
		for p: int in pids:
			var u = g.agents.by_pid(p)
			if u != null:
				there.append(u)
		print("WEEK %d of %d still here, %d of them in a bought set" % [there.size(), pids.size(), there.filter(func(u: Agents.Unit) -> bool: return g.stall.days.has(u.pid)).size()])
		while g.sky.t > 0.9 or g.sky.t < 0.45:   # (at midnight they are in bed: on to the afternoon, as on the first day)
			Engine.time_scale = 6.0
			await Review._frame(m)
		Engine.time_scale = 1.0
		g.sky.speed = 0.0
		_dry(g)
		for u in there:
			g.agents._change(u, true)
		street(m, there)
		if m.arg("shot") != "":   # (taken as soon as the days are over, however long they took: give --wait=99999)
			await _picture(m, m.arg("shot"), there)
			m.get_tree().quit()
		return
	if step == "worn":
		wear(g, float(w[1]) if w.size() > 1 else 0.75)
		if w.size() > 2:
			street(m, street_folk(g, int(w[2])))
		return
	var b := put(g)
	if b == null:
		print("bad: no room for the stall")
		return
	print("STALL at %d,%d" % [b.i, b.j])
	for k in 3:
		_stock[k] = int(w[k + 1]) if w.size() > k + 1 else [4, 4, 2][k]
	fill(b, _stock)
	for o in g.blds.duplicate():   # (nothing stands before it in the picture)
		if o != b and o.i + o.w() > b.i - 1 and o.i < b.i + 7 and o.j + o.d() > b.j and o.j < b.j + 7 and o.id != "istana":
			g.demolish(o)
	var k := keep(g, b)
	if m.arg("at") == "" and m.arg("placed") == "":
		m.rig.target = b.center() + Vector3(0, 0.3, 0)
		m.rig.refresh()
	match step:
		"panel":
			m.ui.open_info(b)
			return
		"who":
			wear(g, 1.0)
			for u in g.agents.folk:
				if u.garb != "" and Outfits.grade(u.garb) == 1 and u != k:
					m.walk.open(u)
					return
			return
		"card":
			g.sky.t = 0.51
			g.sky.speed = 0.0
			for u in near(g, b, 1, func(x: Agents.Unit) -> bool: return x.role == "villager" and x.age == 1 and m.walk.can_walk(x)):
				m.walk.open(u)
				m.walk.walk()
				u.pos = g.door(b)
				m.get_tree().create_timer(1.0).timeout.connect(m.walk.meet.open_place.bind(b))
			return
		"ship":
			if g.find("pelabuhan") != null:
				ReviewCloth._ship_in(g)
				g.sky.t = 0.3
		"eve":
			var most := "melayu"
			for c: String in D.COMM:
				if int(g.comm.get(c, 0)) > int(g.comm.get(most, 0)):
					most = c
			eve(g, most, 0.5)
			near(g, b, 7, func(u: Agents.Unit) -> bool: return u.comm == most)
		"stock":
			pass
		_:
			g.sky.t = maxf(g.sky.t, D.WORK_END - 0.01)
			near(g, b, 3)
	if step in ["stock", "ship", "eve", "run"]:
		return
	_froze = false
	m.get_tree().process_frame.connect(func() -> void:
		if _froze:
			return
		for v in g.selling.visits:
			if v.b == b and v.stage == step:
				var long: float = {"unroll": ClothStall.UNROLL, "measure": ClothStall.MEASURE, "offer": ClothStall.OFFER, "tie": ClothStall.TIE, "show": ClothStall.SHOW}.get(step, 4.0)
				if v.t <= long * (1.0 - upto):
					_froze = true
					Engine.time_scale = 0.0
					print("STALL held at %s: %s buys %s" % [step, v.u.comm, v.garb]))

# ---------- the check ----------

## Lets the game run until `done` holds, `secs` of its seconds at most; says whether it does.
static func _wait(m: Node, secs: float, done: Callable, each := Callable(), pace := 6.0) -> bool:
	var t := 0.0
	Engine.time_scale = pace
	while t < secs and not done.call():
		Engine.time_scale = pace
		var dt: float = await Review._frame(m)
		t += dt
		if each.is_valid():
			each.call(dt)
	Engine.time_scale = 1.0
	return done.call()

## A sale without the walk to it: the set they wished for, and what changed: [set, gold, lengths of plain, dyed, fine].
static func _sale(g: Game, b: Game.Bld, u: Agents.Unit) -> Array:
	var gold := float(g.res["emas"])
	var was: Array = D.STALL_GOODS.map(func(r: String) -> float: return g.stock_of(b, r))
	g.stall._count()
	var s = g.stall.wish(u, b)
	if s != "":
		g.stall.sell(b, u, s)
	var out: Array = [s, roundi(float(g.res["emas"]) - gold)]
	for k in 3:
		out.append(roundi(g.stock_of(b, D.STALL_GOODS[k]) - float(was[k])))
	return out

static func _bare(g: Game) -> void:
	for l: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
		for u in l:
			g.agents.give_garb(u, "", true)
	g.stall.days.clear()
	g.stall._count()

static func _still(g: Game, t: float) -> void:
	_dry(g)
	g.sky.speed = 0.0
	g.sky.t = t

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var st = g.stall
	var a = g.agents
	var was_lang := L.lang
	_still(g, 0.3)
	g.ship = {}
	g.ship_cd = 1.0e6
	for r: String in ["kain", "kain_celup"]:   # (the stock of the stall is what each part sets, not what the porters bring)
		g.res[r] = 0.0

	print("DRESS 1. the plan")
	var e: Dictionary = D.B[ClothStall.ID]
	_ok(e["cost"] == {"kayu": 80, "emas": 80, "tarah": 10} and e["unlock"] == 3 and e["workers"] == 1 and e["w"] == 2 and e["d"] == 2, "80 logs, 80 gold, 10 hewn timbers, Palace 3, one keeper, 2 x 2")
	_ok(D.STALL_GOLD == [6, 10, 24] and D.FINE_FOR == 2 and D.DRESSED_HAPPY == 5.0 and D.DRESSED_WORTH == [0.4, 0.7, 1.0], "6, 10 and 24 gold; two dyed for one fine; 5 of happiness at most, by 0.4, 0.7 and 1")
	_ok(not g.res.has("kain_halus") and not D.PRICE.has("kain_halus") and not D.WORKSHOP_GOODS.has("kain_halus"), "fine cloth lies in no store and has no price: it is the stall's alone")
	var named := Cards.CARDS.has(ClothStall.ID) and BuildCard.FOR.has(ClothStall.ID) and Thumbs.ICONS.has("kain_halus") and Glyphs.has("garb")
	for lang in 3:
		L.lang = lang
		for key: String in ["b_gerai_kain", "d_gerai_kain", "kain_halus", "tip_kain_halus", "tip_stall", "tip_dressed", "do_fetch_fine", "q_dress", "first_dress", "garb_bought", "garb_set_0", "garb_set_1", "garb_set_2", "meet_dress", "cant_cloth", "do_st_unroll", "do_st_measure", "do_st_offer", "do_st_tie", "do_st_show"]:
			named = named and L.t(key) != key and L.t(key) != ""
	L.lang = was_lang
	_ok(named, "everything of it is named in three languages, with a card, a build card and icons")
	_ok(st.joy() == 0.0 and st.share() == 0.0 and g.find(ClothStall.ID) == null, "no stall, nobody in bought clothes: nothing is added, nothing is taken away (%.1f)" % st.joy())
	var beats := true
	for an: String in ["st_unroll", "st_measure", "st_offer", "st_tie", "st_show"]:
		beats = beats and Anim.ANIMS.has(an) and Life.SOUND.has(an) and (Life.SOUND[an] as Array).all(func(q: Array) -> bool: return Sfx.SOUNDS.has(q[1]))
	_ok(beats, "the five beats are there, each with its sounds")

	print("DRESS 2. an old save")
	var old: Dictionary = JSON.parse_string(g.save_text())
	_ok(not old.has("dress"), "a kampung in which nobody has bought anything is saved as it always was")
	(old["stats"] as Dictionary).erase("dressed")
	var n_blds := g.blds.size()
	_ok(await ReviewCloth._reload(m, old) and g.blds.size() == n_blds and st.dressed() == 0 and st.days.is_empty(), "it loads: %d buildings, nobody in a set" % g.blds.size())
	a = g.agents
	_still(g, 0.3)
	g.ship = {}
	g.ship_cd = 1.0e6

	print("DRESS 3. who buys, and what")
	var b := put(g)
	_ok(b != null, "a stall stands in the kampung")
	if b == null:
		print("DRESS failed: %d" % _bad)
		return
	var k := keep(g, b)
	_ok(k != null, "with a keeper")
	var gold_ok := true
	var own := true
	var seen: PackedStringArray = []
	var plainly := func(x: Agents.Unit) -> bool: return Outfits.as_plain(a._own_kind(x), x.variant, x.age)
	var kept_ := 0
	for grade in 3:
		for c: String in D.COMM:
			for fem: bool in [false, true]:
				var u: Agents.Unit = null
				for x in st.grown():
					if x.comm == c and x.fem == fem and x.garb == "" and (grade > 0 or plainly.call(x)):
						u = x
						break
				if grade == 0:   # those who go about in something handsomer do not take plain cloth for it
					fill(b, [2, 0, 0])
					for x in st.grown():
						if x.comm == c and x.fem == fem and x.garb == "" and not plainly.call(x):
							kept_ += 1
							own = own and st.wish(x, b) == ""
				if u == null:
					continue
				var l: Array[int] = [0, 0, 0]
				l[grade] = 2
				fill(b, l)
				var s := _sale(g, b, u)
				var paid := [Outfits.id(c, fem, grade), D.STALL_GOLD[grade], 0, 0, 0]
				paid[2 + grade] = -1
				gold_ok = gold_ok and s == paid
				own = own and (s[0] == "" or str(s[0]).begins_with(c + ("_f_" if fem else "_m_"))) and u.garb == s[0] and st.since(u) == g.day
				seen.append(str(s[0]))
	print("    %d sales: %s" % [seen.size(), ", ".join(seen)])
	_ok(gold_ok and seen.size() >= 20 and seen.has("melayu_m_plain"), "of the cloth there is: one length for one set, and 6, 10 or 24 gold to the treasury")
	_ok(own, "always a set of their own community, for a woman or a man, and theirs from that day")
	_ok(kept_ >= 40, "plain cloth goes only to those who dress as plainly today; %d in something handsomer leave it" % kept_)
	_bare(g)
	fill(b, [0, 0, 0])
	var some = st.grown()[0]
	_ok(st.wish(some, b) == "" and st.want(b) == 0, "no cloth, no customer")
	fill(b, [6, 6, 4])
	var mix := {}
	var one = some.comm
	var sets := 0
	for u in st.grown():
		if u.comm == one and u.fem == some.fem and sets < 9:
			fill(b, [6, 6, 4])
			var s := _sale(g, b, u)
			mix[s[0]] = int(mix.get(s[0], 0)) + 1
			sets += 1
	var counts: Array = mix.values()
	_ok(sets >= 3 and mix.size() == 2 and int(counts.max()) - int(counts.min()) <= 1, "dyed and fine first, and of them the least worn, so the street is a mixed one: %s" % str(mix))
	_ok(some.garb != "" and st.wish(some, b) == "", "whoever has a good or a fine one keeps it")
	for u: Agents.Unit in [some]:
		a.give_garb(u, Outfits.id(u.comm, u.fem, 0), true)
		st.days[u.pid] = [u.garb, g.day - 1]
		fill(b, [6, 1, 0])
		var up_ := Outfits.grade(st.wish(u, b))
		fill(b, [6, 0, 0])
		_ok(up_ == 1 and st.wish(u, b) == "", "whoever has a plain one changes it for a good one as soon as there is dyed cloth, and not for another plain one")
		var was_me: int = g.bonds.me
		g.bonds.me = u.pid
		fill(b, [6, 1, 0])
		_ok(st.wish(u, b) == "", "but what the player chose for their own villager stays")
		g.bonds.me = was_me
	var trims := true
	for s: String in Outfits.SETS:
		for hex: String in (Outfits.SETS[s] as Dictionary).get("trim", []):
			trims = trims and not ReviewGarb._yellow(MB.C(hex))
	_ok(trims, "a plain set has one quiet colour at its border or sash, and never the ruler's yellow")
	var none := true
	var tried := {}
	for l: Array in [a.folk, a.kin, a.heroes, a.pendekar if "pendekar" in a else [], a.clergy if "clergy" in a else [], a.visitors if "visitors" in a else []]:
		for u: Agents.Unit in l:
			if u.role in ["hero", "pendekar", "clergy", "visitor"] or u.age == 0:
				tried[u.role if u.age > 0 else "child"] = true
				none = none and st.wish(u, b) == "" and not ClothStall.buys(u) and st.offers(b, u).is_empty()
	_ok(none and tried.size() >= 3, "heroes, warriors, clergy, visitors and children buy nothing (%s)" % ", ".join(tried.keys()))

	print("DRESS 4. well dressed")
	_bare(g)
	var part: Array = []
	for grade in 3:
		for u in st.grown():
			a.give_garb(u, Outfits.id(u.comm, u.fem, grade), true)
		part.append(snappedf(st.joy(), 0.01))
	_ok(part == [2.0, 3.5, 5.0], "all in plain, good or fine sets: %s of happiness" % str(part))
	var half = st.grown()
	for q in half.size():
		if q % 2 == 0:
			a.give_garb(half[q], "", true)
	var j = st.joy()
	_ok(j > 2.0 and j < 3.0, "half of them in fine sets: %.2f" % j)
	_bare(g)
	_ok(st.joy() == 0.0, "nobody: nothing, and never less")

	var only: PackedStringArray = m.arg("part").split(",", false)   # (--part=5,10: only these of the parts that are played, while working on them)
	print("DRESS 5. a customer, from the first look to the last turn")
	if only.is_empty() or only.has("5"):
		await _visits(m, b, k)

	print("DRESS 6. fine cloth from the ships")
	if only.is_empty() or only.has("6"):
		await _ship(m, b)

	print("DRESS 7. working dress and bought set; a word in the street")
	if only.is_empty() or only.has("7"):
		await _street(m, b)

	print("DRESS 8. the day before a feast")
	if only.is_empty() or only.has("8"):
		await _eve(m, b)

	print("DRESS 9. growing up")
	_grown(g, b)

	print("DRESS 10. the player's own villager")
	if only.is_empty() or only.has("10"):
		await _walk(m, b)

	print("DRESS 11. the save")
	wear(g, 0.5)
	var pids := {}
	for u in st.grown():
		if u.garb != "":
			pids[u.pid] = [u.garb, st.since(u)]
	fill(b, [2, 3, 1])
	var kept: Dictionary = JSON.parse_string(g.save_text())
	var again := await ReviewCloth._reload(m, kept)
	a = g.agents
	var same := 0
	for u in st.grown():
		if pids.has(u.pid) and u.garb == pids[u.pid][0] and st.since(u) == int(pids[u.pid][1]):
			same += 1
	b = g.find(ClothStall.ID)
	_ok(again and pids.size() > 3 and same == pids.size(), "saved and loaded: %d of %d own the same set since the same day" % [same, pids.size()])
	_ok(b != null and int(g.stock_of(b, "kain")) == 2 and int(g.stock_of(b, "kain_celup")) == 3 and int(g.stock_of(b, "kain_halus")) == 1, "the stall stands with its cloth, the fine too (%s)" % str(b.stock if b != null else {}))

	print("DRESS 12. in a short run there is none of it")
	var was_run := g.run
	g.run = Cabaran.new()
	var off = not g.offered(ClothStall.ID) and g.can_build(ClothStall.ID) != "" and st.joy() == 0.0 and st.want(b) == 0 and st.wish(a.folk[0], b) == "" and st.offers(b, a.folk[0]).is_empty() and st.first_set(a.folk[0]).is_empty() and st.words(a.folk[0]) == ""
	g.run = was_run
	_ok(off, "not offered, not built, no customers, no happiness of it")
	_ok(g.offered(ClothStall.ID), "in one's own kampung it is there")

	if only.is_empty() or only.has("week"):
		print("DRESS 13. a week in this town, with a Dye Yard at work")
		await _week(m)

	print("DRESS 14. the auto-player")
	while g.find(ClothStall.ID) != null:
		g.demolish(g.find(ClothStall.ID))
	for r: String in ["kayu", "emas", "tarah"]:
		g.res[r] = 500.0
	var up := Demo.try_build(g, ClothStall.ID)
	for w in g.works.jobs.duplicate():
		if w.b.id == ClothStall.ID:
			g.works._drop(w)
			g._stand(w.b, false)
	b = g.find(ClothStall.ID)
	Demo.plan_jobs(g, {})
	_ok(up and b != null and b.workers == 1, "it finds room for the stall and sends a keeper")

	g.sky.speed = 1.0
	L.lang = was_lang
	print("DRESS all well" if _bad == 0 else "DRESS failed: %d" % _bad)

# ---------- the parts that are played ----------

static func _visits(m: Node, b: Game.Bld, k: Agents.Unit) -> void:
	var g: Game = m.game
	var st = g.stall
	_still(g, 0.51)
	fill(b, [2, 2, 2])
	g.selling.clear()
	k = keep(g, b)
	g.firsts.seen.erase("dress")
	g.stats["dressed"] = 0
	var notes: Array = []
	var on_spot := func(text: String, _k: int, _w: Callable) -> void: notes.append(text)
	g.spot.connect(on_spot)
	g.agents.garb_pops = 0
	var sold0 := b.sold
	var l := near(g, b, 4)
	var seen := {}        # stage -> anims of the customer
	var keeps := {}       # what the keeper did
	var order := {}       # Visit -> stages, one after the other
	var least := [99.0]   # how near the keeper's hands ever came
	var hid := [0, 0]     # [seen in the open while changing, came out in the set]
	var most := [0]
	var words := {}
	await _wait(m, 260.0, func() -> bool: return order.values().filter(func(o: Array) -> bool: return o.has("home") and o.has("show")).size() >= 3, func(_dt: float) -> void:
		most[0] = maxi(most[0], g.selling.at(b))
		for v in g.selling.visits:
			if v.b != b:
				continue
			if not order.has(v):
				order[v] = []
			if (order[v] as Array).is_empty() or (order[v] as Array).back() != v.stage:
				(order[v] as Array).append(v.stage)
				if v.stage == "tie":
					hid[1] += int(v.u.togs == v.garb and v.u.node.visible)
			if v.u.state != "mk_at":
				continue
			if not seen.has(v.stage):
				seen[v.stage] = {}
			(seen[v.stage] as Dictionary)[v.u.anim] = true
			hid[0] += int(v.stage == "in" and v.u.node.visible)
			if g.selling._deal.get(b) == v and k.state == "work":
				keeps[k.anim] = true
				words[st.words(k)] = true
				least[0] = minf(least[0], k.pos.distance_to(v.u.pos))
			words[st.words(v.u)] = true)
	g.spot.disconnect(on_spot)
	var whole: Array = order.values().filter(func(o: Array) -> bool: return o.has("home") and o.has("show"))
	print("    %d near at first, %d served, %d at the counter at most; the first went: %s" % [l.size(), whole.size(), most[0], " > ".join(whole[0]) if not whole.is_empty() else "nobody"])
	_ok(whole.size() >= 3, "three customers served")
	_ok(whole.all(func(o: Array) -> bool: return o.slice(o.find("step")) == ["step", "unroll", "measure", "offer", "away", "in", "out", "tie", "show", "home"]), "each: called over, the cloth thrown open, measured, handed over, behind the hanging cloths, out again, tied on, shown, home")
	_ok(keeps.has("st_unroll") and keeps.has("st_measure") and keeps.has("st_offer"), "the keeper unrolls, measures and offers (%s)" % ", ".join(keeps.keys()))
	_ok((seen.get("tie", {}) as Dictionary).has("st_tie") and (seen.get("show", {}) as Dictionary).has("st_show") and (seen.get("measure", {}) as Dictionary).has("mk_pay"), "the customer pays, ties it on themselves and turns round once")
	_ok(float(least[0]) > 0.45, "the counter is always between them: the keeper never comes nearer than %.2f to a head" % float(least[0]))
	_ok(hid[0] == 0 and hid[1] >= 3 and g.agents.garb_pops == 0, "nobody is seen changing (%d, %d), and they come out in the new set (%d)" % [hid[0], g.agents.garb_pops, hid[1]])
	_ok(b.sold - sold0 >= 18.0 and int(g.stats["dressed"]) >= 3, "gold came in (%d), %d counted for the task" % [int(b.sold - sold0), int(g.stats["dressed"])])
	_ok(notes.count(L.t("first_dress")) == 1, "one notice of the first set, not one for each (%d)" % notes.count(L.t("first_dress")))
	var fits := true
	for w: String in ["sell_stall_unroll", "sell_stall_measure", "sell_stall_offer", "buy_gerai_kain", "buy_stall_take", "buy_stall_show"]:
		fits = fits and words.has(w)
	for w: String in words:
		fits = fits and (w == "" or (Says.has(w) and Says.tier_of(w) == "pair"))
	_ok(fits, "what they say fits what they do: %s" % ", ".join(words.keys().filter(func(w: String) -> bool: return w != "")))
	g.selling.clear()
	var shown: Array = []
	for n in [6, 3, 1, 0]:
		fill(b, [n, 0, 0])
		st.show(b)
		var mi: MeshInstance3D = (b.node.get_meta(&"stall") as Array)[0]
		shown.append(ReviewDress._tris(mi.mesh))
	_ok(shown[0] > shown[1] and shown[1] > shown[2] and shown[2] > shown[3] and shown[3] == 0, "what lies and hangs there grows less with the stock (%s triangles)" % str(shown))

static func _tris(mesh: Mesh) -> int:
	return Sheet.tris(mesh)

static func _ship(m: Node, b: Game.Bld) -> void:
	var g: Game = m.game
	var pel := g.find("pelabuhan")
	_ok(pel != null, "a Harbour stands in this town")
	if pel == null:
		return
	g.selling.clear()
	_still(g, 0.3)
	fill(b, [0, 1, 0])
	keep(g, b)
	ReviewCloth._ship_in(g)
	await _wait(m, 12.0, func() -> bool: return false)
	var went = g.agents.folk.any(func(u: Agents.Unit) -> bool: return u.work == b and u.state.begins_with("thread_"))
	_ok(not went, "with one bolt of dyed cloth nobody sets out")
	fill(b, [0, 4, 0])
	g.selling.off = true   # (the customers wait for another part: whoever has a plain set would have a better one now that dyed cloth lies there)
	g.selling.clear()
	for u in g.agents.folk:
		if u.garb == "":
			g.agents.give_garb(u, Outfits.id(u.comm, u.fem, 0), true)
	for u in g.agents.kin:
		if u.age == 2 and u.garb == "":
			g.agents.give_garb(u, Outfits.id(u.comm, u.fem, 0), true)
	ReviewCloth._ship_in(g)
	var k := keep(g, b)
	var at := {}
	var packs := {}
	var quay := [99.0]
	var trips := [0]
	var was := [""]
	var home: bool = await _wait(m, 200.0, func() -> bool: return g.stock_of(b, "kain_halus") >= 1.0, func(_dt: float) -> void:
		g.ship["t"] = minf(float(g.ship.get("t", 0.0)), 60.0)   # (she stays as long as it takes)
		if k.state.begins_with("thread_"):
			at[k.state] = true
			packs[k.pack.get_slice("/", 0)] = true
			quay[0] = minf(quay[0], k.pos.distance_to(g.agents._world(pel, ClothStall.QUAY.x, ClothStall.QUAY.y)))
			trips[0] += int(was[0] == "")
			was[0] = k.state
		else:
			was[0] = "")
	_ok(home and int(g.stock_of(b, "kain_halus")) == 1 and int(g.stock_of(b, "kain_celup")) == 2, "to the jetty and home: two dyed fewer, one fine more (%s)" % str(b.stock))
	_ok(at.size() == 4 and float(quay[0]) < 0.12 and packs.has("kain_celup") and packs.has("kain_halus"), "all the way to the trader (%.2f), out with %s" % [float(quay[0]), " and home with ".join(packs.keys())])
	await _wait(m, 25.0, func() -> bool: return false, func(_dt: float) -> void:
		g.ship["t"] = minf(float(g.ship.get("t", 0.0)), 60.0)
		trips[0] += int(k.state == "thread_go" and was[0] == "")
		was[0] = k.state if k.state.begins_with("thread_") else "")
	_ok(trips[0] == 1, "once for a ship (%d)" % trips[0])
	g.selling.off = false
	_ok(not g.res.has("kain_halus"), "none of it is in the stores")
	g.ship = {}
	g.ship_cd = 1.0e6
	ReviewDress._bare(g)

static func _street(m: Node, b: Game.Bld) -> void:
	var g: Game = m.game
	var a = g.agents
	var fisher: Agents.Unit = null
	for u in a.folk:
		if u.work != null and u.work.id in ["jeti", "lombong", "pemburu"] and not u.led:
			fisher = u
			break
	_ok(fisher != null, "somebody with a trade that has its working dress")
	if fisher != null:
		_still(g, 0.25)
		fill(b, [0, 2, 0])
		g.stall._count()
		g.stall.sell(b, fisher, g.stall.wish(fisher, b))
		a._change(fisher, true)
		var day: String = fisher.togs
		_still(g, 0.53)
		a._change(fisher, true)
		_ok(day == "" and fisher.togs == fisher.garb and fisher.garb != "", "working dress in working hours ('%s'), the bought set after work (%s)" % [day, fisher.togs])
	g.selling.clear()
	g.stall.praised = 0
	var two := near(g, b, 2, func(x: Agents.Unit) -> bool: return x.role == "villager")
	_ok(two.size() == 2, "two neighbours in the street")
	if two.size() == 2:
		for q in 2:
			var d := g.door(b) + Vector2(2.0 + 0.8 * q, 1.5)
			calm(g, two[q], a.clear_spot(d))
		for x in two:   # (both have a set, so that neither goes to buy one)
			a.give_garb(x, Outfits.id(x.comm, x.fem, 1), true)
		g.stall._fresh.clear()
		g.stall._fresh[two[0]] = g.stall._clock + ClothStall.FRESH
		var said := {}
		var again := [3.0]
		await _wait(m, 24.0, func() -> bool: return g.stall.praised > 0 and g.stall.praise.is_empty(), func(dt: float) -> void:
			again[0] -= dt
			if again[0] < 0.0 and g.stall.praised == 0:   # (they had something else on their minds: together once more)
				again[0] = 3.0
				calm(g, two[1], a.clear_spot(two[0].pos + Vector2(0.7, 0.2)))
			for e: Array in g.stall.praise:
				said[g.stall.words(e[0])] = true
				said[g.stall.words(e[1])] = true, 2.0)
		_ok(g.stall.praised == 1 and said.has("sell_praise") and said.has("buy_praised"), "a neighbour who comes by says something nice, once (%d: %s)" % [g.stall.praised, ", ".join(said.keys())])

static func _eve(m: Node, b: Game.Bld) -> void:
	var g: Game = m.game
	var st = g.stall
	_bare(g)
	var most := "melayu"
	for c: String in D.COMM:
		if int(g.comm.get(c, 0)) > int(g.comm.get(most, 0)):
			most = c
	var day := g.day
	_ok(eve(g, most, 0.5), "a great feast of the %s comes" % most)
	fill(b, [6, 6, 4])
	keep(g, b)
	_ok(st.want(b) == ClothStall.SPOTS.size(), "the day before it the stall would like %d customers, on another evening 3" % st.want(b))
	var u: Agents.Unit = null
	var other: Agents.Unit = null
	for x in st.grown():
		if x.comm == most and u == null:
			u = x
		elif x.comm != most and other == null:
			other = x
	for x: Agents.Unit in [u, other]:
		if x != null:
			g.agents.give_garb(x, Outfits.id(x.comm, x.fem, 1), true)
			st.days[x.pid] = [x.garb, g.day - 10]
	st._count()
	var s = st.wish(u, b)
	_ok(s != "" and Outfits.grade(s) >= 1 and SETS_OF(s) == most, "whoever has a set buys a new one for the feast of their people, as good or better (%s after %s)" % [s, u.garb])
	_ok(other == null or st.wish(other, b) == "", "the other communities keep theirs")
	st.days[u.pid] = [u.garb, g.day - 1]
	fill(b, [6, 6, 0])
	_ok(st.wish(u, b) == "", "nobody buys the same again the next day")
	fill(b, [6, 6, 4])
	st.sell(b, u, st.wish(u, b))
	var mine := func(x: Agents.Unit) -> bool: return x.comm == most
	near(g, b, 7, mine)
	var top := [0]
	var out := [0.0]
	await _wait(m, 70.0, func() -> bool: return top[0] >= 4, func(_dt: float) -> void:
		var n := 0
		for v in g.selling.visits:
			if v.b == b and v.u.state == "mk_at":
				n += 1
				var q = g.agents._local(b, v.u.pos)
				out[0] = maxf(out[0], maxf(q.x, q.y))
		top[0] = maxi(top[0], n))
	_ok(top[0] >= 4, "%d at the stall at once" % top[0])
	_ok(float(out[0]) <= 2.05, "all of them on the stall's own ground: the path before it stays free (%.2f of 2)" % float(out[0]))
	g.day = day
	g.fest.today = g.fest.on_day(g.day)
	g.fest.tomorrow = g.fest.on_day(g.day + 1)
	g.selling.clear()

static func _week(m: Node) -> void:
	var g: Game = m.game
	_bare(g)
	g.selling.clear()
	g.sky.speed = 1.0
	g.sky.t = 0.42
	g.res["kain"] = 12.0   # (plain cloth is there to be bought from the first evening; dyed cloth only as the Dye Yard makes it)
	g.res["kain_celup"] = 0.0
	var b := works(g)
	_ok(b != null and g.find("celup") != null and g.find("tenun") != null, "loom, Dye Yard and stall stand and are staffed")
	fill(b, [0, 0, 0])
	await days(m, 7, true)
	var n = g.stall.grades()
	var all = n[0] + n[1] + n[2]
	print("    after a week: %d of %d grown people in bought sets: plain %d%%, good %d%%, fine %d%%; happiness +%.1f" % [all, g.stall.grown().size(), roundi(100.0 * n[0] / maxi(1, all)), roundi(100.0 * n[1] / maxi(1, all)), roundi(100.0 * n[2] / maxi(1, all)), g.stall.joy()])
	_ok(all >= 10, "many have been there (%d)" % all)
	_ok(n[0] * 2 < all, "plain sets are not the majority while a Dye Yard works (%d of %d)" % [n[0], all])
	g.sky.speed = 0.0

static func SETS_OF(s: String) -> String:
	return str((Outfits.SETS[s] as Dictionary)["comm"]) if Outfits.has(s) else ""

static func _grown(g: Game, b: Game.Bld) -> void:
	var a = g.agents
	for c: String in D.COMM:   # (a town of more people than are ever drawn: a few move away, so that whoever grows up is one of those one sees)
		g.comm[c] = int(g.comm[c]) - 3
		g.pop -= 3
	g.recompute()
	g.homeless = 0
	for cloth: int in [2, 0]:
		var kid: Agents.Unit = null
		for x in a.kin:
			if x.age == 0 and x.home != null and not x.gone:
				kid = x
				break
		if kid == null:
			_ok(cloth == 0, "a child in the kampung")
			return
		fill(b, [cloth, 0, 0])
		g.pop_cap = maxi(g.pop_cap, g.pop + 2)
		var pid := kid.pid
		var gold := float(g.res["emas"])
		var came: bool = g.hayat._grow_up(kid)
		var u = a.by_pid(pid)
		if cloth > 0:
			_ok(came and u != null and u.garb == Outfits.id(u.comm, u.fem, 0) and g.stall.since(u) == g.day and int(g.stock_of(b, "kain")) == cloth - 1 and float(g.res["emas"]) == gold, "whoever grows up gets a first set (%s), a gift: one length, no gold" % (u.garb if u != null else "gone"))
		else:
			_ok(came and u != null and u.garb == "", "with no cloth there they grow up as ever")

static func _walk(m: Node, b: Game.Bld) -> void:
	var g: Game = m.game
	var w: Walk = m.walk
	var st = g.stall
	_bare(g)
	_still(g, 0.51)
	fill(b, [3, 3, 2])
	g.selling.clear()
	var k := keep(g, b)
	await _wait(m, 1.0, func() -> bool: return false)
	var l := near(g, b, 1, func(x: Agents.Unit) -> bool: return x.role == "villager" and x.age == 1 and w.can_walk(x))
	_ok(l.size() == 1, "somebody to walk as")
	if l.is_empty():
		return
	var u := l[0]
	w.open(u)
	w.walk()
	u.pos = g.door(b)
	await _wait(m, 0.5, func() -> bool: return false, Callable(), 1.0)
	_ok(w.mode == "walk" and w.near_place() == b, "at the stall's front")
	w.meet.open_place(b)
	var o = st.offers(b, u)
	_ok(w.meet.view == "dress" and o.size() == 3 and o.all(func(e: Array) -> bool: return SETS_OF(e[0]) == u.comm), "the card shows three sets of their own people: %s" % str(o.map(func(e: Array) -> String: return e[0])))
	var wide := true
	for lang in 3:
		L.lang = lang
		w.meet._sig = ""
		w.meet._draw()
		w.meet.box.reset_size()
		wide = wide and w.meet.box.size.x <= w.meet._wide() + 1.0
	L.lang = 1
	_ok(wide, "it keeps to its width in three languages (%.0f)" % w.meet.box.size.x)
	# picked, and away again before paying: nothing is lost
	var gold := b.sold
	w.choose_set(b, str(o[1][0]))
	await _wait(m, 40.0, func() -> bool: return st.mine != null and st.mine.stage == "unroll", Callable(), 3.0)
	_ok(st.on_counter(b) == "kain_celup" and st.seen(b, 1) == 2, "the cloth on the counter is no longer on the pile")
	w._rise()
	_ok(w.act == "" and st.mine == null and b.sold == gold and int(g.stock_of(b, "kain_celup")) == 3 and u.garb == "" and u.node.visible, "they walk off before paying: the cloth is still there, no gold has moved")
	await _wait(m, 4.0, func() -> bool: return false)
	w.choose_set(b, str(o[2][0]))
	var stages := {}
	var took := [b.sold, g.stock_of(b, "kain_halus"), false]   # as it stood before they paid; then what the paying changed
	await _wait(m, 90.0, func() -> bool: return w.act == "", func(_dt: float) -> void:
		if st.mine != null:
			stages[st.mine.stage] = true
			if not took[2]:
				took.assign([b.sold - (0.0 if not st.mine.paid else float(took[0])), g.stock_of(b, "kain_halus") - (0.0 if not st.mine.paid else float(took[1])), st.mine.paid]), 3.0)
	_ok(w.act == "" and stages.has("tie") and stages.has("show") and u.led and u.node.visible, "picked again: measured, handed over, put on, shown (%s)" % ", ".join(stages.keys()))
	_ok(u.garb == str(o[2][0]) and u.togs == u.garb and took == [24.0, -1.0, true], "they wear it (%s); one length of fine cloth, 24 gold to the treasury (%s)" % [u.togs, str(took)])
	var line := ""
	for e: Array in w.about(u):
		if e[0] == "garb":
			line = e[1]
	_ok(line.contains(L.t("garb_set_%d" % Outfits.grade(u.garb))) and line.contains("day %d" % g.day), "their card: \"%s\"" % line)
	_ok(Walk.face_key(u).contains(u.garb), "and the portrait is of them in it (%s)" % Walk.face_key(u))
	w.leave()
	w.close()
	_ok(k != null and st.mine == null, "and the walk is over")
