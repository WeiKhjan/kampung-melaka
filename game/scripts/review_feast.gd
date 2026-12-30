class_name ReviewFeast
extends RefCounted
## --check=feast (on --demo=city): what happens to a feast, a funeral, a wedding and the player's own banquet when the
## player builds, moves or pulls something down meanwhile, or closes the game in the middle of it.

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("FEAST %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## The next day on which this feast falls ("" = a day without any), at this hour.
static func _to(m: Node, id: String, hour: float) -> void:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest.forced = ""
	for k in 90:
		g.day += 1
		if str(g.fest.on_day(g.day).get("id", "")) == id:
			break
	g.sky.t = hour
	g.fest._day = -1
	g.fest._slow = 0.0
	await _frames(m, 2)
	g.fest.snap_for = 3
	await _frames(m, 6)

## Runs what the festival looks at twice a second, now.
static func _look(m: Node) -> void:
	m.game.fest._slow = 0.0
	await _frames(m, 2)

## Free ground for a building, well away from where it stands.
static func _elsewhere(g: Game, b: Game.Bld) -> Vector2i:
	for j in range(4, Terrain.N - 6):
		for i in range(4, Terrain.N - 6):
			if Vector2(i, j).distance_to(Vector2(b.i, b.j)) > 6.0 and g.can_place(b.id, i, j, b, b.turn) == "":
				return Vector2i(i, j)
	return Vector2i(-1, -1)

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var f: Festival = g.fest
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	await _frames(m, 10)
	if m.arg("only") == "ghost":
		await _ghost(m, g, f)
		print("FEAST all well" if bad.is_empty() else "FEAST %d wrong" % bad.size())
		return
	if m.arg("only") == "mat":
		await _mat(m, g, f)
		print("FEAST all well" if bad.is_empty() else "FEAST %d wrong" % bad.size())
		return
	if m.arg("only") == "rice":
		await ReviewRice.check(m, _ok)
		print("FEAST all well" if bad.is_empty() else "FEAST %d wrong" % bad.size())
		return
	if m.arg("only") == "":   # (--only=tamil: the stories of the Tamil feasts alone, while working on them)
		await _decor(m, g, f)
		await _scenes(m, g, f)
		await _flood(m, g, f)
		await _grave(m, g, f)
		await _banquet(m, g, f)
	await ReviewTamil.check(m, _ok)
	_family(g)
	_child(g)
	await _ghost(m, g, f)
	await _mat(m, g, f)
	await ReviewRice.check(m, _ok)
	print("FEAST all well" if bad.is_empty() else "FEAST %d wrong: %s" % [bad.size(), ", ".join(bad)])

## The lamps before a house go with it.
static func _decor(m: Node, g: Game, f: Festival) -> void:
	await _to(m, "raya", 0.3)
	var hung := f._decor.size()
	var one: Game.Bld = null
	var two: Game.Bld = null
	for e: Array in f._decor_of:
		if (e[0] as Game.Bld).res > 0 and (e[0] as Game.Bld).id != "istana":
			two = one
			one = e[0]
	_ok(hung >= 3 and one != null and two != null, "the houses are decorated for the feast: %d" % hung)
	if one == null or two == null:
		return
	var at := _elsewhere(g, two)
	g.demolish(one)
	_ok(at.x >= 0 and g.move(two, at.x, at.y), "a decorated house is moved, another pulled down")
	await _look(m)
	var loose := 0
	for n in f._decor:
		var b: Game.Bld = g.occ.get(Vector2i(floori(n.position.x), floori(n.position.z)))
		if b == null or not Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).is_equal_approx(Vector2(n.position.x, n.position.z)):
			loose += 1
	_ok(loose == 0 and not f._decor.is_empty(), "no lamps left hanging on empty ground: %d of %d" % [loose, f._decor.size()])

static func _scene_at(f: Festival, b: Game.Bld) -> FestActs.Scene:
	for x: Festival.Act in f.acts:
		if x is FestActs.Scene and (x as FestActs.Scene).v.b == b and not x.parts.is_empty():
			return x
	return null

## A feast at the hall goes along when the hall is moved, and is over when it is pulled down; a house built over a scene
## on open ground does not wall anybody in.
static func _scenes(m: Node, g: Game, f: Festival) -> void:
	await _to(m, "gawai", 0.4)
	var hall := g.find("balai")
	var a := _scene_at(f, hall)
	_ok(a != null, "a scene at the hall on the feast day")
	if a == null:
		return
	var merry: Array[Festival.Part] = []
	for p in a.parts:
		if p.extra == "" and p.u.role == "villager" and merry.size() < 4:
			merry.append(p)
			p.u.pos = g.door(p.u.home if p.u.home != null else g.find("istana"))
			p.u.tipsy = D.CUPS_MAX
			p.u.tip_next = 1.0
			f.send(p, p.goal, a.v)
	var secs := 0.0
	while secs < 90.0 and merry.any(func(p: Festival.Part) -> bool: return a.parts.has(p) and p.mode == Festival.GO):
		g.sky.t = 0.4
		secs += await Review._frame(m)
	var there := merry.filter(func(p: Festival.Part) -> bool: return p.mode == Festival.AT).size()
	_ok(merry.size() > 0 and there == merry.size(), "whoever comes to it from their cups gets there: %d of %d, in %d s" % [there, merry.size(), int(secs)])
	for p in merry:
		p.u.tipsy = 0
	var n := a.parts.size()
	var at := _elsewhere(g, hall)
	_ok(at.x >= 0 and g.move(hall, at.x, at.y), "the hall is moved in the middle of it")
	await _look(m)
	f.snap_for = 3
	await _frames(m, 6)
	var near := 0
	for p in a.parts:
		near += int(p.u.pos.distance_to(Vector2(hall.i + hall.w() * 0.5, hall.j + hall.d() * 0.5)) < 5.0)
	_ok(near == a.parts.size() and near >= n - 3 and Vector2(a.mid.x, a.mid.z).distance_to(Vector2(at)) < 4.0, "its people have gone along: %d of %d" % [near, n])
	var open: FestActs.Scene = null
	for x: Festival.Act in f.acts:
		if x is FestActs.Scene and (x as FestActs.Scene).v.b == null and not x.parts.is_empty():
			open = x
	if open == null:   # (there is one on most feasts; this one is made for the check)
		open = FestActs.scene(f, f.open_ground(3, 3, f._heart()), ["melayu"], [FestActs.m(1.5, 1.5, 0.0, "idle", {"own": true})])
		f.run(open, "check")
		f.snap_for = 3
		await _frames(m, 6)
	var built: Game.Bld = null
	for p in open.parts:
		var t := Vector2i(floori(p.goal.x), floori(p.goal.y))
		for q in 4:
			if built == null and g.can_place("rumah", t.x - q % 2, t.y - q / 2) == "":
				built = g.place("rumah", t.x - q % 2, t.y - q / 2, true)
	await _look(m)
	var inside := 0
	for p in open.parts:
		inside += int(built != null and g.occ.get(Vector2i(floori(p.goal.x), floori(p.goal.y))) == built)
	_ok(built != null and inside == 0, "nobody of the feast stands in the walls of the house built there")
	g.demolish(hall)
	await _look(m)
	_ok(not f.acts.has(a), "the hall is pulled down: its scene is over")
	g.sky.t = 0.47
	f.snap_for = 3
	await _look(m)
	var meal := f.act("main") as FestActs.Scene
	var air := 0
	for p in (meal.parts if meal != null else []):
		air += int(p.lift > 0.19)   # (as high as the seats round the mats in the hall)
	_ok(meal != null and meal.v.b == null and meal.parts.size() >= 5 and air == 0, "the feast of the evening is then held on open ground, %d there, %d of them in the air" % [meal.parts.size() if meal != null else 0, air])
	var back := Demo.spot(g, "balai")   # (the banquet needs one again)
	if back.x >= 0:
		g.place("balai", back.x, back.y, true)

## The hall the flooded are taken to is moved meanwhile: whoever is at the hall goes along, and nobody else.
static func _flood(m: Node, g: Game, f: Festival) -> void:
	await _to(m, "", 0.3)
	var hz := g.haz
	Demo.low_houses(g, 3)
	hz.begin(0, 1.0)
	hz.rained = Hazard.RISE_AFTER + 1.0
	hz.level = hz.peak * Hazard.EVAC_AT
	hz.tick(0.1)
	var ev := hz.evac
	_ok(ev != null, "the flooded are fetched")
	if ev == null:
		return
	await _frames(m, 4)
	var was := {}
	for p in ev.parts:
		if not ev.at_hall.has(p):
			was[p] = p.goal
	var at := _elsewhere(g, ev.site)
	_ok(not was.is_empty() and at.x >= 0 and g.move(ev.site, at.x, at.y), "%s is moved during the flood" % ev.site.id)
	ev.keep_up()
	var off := 0
	for p: Festival.Part in was:
		off += int(p.goal != was[p])
	var with := 0
	for p: Festival.Part in ev.at_hall:
		with += int(ev.parts.has(p) and p.goal.distance_to(Vector2(ev.site.i + ev.site.w() * 0.5, ev.site.j + ev.site.d() * 0.5)) < 6.0)
	_ok(off == 0 and with > 0, "of %d at their own doors %d were sent off, %d are at the hall's new place" % [was.size(), off, with])
	hz._evac_end()
	hz.storm = 0.0
	hz.level = 0.0
	g.sky.raining = false
	g.sky.heavy = false
	f.stop_all(true)

## The game is closed during a burial and opened again: one grave for one death.
static func _grave(m: Node, g: Game, f: Festival) -> void:
	var ev := f.events
	ev.forced = "funeral:melayu"
	await _to(m, "", 0.16)
	var n := ev.graves.size()
	var keep: Variant = JSON.parse_string(JSON.stringify(ev.save()))
	_ok(n > 0 and int(ev.graves[-1][4]) == g.day, "a grave is dug on the day of the funeral")
	ev.forced = ""
	for k in 2:
		f.stop_all(true)
		ev.load_from(keep)
		f._day = -1
		f._slow = 0.0
		await _frames(m, 6)
		keep = JSON.parse_string(JSON.stringify(ev.save()))
	_ok(ev.graves.size() == n and f.act("main") != null, "still one grave after the game was opened twice more: %d, %d before" % [ev.graves.size(), n])

## The player's banquet and a wedding do not use the hall at the same time.
static func _banquet(m: Node, g: Game, f: Festival) -> void:
	for r: String in D.FOOD:
		g.res[r] = 500.0
	f.events.now = {}
	f.events.forced = "wedding:melayu"
	await _to(m, "", 0.42)
	_ok(f.host(), "a banquet before the wedding")
	g.sky.t = 0.455
	await _look(m)
	_ok(f.act("host") == null and f.act("host2") == null and f.act("main") != null, "it makes room when the wedding comes to the hall")
	_ok(f.host_reason() == "host_busy" and not f.host(), "and no banquet is given in the middle of the wedding")
	f.events.forced = ""
	f.events.now = {}
	f.stop_all(true)

## Brothers and sisters, parents and children do not court or marry.
static func _family(g: Game) -> void:
	var c := g.founder()
	var man: Agents.Unit = null
	var sis: Agents.Unit = null
	var other: Agents.Unit = null
	for u in g.agents.folk:
		if u.comm != c or u.gone:
			continue
		u.wed = 99999   # everybody else is married
		if not u.fem and man == null and u.home != null:
			man = u
		elif u.fem and sis == null:
			sis = u
		elif u.fem and other == null:
			other = u
	if man == null or sis == null or other == null:
		_ok(false, "three people of %s" % c)
		return
	for u: Agents.Unit in [man, sis, other]:
		u.wed = 0
		u.kid = 0
	man.kid = 88888
	sis.kid = 88888
	sis.home = man.home
	_ok(g.hayat._target(man, "sweet") == other, "nobody loses their heart to a sister")
	other.wed = 99999
	g.story.wedding(c, "")
	_ok(man.wed == 0 and sis.wed == 0, "brother and sister are not married to each other")
	other.wed = 0
	g.story.wedding(c, "")
	_ok(man.wed == other.pid and sis.wed == 0, "the wedding is with somebody else")

## The story's child has come of age and dies: the part goes to a child, who has not grown up.
static func _child(g: Game) -> void:
	var ks := g.kisah
	var kid: Agents.Unit = null
	for u in g.agents.kin:
		if u.age == 0 and not u.gone and u.pid > 0:
			kid = u
	if kid == null:
		_ok(false, "a child in the kampung")
		return
	ks.cast["k"] = [987654, "n:melayu:0:1", -1, 1]
	ks.grown = true
	ks._refill()
	var u := ks.unit("k")
	_ok(u != null and ks.grown == (u.age != 0), "the new child of the story is not said to have grown up")

## Another day, at this hour, with everybody on their marks.
static func _day(m: Node, day: int, hour: float) -> void:
	var g: Game = m.game
	if hour < g.sky.t:   # (a clock that goes back means a new morning, and the game counts a day on by itself)
		g.day = day - 1
		g.sky.t = 0.001
		await _frames(m, 3)
	g.day = day
	g.sky.t = hour
	g.fest._slow = 0.0
	await _frames(m, 2)
	g.fest.snap_for = 3
	await _frames(m, 8)
	_ok(g.day == day, "day %d, %.2f" % [day, hour])

## Gawai at the longhouse: the night of the long mat, the mat that lies there through the feast, the fire of the
## evening, the morning it is rolled up; the thing that goes from hand to hand along the row.
static func _mat(m: Node, g: Game, f: Festival) -> void:
	f.stop_all(true)
	f.forced = ""
	var low := Prefs.low
	Prefs.low = false
	var eve := g.day + 1
	while str(f.on_day(eve + 1).get("id", "")) != "gawai" and eve < g.day + 90:
		eve += 1
	await _day(m, eve, 0.45)
	var a: LongMat.Eve = null   # (Kaamatan has its own evening on the same day)
	for x: Festival.Act in f.acts:
		a = x as LongMat.Eve if x is LongMat.Eve else a
	var home := LongMat.house(f)
	_ok(a != null and home != null and a.b == home, "on the eve of Gawai the night of the long mat is held at the longhouse")
	if a == null or home == null:
		Prefs.low = low
		return
	_ok(a.where() != Vector3.ZERO and a.topic == "mat" and a.role.size() >= 13, "the camera and the talk find it; %d people have a part" % a.role.size())
	a.jump(LongMat.LAID + 0.5)
	await _frames(m, 6)
	var up := 0
	for r: String in a.role:
		var p := a.part(r)
		up += int(p != null and absf(p.u.node.position.y - g.terrain.walk_y(p.u.pos.x, p.u.pos.y) - a.fy) < 0.05)
	_ok(is_equal_approx(a.road.out, a.road.n) and up == a.role.size(), "%d mats lie end to end, and %d of %d stand on the floor of the gallery" % [int(a.road.out), up, a.role.size()])
	a.jump(LongMat.TIP + 2.2)
	await _frames(m, 6)
	var down := 0
	for j: MeshInstance3D in a.junk:
		down += int(j.visible and j.position.y < a.deck_at(0.0, 0.0, 1.3).y - 0.3)
	var threw := a.throws.filter(func(e: Array) -> bool: return e[0] != "U" and a.part(e[0]) != null).size()   # (in a small kampung a door may stay shut)
	_ok(down == threw and down >= 2, "%d things out of the basket of greed lie on the ground, and the good pot is not among them" % down)
	a.jump(LongMat.WALK - 2.0)
	await _frames(m, 6)
	_ok(a.plates.visible_instance_count == 7 and a.food.visible_instance_count == 35, "seven plates, with %d pinches on them" % a.food.visible_instance_count)
	# the cup: from hand to hand, each in turn, without a leap
	a.jump(LongMat.CUP - 0.4)
	var here := a.row.filter(func(r: String) -> bool: return a.part(r) != null)   # (whoever is missing is passed over)
	var seen: Array = []
	var leap := 0.0
	var far := 0.0
	var was := Vector3.INF
	var cup := a.pass_on_.runs.size() - 1
	for step in 460:   # (23 seconds at the most)
		if a.over or a.clock >= minf(a.pass_on_.over(cup) - 0.8, LongMat.DANCE):
			break
		await _frames(m, 3)
		var who := a.pass_on_.holder(cup, a.clock)
		if who != "" and (seen.is_empty() or seen[-1] != who):
			seen.append(who)
		if was != Vector3.INF:
			leap = maxf(leap, was.distance_to(a.cup.position))
		was = a.cup.position
		if who != "":
			far = maxf(far, was.distance_to(a.part(who).u.node.position + Vector3(0, 0.25, 0)))
	_ok(seen == here and here.size() >= 5 and leap < 0.12 and far < 0.32, "one cup goes along the row: %s; never farther than %.2f from who has it, at most %.2f in a twentieth of a second" % [" ".join(seen), far, leap])
	var toast := 0
	for x: Festival.Act in f.acts:
		for p in x.parts:
			toast += int(p.anim == "tuak_toast" or p.anim == "doa")
	_ok(toast == 0, "nobody drinks for show, and nobody lifts their palms in a prayer of others: %d" % toast)
	# the day of the feast: the mat lies there, a fire in the evening and nothing in the sky
	await _day(m, eve + 1, 0.3)
	_ok(LongMat.Lying.there(f) != null, "through the feast the mat lies on the gallery")
	await _day(m, eve + 1, 0.55)
	var fire := f.act("bonfire") as HarvestFire.Round
	_ok(fire != null and f.act("fw") == null and fire.solid.size() == 2, "in the evening people sit round a fire, and there are no fireworks")
	if fire != null:
		fire.jump(HarvestFire.LOGS[0] + 2.0)
		await _frames(m, 4)
		_ok(fire.fire.heat > 0.8, "it burns: %.2f" % fire.fire.heat)
	# the morning after
	await _day(m, eve + 2, 0.03)
	var roll: LongMat.After = null
	for x: Festival.Act in f.acts:
		roll = x as LongMat.After if x is LongMat.After else roll
	_ok(roll != null and LongMat.Lying.there(f) == null, "the morning after, the same mat is rolled up")
	if roll != null:
		roll.jump(24.0)
		await _frames(m, 4)
		_ok(roll.road.out < 0.01 and roll.cover.visible, "...all of it, and the gong is covered")
	f.stop_all(true)
	await _frames(m, 4)
	_ok(LongMat.Lying.there(f) == null and home.mesh.mesh == Models.mesh(home.id, home.lvl, home.variant), "the gallery is as it was before")
	# without a house to look into: on open ground
	home.flip = not home.flip
	var plain := LongMat.night(f) as LongMat.Eve
	_ok(plain != null and plain.b == null and plain.keep.size() == 7, "a longhouse that turns its back: the same on open ground")
	home.flip = not home.flip
	Prefs.low = low

## The Hungry Ghost feast: the glove puppets play, joss paper is fed to the fire and burns away, by the right people, and
## nothing is left of either afterwards.
static func _ghost(m: Node, g: Game, f: Festival) -> void:
	var calm := g.peace   # (pirates would send everybody home)
	g.set_peace(true)
	var fires: int = g.haz.fires.size()
	var stats := int(g.stats.get("fires", 0))
	await _to(m, "ghost", 0.5)
	var stage: PotehiShow.Stage = f.act("main") as PotehiShow.Stage
	var homes: Array = f.acts.filter(func(a: Festival.Act) -> bool: return a is JossFire.Yard)
	_ok(stage != null and not homes.is_empty(), "a puppet stage and %d households at their fires" % homes.size())
	if stage == null or homes.is_empty():
		return
	var tour := false
	for a: Festival.Act in f.acts:
		tour = tour or (a.key == "show" and a.where() != Vector3.ZERO)
	_ok(tour, "the camera's tour finds the fires too")
	var first: Array = homes.map(func(a: JossFire.Yard) -> JossFire: return a.fire)
	var from := {}
	var till := {}
	var turned := {}
	for k in 420:   # 42 seconds of it
		await _frames(m, 6)
		if not is_instance_valid(stage.show):
			break
		for d: PotehiShow.Doll in stage.show.dolls.values():
			if d.up > 0.5:
				from[d.id] = minf(from.get(d.id, 9.0), d.x)
				till[d.id] = maxf(till.get(d.id, -9.0), d.x)
				turned[d.id] = maxf(turned.get(d.id, 0.0), absf(d.turn))
	var walked := 0
	for id: String in from:
		walked += int(float(till[id]) - float(from[id]) > 0.1 and float(turned[id]) > 0.2)
	_ok(walked >= 2, "%d puppets walk about on the stage and turn to each other, %d scenes so far: %s" % [walked, stage.show.told.size(), ", ".join(stage.show.told)])
	var hands := 0
	var front := 0
	for p in stage.parts:
		hands += int(p.anim == "ph_hands" and p.mode == Festival.AT)
		for x: float in [0.4, 1.0, 1.5, 2.0, 2.6]:
			front += int(p.mode == Festival.AT and p.u.pos.distance_to(stage.v.at(x, 2.12)) < 0.2)
	_ok(hands == 2 and front == 0, "%d puppeteers under the stage, %d people on the stools in front" % [hands, front])
	stage.show.begin("duel", "scholar", "general")
	await _frames(m, 720)
	var fell := stage.show.falls
	stage.show.begin("fall")
	await _frames(m, 720)
	_ok(stage.show.blows >= 3 and stage.show.falls > fell, "a duel of %d blows, and %d falls" % [stage.show.blows, stage.show.falls])
	var fed := 0
	var gone := 0
	var sticks := 0
	var low := 9.0
	var wrong: PackedStringArray = []
	var on := 0
	for a: JossFire.Yard in homes:
		fed += a.fire.fed
		gone += a.fire.burnt
		sticks += a.fire.planted
		low = minf(low, a.fire.heat)
		on += int(g.occ.has(Vector2i(floori(a.fire.position.x), floori(a.fire.position.z))))
		_burners(a, wrong)
	_ok(fed >= 8 * homes.size() and gone >= fed - 5 * homes.size() and sticks >= 1 and low > 0.9, "%d sheets given by hand, %d of them burnt away, %d times joss sticks planted, the fires at %.2f" % [fed, gone, sticks, low])
	_ok(wrong.is_empty(), "only the community whose custom it is burns and stirs, in its own dress %s" % ", ".join(wrong))
	_ok(on == 0 and g.haz.fires.size() == fires and int(g.stats.get("fires", 0)) == stats, "no fire on a path or under a roof, and no house has caught")
	# rain: an umbrella over a low fire
	g.sky._peak = 0.6
	g.sky.raining = true
	g.sky.rain_left = 1e9
	g.sky.rain_strength = 0.6
	await _frames(m, 480)
	var cover := 0
	for p in homes[0].parts:
		cover += int(p.anim == "joss_cover")
	_ok(cover == 1 and homes[0].fire.heat > 0.3 and homes[0].fire.heat < 0.75, "in the rain it burns low, at %.2f, under an umbrella" % homes[0].fire.heat)
	g.sky.raining = false
	g.sky.rain_strength = 0.0
	g.sky.rain_left = 0.0
	g.sky.next_rain = 9999.0
	# it is over
	var people: Array = []
	for a: Festival.Act in [stage] + homes:
		for p in a.parts:
			if p.extra == "":
				people.append(p.u)
	g.sky.t = 0.66
	await _look(m)
	var busy := {}   # (the evening's talk or a game of congkak may have asked them at once)
	for a: Festival.Act in f.acts:
		for p in a.parts:
			busy[p.u] = true
	var held := people.filter(func(u: Agents.Unit) -> bool: return u.director == f and not busy.has(u)).size()
	await _frames(m, 1500)
	var left := first.filter(func(x: Variant) -> bool: return is_instance_valid(x)).size()
	var bare := 0
	for a: JossFire.Yard in homes:
		var t := Vector2i(floori(a.mid.x), floori(a.mid.z))
		bare += int(g.terrain._hidden.has(t.y * Terrain.N + t.x))
	_ok(people.size() >= 5 and held == 0 and left == 0 and bare == 0, "over: of %d villagers %d still held, %d fires left, %d patches without their grass" % [people.size(), held, left, bare])
	# hardly anybody of the community is free, and everybody in the clothes of a trade; and the saving mode
	var kinds := {}
	for u in g.agents.folk:
		if u.comm == "cina":
			kinds[u] = u.kind
			u.kind = "pemburu"
	var saver := Prefs.low
	Prefs.low = true
	g.sky.t = 0.02   # (the next morning; the clock is not turned back within a day)
	await _frames(m, 4)
	await _to(m, "ghost", 0.5)
	homes = f.acts.filter(func(a: Festival.Act) -> bool: return a is JossFire.Yard)
	stage = f.act("main") as PotehiShow.Stage
	await _frames(m, 1000)
	wrong = []
	var n := 0
	fed = 0
	for a: JossFire.Yard in homes:
		_burners(a, wrong)
		n += a.parts.size()
		fed += a.fire.fed
	_ok(n >= 1 and wrong.is_empty() and fed >= 2 and stage != null and stage.show.told.size() >= 1, "with few of them free, and saving: a smaller family of %d, nobody else's people %s, %d sheets, %d scenes" % [n, ", ".join(wrong), fed, stage.show.told.size() if stage != null else 0])
	for u: Agents.Unit in kinds:
		u.kind = kinds[u]
	Prefs.low = saver
	g.set_peace(calm)
	f.stop_all(true)
	await _frames(m, 4)

static func _burners(a: JossFire.Yard, wrong: PackedStringArray) -> void:
	for p in a.parts:
		if p.anim in ["joss_feed", "joss_stir", "joss_cover", "joss_fold", "joss_pray"] and (p.u.comm != "cina" or not p.u.kind.begins_with("cina")):
			wrong.append("%s: %s, %s" % [p.anim, p.u.comm, p.u.kind])
