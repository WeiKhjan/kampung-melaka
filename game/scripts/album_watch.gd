class_name AlbumWatch
extends RefCounted
## What the album wants a picture of, and when (the pictures: AlbumEye; the album: Album). It only watches: nothing of the
## kampung is changed by it, its dice are not thrown, and nothing is ever asked of the player.
##   * weddings, births and funerals (these from a little way off), when everybody is in their place;
##   * a feast by day, and once more in its evening; an evening of the arts, two by the river (Threads);
##   * the first of a building, the first of a craft, a new level of the Palace, the first sledge and raft;
##   * the first ship from each land; a tiger seen off (the picture is of the warriors facing it, and it is only kept if
##     the tiger does go); a storm, high water; a villager who is sixty today;
##   * a few quiet ones while the player sits back: the mist of the morning, lights on the water, rain on the roofs.
## A few a day at most (PER_DAY), and never two alike running. A moment of which there is no good picture to be had is let go.

const EVERY := 0.5                 # seconds between two looks
const BETWEEN := 25.0              # seconds from one picture to the next
const RETRY := 2.0                 # seconds before a moment is tried again...
const LOWER := 5                   # ...after so many tries a middling picture will do...
const TRIES := 14                  # ...and after so many it is let go
const PER_DAY := [2, 2, 3, 4]      # by rank: no such picture once there are so many today
const QUIET_DAYS := 2              # from one quiet picture to the next
const SAME_DAYS := 9               # ...and to the next of the same (the lights lie on the same water)
const WEATHER_DAYS := 6            # from one picture of a storm (or of high water) to the next
const APART := {"ship": 6, "arts": 2}   # days from one ship to the next (its land has its turn when it comes again)
const TIGER_DAYS := 5
const LIT := 0.35                  # darker than this (DaySky.night) no picture is taken of a building
## First buildings of which there is nothing to see in a picture, or that are laid down by the dozen.
const PLAIN := ["jalan", "sawah", "ladang", "kebun", "busut", "pagar", "pelita", "tangga"]
const KINDS := ["wedding", "birth", "funeral", "fest", "fest_eve", "arts", "first_b", "craft", "era", "ship", "tiger", "storm", "flood", "sixty", "dawn", "lights", "rain"]
const CALM := ["dawn", "lights", "rain"]

class Wish:
	var what := ""
	var rank := 1
	var line: Array = []
	var see := Callable()       # -> AlbumEye.Subject, or null: not now
	var over := Callable()      # -> bool: the moment has passed
	var wait := 0.0             # seconds before the first try
	var left := 60.0            # seconds after which it is let go
	var tries := 0
	var once := ""              # Album.had: once for this kampung
	var proof := Callable()     # -> bool: the picture is kept only if this comes true...
	var proof_left := 0.0       # ...within so many seconds

var m: Node
var g: Game
var al: Album
var eye: AlbumEye
var on := true                     # off for the automatic player, for checks and for pictures (--album: on all the same)
var wishes: Array[Wish] = []
var log: Array = []                # what has been taken, and what was let go (review)
var _t := 0.0
var _since := 999.0
var _acts := {}
var _ship := ""
var _tiger: Object                 # the last tiger that was wished for
var _held: Array = []              # [jpeg, wish]: waiting for its proof

func _init(main: Node) -> void:
	m = main
	g = main.game
	al = g.album
	eye = AlbumEye.new(main)
	g.story.noted.connect(_noted)
	g.hayat.sixty.connect(_sixty)
	g.firsts.glance.connect(_craft)

func active() -> bool:
	return on and Prefs.album and g.run == null and SaveFile.slot == "" and m.playing and m.ui.title == null and not Loading.busy

func forget() -> void:
	eye.stop()
	wishes = []
	_held = []
	_acts = {}

## Every frame, with the player's own time.
func tick(dt: float) -> void:
	al.tidy()
	if not active():
		if eye.busy or not wishes.is_empty() or not _held.is_empty():
			forget()
		return
	eye.tick(dt)
	_since += dt
	_t += dt
	if _t < EVERY:
		return
	var d := _t
	_t = 0.0
	_scenes()
	_ships()
	_tigers()
	_weather()
	_calm()
	_proofs(d)
	for w: Wish in wishes.duplicate():
		w.wait -= d
		w.left -= d
		if w.left <= 0.0 or w.tries >= TRIES or w.over.is_valid() and w.over.call():
			_let(w, "nothing good")
	if not eye.busy and _since >= BETWEEN:
		_take()

func _let(w: Wish, why: String) -> void:
	wishes.erase(w)
	log.append([g.day, w.what, "let go", why, w.tries])

func wish(what: String, rank: int, line: Array, see: Callable, wait := 0.0, left := 60.0) -> Wish:
	var w := Wish.new()
	w.what = what
	w.rank = rank
	w.line = line
	w.see = see
	w.wait = wait
	w.left = left
	wishes.append(w)
	return w

## Is there still room in the day for this one, and is it another than the last?
func may(w: Wish) -> bool:
	if w.once != "" and al.had.has(w.once):
		return false
	var today := 0
	for k in range(al.pics.size() - 1, -1, -1):
		var p: Array = al.pics[k]
		if p[Album.DAY] != g.day:
			break
		today += 1
		if p[Album.WHAT] == w.what and (w.rank < 3 or JSON.stringify(p[Album.LINE]) == JSON.stringify(w.line)):   # one of a kind a day, and of a feast one by day and one in its evening
			return false
	if today >= int(PER_DAY[w.rank]):
		return false
	if al.pics.is_empty():
		return true
	if _since_last(w.what) < int(APART.get(w.what, 0)):
		return false
	var last: Array = al.pics[-1]
	return last[Album.WHAT] != w.what or JSON.stringify(last[Album.LINE]) != JSON.stringify(w.line)   # two weddings in a row are two weddings, the first jetty and the first school two buildings; a storm after a storm is more of the same

func _take() -> void:
	var best: Wish
	var sub: AlbumEye.Subject
	wishes.sort_custom(func(a: Wish, b: Wish) -> bool: return a.rank > b.rank)
	for w: Wish in wishes.duplicate():
		if w.wait > 0.0 or best != null:
			continue
		if not may(w):
			if w.rank < 2 or w.once != "" and al.had.has(w.once):   # (the great ones wait: the day may be over before they are)
				_let(w, "enough of it")
			continue
		var s: AlbumEye.Subject = w.see.call()
		if s == null or eye.screen and eye.on_screen(s) == Rect2():
			continue
		best = w
		sub = s
	if best == null:
		return
	best.tries += 1
	best.wait = RETRY if not sub.quick else 0.0
	eye.look(sub, func(jpg: PackedByteArray) -> void: _taken(best, jpg), best.tries >= (LOWER if not sub.quick else 3))

func _taken(w: Wish, jpg: PackedByteArray) -> void:
	if jpg.is_empty() or not wishes.has(w):
		return
	wishes.erase(w)
	if w.proof.is_valid():
		_held.append([jpg, w])
		return
	_keep(w, jpg)

func _keep(w: Wish, jpg: PackedByteArray) -> void:
	if not al.add(jpg, w.what, w.line):
		log.append([g.day, w.what, "let go", "no room", w.tries])
		return
	if w.once != "":
		al.had[w.once] = true
	_since = 0.0
	log.append([g.day, w.what, "taken", eye.last.duplicate(), w.tries])
	m.ui.album_new()

func _proofs(dt: float) -> void:
	for e: Array in _held.duplicate():
		var w: Wish = e[1]
		w.proof_left -= dt
		if w.proof.call():
			_held.erase(e)
			_keep(w, e[0])
		elif w.proof_left <= 0.0:
			_held.erase(e)

# ---------- what is special ----------

## The newest line of today's chronicle that begins so, as the line of a picture; else `other`.
func _line(begin: String, other: Array) -> Array:
	for k in range(g.story.log.size() - 1, -1, -1):
		var e: Array = g.story.log[k]
		if int(e[0]) != g.day:
			break
		if str(e[1]).begins_with(begin):
			var out: Array = ["log_" + str(e[1])]
			out.append_array(e.slice(2))
			return out
	return other

func _noted(e: Array) -> void:
	if not active():
		return
	match str(e[1]):
		"first_b":
			var id := str(e[2]).substr(2)
			if not id in PLAIN:
				_building("first_b", 1, ["log_first_b", e[2]], func() -> Game.Bld: return _first(id))
		"era":
			_building("era", 3, ["log_era", e[2]], func() -> Game.Bld: return g.find("istana"))

## The first building of its kind that stands.
func _first(id: String) -> Game.Bld:
	for b in g.blds:
		if b.id == id and not g.works.is_site(b):
			return b
	return null

func _building(what: String, rank: int, line: Array, which: Callable) -> void:
	var w := wish(what, rank, line, func() -> AlbumEye.Subject:
		var b: Game.Bld = which.call()
		if b == null or g.sky.night > LIT or g.sky.heavy:
			return null
		return building(b), 6.0, DaySky.DAY_LEN * 0.8)
	w.over = func() -> bool: return which.call() == null

func building(b: Game.Bld) -> AlbumEye.Subject:
	var s := AlbumEye.Subject.new()
	s.b = b
	s.at = b.center()
	s.front = b.node.rotation.y if b.node != null else 99.0
	s.zoom = 9.0
	return s

## The first of a craft (Firsts): its workshop, with whoever is at work there; or the sledge, the raft on its way.
func _craft(where: Callable) -> void:
	if not active() or g.firsts.seen.is_empty():
		return
	var r: String = g.firsts.seen.keys()[-1]
	if not L.T.has("al_" + r):
		return
	var moving_: bool = r in Firsts.MOVES
	wish("craft", 2, ["al_" + r], func() -> AlbumEye.Subject:
		var p: Vector3 = where.call()
		if p == Vector3.INF or g.sky.night > LIT or g.sky.heavy:
			return null
		if not moving_:
			var b: Game.Bld = g.occ.get(Vector2i(floori(p.x), floori(p.z)))
			if b == null:
				return null
			var s := building(b)
			var at_it := about(p, 1.8, 3)
			if not at_it.is_empty():   # somebody is at work there: the picture is of them, and of the place behind them
				s.who = at_it
			return s
		var s := AlbumEye.Subject.new()
		s.at = p
		s.who = about(p, 1.6, 3)
		s.box = AABB(Vector3(-0.7, 0.0, -0.7), Vector3(1.4, 0.6, 1.4))
		s.moves = where
		return s, 3.0 if moving_ else 5.0, 90.0 if moving_ else DaySky.DAY_LEN * 0.5)

## The people nearest to a place who are out of doors.
func about(p: Vector3, near: float, most: int) -> Array:
	var out: Array = []
	var c := Vector2(p.x, p.z)
	var a := g.agents
	for l: Array in [a.folk, a.kin, a.guards, a.heroes, a.clergy]:
		for u: Agents.Unit in l:
			if AlbumEye.fits(u) and not u.dead and u.pos.distance_to(c) < near:
				out.append(u)
	out.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.pos.distance_squared_to(c) < y.pos.distance_squared_to(c))
	return out.slice(0, most)

## Under the open sky: on the ground or on a road, in nobody's house.
func _outside(u: Agents.Unit) -> bool:
	var b: Game.Bld = g.occ.get(Vector2i(u.pos.floor()))
	return b == null or b.id == "jalan" or b.id == "padang"

func _sixty(u: Agents.Unit) -> void:
	if not active():
		return
	var w := wish("sixty", 2, ["al_sixty", Story.who(u)], func() -> AlbumEye.Subject:
		if not AlbumEye.fits(u) or g.sky.night > LIT or g.sky.raining or u.pack != "" or u.state in ["enter", "exit"] or u.lying or not _outside(u):
			return null
		var s := AlbumEye.Subject.new()
		s.at = u.node.global_position
		s.who = [u]
		for o: Agents.Unit in about(s.at, 1.5, 4):   # with whoever is beside them
			if o != u:
				s.who.append(o)
		s.zoom = 5.0
		return s, 10.0, DaySky.DAY_LEN * 0.7)
	w.over = func() -> bool: return u.gone or u.dead

# ---------- scenes ----------

func _scenes() -> void:
	var f: Festival = g.fest
	if f == null:
		return
	for a: Festival.Act in f.acts:
		if _acts.has(a):
			continue
		_acts[a] = true
		_scene(f, a)
	if _acts.size() > 40:
		for k: Variant in _acts.keys():
			if not f.acts.has(k):
				_acts.erase(k)

func _scene(f: Festival, a: Festival.Act) -> void:
	var w: Wish
	var see := scene.bind(f, a)
	var topic := Says.topic_of(g, a)
	if topic == "wedding":
		w = wish("wedding", 3, _line("wedding", ["log_wedding_c", "c:" + str(f.events.now.get("comm", "melayu"))]), see)
	elif topic == "birth":
		w = wish("birth", 3, _line("birth", ["al_birth"]), see)
	elif topic == "funeral":
		w = wish("funeral", 3, _line("funeral", ["log_funeral", "c:" + str(f.events.now.get("comm", "melayu"))]), see)
	elif topic.begins_with("th_"):
		var line := _line(topic, [])
		if line.is_empty() or not L.T.has(line[0]):
			return
		w = wish("arts", 1, line, see)
	elif topic == "mat":   # (Gawai's eve is often the day of another feast)
		w = wish("fest_eve", 3, ["al_fest_eve", "f:gawai"], see)
	elif topic != "mat_after" and not f.today.is_empty() and a.key in ["main", "show"] and not topic in ["fire", "flood", "grave", "worship"]:
		var id := str(f.today["id"])
		if f.hour() < 0.4:
			w = wish("fest", 3, ["al_fest", "f:" + id], see)
		else:
			w = wish("fest_eve", 3, ["al_fest_eve", "f:" + id], see)
	else:
		return
	w.wait = 5.0
	w.left = DaySky.DAY_LEN * 0.3
	w.over = func() -> bool: return a.over or not f.acts.has(a)

## The people of a scene, once most of them are in their place. Null: not yet.
func scene(f: Festival, a: Festival.Act) -> AlbumEye.Subject:
	if a.over or not f.acts.has(a) or a.where() == Vector3.ZERO:
		return null
	var quiet := Says.topic_of(g, a) == "funeral"
	var c := Vector2(a.where().x, a.where().z)
	var ready := 0
	var all := 0
	var who: Array = []
	for p: Festival.Part in a.parts:
		if p.inside or p.u == null:
			continue
		all += 1
		if p.mode == Festival.GO or p.mode == Festival.MARCH and f.today.is_empty():
			continue
		ready += 1
		if AlbumEye.fits(p.u) and p.u.pos.distance_to(c) < 4.2:
			who.append(p.u)
	if who.size() < mini(2, all) or ready < all * 0.65:
		return null
	who.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.pos.distance_squared_to(c) < y.pos.distance_squared_to(c))
	var s := AlbumEye.Subject.new()
	s.at = a.where()
	s.who = core(who, c, 7)
	s.shy = quiet
	s.zoom = 8.0
	return s

## Of the people of a scene, the nearest to its middle first: those who stand together there. The ones about the edge are
## left out, or everybody would be small.
func core(who: Array, c: Vector2, most: int) -> Array:
	var out: Array = []
	for u: Agents.Unit in who:
		var d := u.pos.distance_to(c)
		if out.size() >= most or out.size() >= 3 and d > 1.5 or out.size() >= 2 and d > 2.6:
			break
		out.append(u)
	return out

# ---------- ships, tigers, weather ----------

func _ships() -> void:
	var from := str(g.ship.get("from", "")) if not g.ship.is_empty() and g.ship.get("docked", false) else ""
	if from == _ship:
		return
	_ship = from
	if from == "" or al.had.has("ship:" + from):
		return
	var w := wish("ship", 2, ["al_ship", "s:" + from], func() -> AlbumEye.Subject:
		var n := g.agents.ship_node as MeshInstance3D
		if n == null or g.agents.ship_state != "docked" or g.sky.night > LIT or g.sky.heavy:
			return null
		var s := AlbumEye.Subject.new()
		s.box = n.global_transform * n.mesh.get_aabb()
		s.at = s.box.get_center()
		s.at.y = 0.0
		s.zoom = 9.0
		return s, 4.0, 200.0)
	w.once = "ship:" + from
	w.over = func() -> bool: return g.ship.is_empty()

func _tigers() -> void:
	if g.agents.foes.is_empty():
		return
	for t: Agents.Unit in g.agents.foes:
		if t.role != "tiger" or t.dead or t == _tiger or _since_last("tiger") < TIGER_DAYS:
			continue
		_tiger = t
		var had := int(g.stats.get("tigers", 0))
		var was := {"at": Vector2(-9, -9), "looks": 0}
		var w := wish("tiger", 2, ["al_tiger"], func() -> AlbumEye.Subject:
			if t.dead or not AlbumEye.fits(t):
				return null
			var ran: bool = t.pos.distance_to(was["at"]) > 0.35   # (running still: it has to stand, or it is behind something by then)
			was["at"] = t.pos
			was["looks"] = int(was["looks"]) + 1
			if ran and int(was["looks"]) < 20:
				return null
			var s := AlbumEye.Subject.new()
			s.at = t.node.global_position
			s.who = [t]
			for l: Array in [g.agents.guards, g.agents.heroes]:
				for u: Agents.Unit in l:
					if AlbumEye.fits(u) and u.foe == t and u.pos.distance_to(t.pos) < 3.2:
						s.who.append(u)
			if s.who.size() > 1:   # from the side: they face each other
				var to: Vector2 = s.who[1].pos - t.pos
				s.flank = atan2(to.x, to.y)
			s.zoom = 9.0
			s.quick = true
			return s if s.who.size() > 1 else null, 0.0, 120.0)
		w.over = func() -> bool: return t.dead or t.gone
		w.proof = func() -> bool: return int(g.stats.get("tigers", 0)) > had
		w.proof_left = 60.0

## Days since there was a picture of this kind.
func _since_last(what: String) -> int:
	for k in range(al.pics.size() - 1, -1, -1):
		if al.pics[k][Album.WHAT] == what:
			return g.day - int(al.pics[k][Album.DAY])
	return 999

func _wished(what: String) -> bool:
	return wishes.any(func(w: Wish) -> bool: return w.what == what)

var _storm_try := 0   # whose turn it is at the next look at a storm (_in_rain)

func _weather() -> void:
	if g.haz.storm > 0.0 and g.sky.heavy and g.sky.rain_strength > 0.8 and not _wished("storm") and _since_last("storm") >= WEATHER_DAYS and _since_last("flood") >= 1:
		var w := wish("storm", 2, ["al_storm"], func() -> AlbumEye.Subject:
			var out := _in_rain(_storm_try)
			_storm_try += 1
			if out.is_empty() or g.sky.night > 0.6:
				return null
			var s := AlbumEye.Subject.new()
			s.who = out
			s.at = (out[0] as Agents.Unit).node.global_position
			return s, 8.0, 100.0)
		w.over = func() -> bool: return g.haz.storm <= 0.0
	if g.haz.level > g.haz.peak * 0.75 and g.haz.evac != null and not _wished("flood") and _since_last("flood") >= WEATHER_DAYS:
		var since := Luck.ms()
		var w := wish("flood", 2, ["al_flood"], func() -> AlbumEye.Subject:
			if g.haz.evac == null or g.sky.night > 0.7:
				return null
			var best: Rescue.Boat
			for bt in g.haz.evac.boats:   # the sampan with the most people in it
				if bt.state != "rest" and (best == null or bt.riders.size() > best.riders.size()):
					best = bt
			if best == null or best.riders.is_empty() and Luck.ms() - since < 40000:   # (somebody will be fetched before long)
				return null
			var s := AlbumEye.Subject.new()
			var boat := best
			var where := func() -> Vector3: return Vector3(boat.pos.x, 0.0, boat.pos.y)
			s.at = where.call()
			for p: Festival.Part in best.crew + best.riders:
				s.who.append(p.u)
			s.box = AABB(Vector3(-0.7, 0.0, -0.7), Vector3(1.4, 0.7, 1.4))
			s.moves = where
			s.flank = best.yaw   # (a boat is best seen from its side)
			return s, 3.0, 120.0)
		w.over = func() -> bool: return g.haz.evac == null

## Two or three who are out in the rain together: the most first, and with every further try the next: whoever stands
## where a roof or a tree hides them from every side is not looked at again and again until the storm is over.
func _in_rain(turn := 0) -> Array:
	var all: Array = []
	for u: Agents.Unit in g.agents.folk:
		if AlbumEye.fits(u) and u.state != "enter" and u.state != "exit" and _outside(u) and Terrain.water_dist(u.pos.x, u.pos.y) > 1.0:
			var l := about(u.node.global_position, 1.4, 4).filter(_outside)
			if not l.is_empty() and not all.any(func(o: Array) -> bool: return o.has(u) and o.size() >= l.size()):   # (once each: the same few seen from another of them)
				all.append(l)
	if all.is_empty():
		return []
	var order := range(all.size())
	order.sort_custom(func(x: int, y: int) -> bool: return all[x].size() > all[y].size() or (all[x].size() == all[y].size() and x < y))
	return all[order[turn % order.size()]]

# ---------- quiet ones, while the player sits back ----------

func _calm() -> void:
	var mo: Moments = m.moments
	if mo == null or not mo.touring or mo.show.now == null or mo.show._phase != "":
		return
	var n: Shots.Shot = mo.show.now
	if n.kind != "wide" or mo.show.t < 5.0 or mo.show.stay - mo.show.t < 2.0:
		return
	var what := ""
	if n.key == "wide lights":
		what = "lights"
	elif n.key == "wide rain" and g.sky.night < 0.25 and g.sky.rain_strength > 0.4:
		what = "rain"
	elif g.sky.dawn > 0.5 and g.sky.night < 0.35 and not g.sky.raining:
		what = "dawn"
	if what == "" or _wished(what):
		return
	for k: String in CALM:
		if _since_last(k) < (QUIET_DAYS if k != what else SAME_DAYS):
			return
	var at := eye.rig.target
	if what == "rain":
		at = _roofs(at)
		if at == Vector3.INF or eye.screen and at.distance_to(eye.rig.target) > 3.0:
			return
	if what == "lights" and not g.glim.spots.is_empty():   # more of the water than of the land
		at = Vector3(g.glim.best().x - 0.3, 0, g.glim.best().y - 0.3)
	var w := wish(what, 0, ["al_" + what], func() -> AlbumEye.Subject:
		var s := AlbumEye.Subject.new()
		s.at = at
		s.wide = clampf(eye.rig.zoom, 7.0, 16.0 if what == "dawn" else 8.5)
		return s, 0.0, 6.0)
	w.over = func() -> bool: return mo.show.now != n

## Where most roofs stand together: the picture of the rain is of them. INF: nowhere three of them.
func _roofs(near: Vector3) -> Vector3:
	var at := Vector3.INF
	var most := 2.0
	var houses: Array = g.blds.filter(func(b: Game.Bld) -> bool: return D.B[b.id].has("pop") and not g.works.is_site(b))
	for b: Game.Bld in houses:
		var mid := Vector3.ZERO
		var n := 0
		for o: Game.Bld in houses:
			if absf(o.center().x - b.center().x) + absf(o.center().z - b.center().z) < 6.0:
				mid += o.center()
				n += 1
		var worth := n - 0.02 * b.center().distance_to(near)
		if n >= 3 and worth > most:
			most = worth
			at = mid / n
	return at
