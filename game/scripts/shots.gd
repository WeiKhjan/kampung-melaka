class_name Shots
extends RefCounted
## Sitting back: what there is to see in the kampung just now. The director (Programme) asks for the list at every
## change of picture and chooses from it; nothing here moves a camera, changes the kampung or throws a die.
##   wide     the kampung from afar, the harbour, the fields, the palace quarter, the lights on the water, rain on the roofs
##   place    a building with people at it: a workshop at work, a market with customers, the well, a place of worship,
##            a field, the arena, the landing; by night the tavern, the fire and the houses of the sleepers
##   group    any knot of three or more who stand near each other and do not walk, whoever put them there: found by
##            where they stand, so that what others add later is found without knowing it. Scenes of a feast and
##            customs count most
##   person   one villager, with a reason: a child at play, an elder, two who have stopped to talk, a craft, a tune
##   journey  somebody or something on its way: a porter with a load, the buffalo, a sampan on the water
## Each has its line of words (who or where, and what), asked for again while it is shown, since people change what they do.

const KINDS := ["wide", "place", "group", "person", "journey", "event"]
const NEAR := 0    # how far off the picture is taken from: these three take turns
const MIDDLE := 1
const FAR := 2
const KNOT := 1.2             # so near each other two people belong to one group
const SPREAD := 3.6           # a group wider than this is not one picture
const GROUP_ZOOM := 4.6       # never nearer than this to a group, or to somebody on their way
const JOURNEY_ZOOM := 4.8
const PLACE_ZOOM := 6.5
const WORSHIP := ["masjid", "tokong", "kuil", "kaamatan", "gawai", "datuk_kong", "kuil_kecil"]
const TRADE := ["pasar", "tukar", "kedai", "warung", "gerai", "chetti", "ikan_bakar", "kedai_tuak", "lihing"]
const CRAFT := ["tukang", "bangsal", "busut", "lombong", "balak", "kebun", "ladang", "sinseh", "tabib", "sekolah", "akademi", "kandang", "pemburu", "semaian"]
const WATER := ["jeti", "pangkalan", "pelabuhan", "tepian", "wakaf", "perigi"]
const SPORT := ["gelanggang", "padang", "sepak_raga", "sasar"]
const FIELDS := ["sawah", "ladang", "kebun"]
const AROUND: Array[Vector2] = [Vector2(0, 0), Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]
const NOT_A_PLACE := ["jalan", "pelita", "tebang", "pagar", "gate", "laluan", "lampu"]
const PLAY := ["do_play", "do_wau", "do_congkak", "do_cat"]
const DULL := ["do_look", "do_to_work", "do_work", "do_home", "do_walk", "do_hurry", "do_wait"]
## Doing-words that do not follow "is" (or 在, or "sedang") as they stand: [Chinese, English, Bahasa Melayu], "" = as it stands.
const SAID := {
	"do_smelt": ["", "at the bellows", ""],
	"do_pot": ["", "making pots", ""],
	"do_rest": ["歇息", "", ""],
	"do_sick": ["", "resting, ill", ""],
}
const BARE := ["do_boat", "do_hurt_wait", "do_hurt_walk", "do_gaze", "do_to_work", "do_home", "do_sway", "do_merry"]   # Chinese: these already say where or how

class Shot:
	var kind := ""
	var far := 1                     # NEAR, MIDDLE or FAR
	var at := Vector3.ZERO           # where it is (a journey: where it began)
	var zoom := 6.0
	var who: Array = []              # the people it is about (Agents.Unit)
	var b: Game.Bld                  # the building it is about
	var thing: Node3D                # what is followed that is no villager (the buffalo)
	var act: Festival.Act            # the scene of a feast it is
	var key := ""                    # what it is, for "not again so soon": "b12", "u34", "wide kampung"
	var words := Callable()          # its line, now
	var score := 0.0
	var why := ""                    # the reason it is worth a look (review)
	var tag := ""                    # "night" or "rain": a picture only that hour or that weather gives
	var rare := ""                   # something not seen every day (an album may want it): what

var g: Game
var a: Agents

func _init(game: Game) -> void:
	g = game
	a = game.agents

# ---------- who can be seen ----------

static func seen(u: Agents.Unit) -> bool:
	return u != null and not u.gone and is_instance_valid(u.node) and u.node.is_visible_in_tree() and u.ill <= 0.0 and not u.lying and not u.led

static func still(u: Agents.Unit) -> bool:
	return u.director != null or (not u.walking and u.vel < 0.05)

func people() -> Array:
	var out: Array = []
	for l: Array in [a.folk, a.kin, a.guards, a.heroes, a.clergy]:
		for u: Agents.Unit in l:
			if seen(u):
				out.append(u)
	if g.tours != null:   # visitors, and the kampung's own families out at the water
		for p: Tours.Party in g.tours.parties:
			for v: Tours.Guest in p.guests:
				if seen(v.u) and not out.has(v.u):
					out.append(v.u)
	return out

static func flat(u: Agents.Unit) -> Vector3:
	return Vector3(u.pos.x, 0, u.pos.y)

# ---------- the hour, in a word ----------

## The part of the day as a name: "Dusk", "Morning" (a lang.gd key).
func part() -> String:
	var t: float = g.sky.t
	if t >= 0.47 and t < 0.53:
		return "tv_dusk"
	var k := Moments.part_of(t)
	return "tv_dawn" if k == "pt_dawn" else k

static func _small(s: String) -> String:
	return s if L.lang == 0 or s.length() < 2 or s[1] != s[1].to_lower() else s[0].to_lower() + s.substr(1)

## "Kiah is weaving": a name and one of Life's doing-words made into a line.
static func is_doing(name_: String, key: String) -> String:
	var said: String = (SAID[key] as Array)[L.lang] if SAID.has(key) else ""
	if said == "":
		said = _small(L.t(key))
	if L.lang == 0 and (BARE.has(key) or said.begins_with("在")):
		return name_ + said
	return L.t("tv_is", [name_, said])

## "Day 13, dusk"; "Day 13, dusk, rain".
func day_line() -> String:
	var s := L.t("tv_day", [L.t("day", [g.day]), _small(L.t(part()))])
	return L.t("tv_day", [s, L.t("tv_wet")]) if wet() else s

## Does it rain so that one sees it?
func wet() -> bool:
	return g.sky.raining and g.sky.rain_strength > 0.25

## Are most of these doing nothing one would name (walking by, looking about)?
func dull_line(who: Array) -> bool:
	var n := 0
	for u: Agents.Unit in who:
		if DULL.has(Life.doing(u)):
			n += 1
	return n * 2 > who.size()

## A place, the hour, and what there is to say of it: a fire before anything else, then the water in it, then the rain.
func _at(b: Game.Bld) -> String:
	var name_ := L.t("b_" + b.id)
	match b.woe:
		"fire":
			return fire_line(b)
		"flood":
			return L.t("tv_flood", [name_])
		"scorch", "mend":
			return L.t("tv_scorch", [name_])
	return L.t("tv_at_wet" if wet() else "tv_at", [L.t(part()), name_])

## "The Watchtower is on fire", and who is at it.
func fire_line(b: Game.Bld) -> String:
	var hands := false
	for f in g.haz.fires:
		if f.b == b and f.act != null:
			for p in f.act.parts:
				hands = hands or p.mode == Festival.AT
	return L.t("tv_fire_hands" if hands else "tv_fire", [L.t("b_" + b.id)])

# ---------- the list ----------

## Everything worth a picture just now.
func find() -> Array[Shot]:
	var out: Array[Shot] = []
	var folk := people()
	var night: bool = g.sky.night > 0.55
	var rain: bool = g.sky.raining
	_wide(out, night, rain)
	_places(out, folk, night, rain)
	_groups(out, folk, rain)
	_persons(out, folk, rain)
	_journeys(out, folk)
	return out

func _new(kind: String, far: int, at: Vector3, zoom: float, key: String, score: float, why: String) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.far = far
	s.at = Vector3(clampf(at.x, 2.0, Terrain.N - 2.0), 0, clampf(at.z, 2.0, Terrain.N - 2.0))
	s.zoom = zoom
	s.key = key
	s.score = score
	s.why = why
	return s

# ---------- from afar ----------

func _wide(out: Array[Shot], night: bool, rain: bool) -> void:
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	var houses := Vector2.ZERO
	var nh := 0
	var fields := Vector2.ZERO
	var nf := 0
	var ripe := false
	for b in g.blds:
		if D.is_decor(b.id) or NOT_A_PLACE.has(b.id):
			continue
		var c := Vector2(b.center().x, b.center().z)
		lo = lo.min(c)
		hi = hi.max(c)
		if b.id == "rumah" or b.id == "rumah_panjang":
			houses += c
			nh += 1
		if FIELDS.has(b.id):
			fields += c
			nf += 1
			ripe = ripe or (b.id == "sawah" and Life.season(b.prog) == "ripe")
	if lo.x > hi.x:
		return
	var low: bool = g.sky.gold > 0.4 or g.sky.dawn > 0.4 or night   # the hours in which the whole of it is best to look at
	var mid := (lo + hi) * 0.5
	var span := maxf(hi.x - lo.x, hi.y - lo.y)
	var s := _new("wide", FAR, Vector3(mid.x, 0, mid.y), clampf(span * 0.8 + 4.0, 13.0, 21.0), "wide kampung", 3.2 + (2.0 if low else 0.0), "the kampung")
	s.words = day_line
	s.tag = "night" if night else ""
	out.append(s)
	for id: String in ["pelabuhan", "jeti", "pangkalan"]:
		var hb := g.find(id)
		if hb != null:
			s = _new("wide", FAR, hb.center() + Vector3(-1.5, 0, -1.5), 10.5, "wide harbour", 3.4 + (1.2 if low and not night else 0.0), "the harbour")
			s.b = hb
			s.words = _at.bind(hb)
			out.append(s)
			break
	if nf >= 2 and not night:
		fields /= float(nf)
		s = _new("wide", FAR, Vector3(fields.x, 0, fields.y), 10.5, "wide fields", 3.2 + (1.5 if ripe else 0.0), "the fields")
		s.words = func() -> String: return L.t("tv_fields_wet" if wet() else "tv_fields", [L.t(part())])
		out.append(s)
	var ist := g.find("istana")
	if ist != null:
		s = _new("wide", FAR, ist.center(), 11.0, "wide palace", 2.6 + (0.8 if low else 0.0), "the palace quarter")
		s.b = ist
		s.words = _at.bind(ist)
		out.append(s)
	if night and not rain and not g.glim.spots.is_empty():   # the lights lying on the water
		var w: Vector2 = g.glim.best()
		s = _new("wide", FAR, Vector3(w.x + 1.5, 0, w.y + 1.5), 10.0, "wide lights", 5.4, "the lights on the water")
		s.words = func() -> String: return L.t("tv_glim") if g.sky.night > 0.45 else day_line()
		s.tag = "night"
		out.append(s)
	if rain and nh > 0:
		houses /= float(nh)
		s = _new("wide", FAR, Vector3(houses.x, 0, houses.y), 10.0, "wide rain", 5.6, "rain on the roofs")
		s.words = func() -> String: return L.t("tv_rain") if g.sky.raining else day_line()
		s.tag = "rain"
		out.append(s)

# ---------- a place ----------

func _places(out: Array[Shot], folk: Array, night: bool, rain: bool) -> void:
	var asleep := night and folk.size() < 3
	var n_house := 0
	var at := {}   # building -> who stands at it (each asked once: nobody is looked for at every building)
	for u: Agents.Unit in folk:
		if not still(u):
			continue
		var mine := {}
		for d: Vector2 in AROUND:
			var b: Game.Bld = g.occ.get(Vector2i((u.pos + d).floor()))
			if b != null:
				mine[b] = true
		for b: Game.Bld in [u.work, u.visit]:
			if b != null and u.pos.distance_to(Vector2(b.center().x, b.center().z)) < 3.0:
				mine[b] = true
		for b: Game.Bld in mine:
			if not at.has(b):
				at[b] = []
			(at[b] as Array).append(u)
	for b in g.blds:
		if NOT_A_PLACE.has(b.id) or b.node == null or D.flat(b.id) or D.passable(b.id):
			continue
		var who: Array = at.get(b, [])
		var busy := 0
		for u: Agents.Unit in who:
			if not DULL.has(Life.doing(u)):
				busy += 1
		var decor := D.is_decor(b.id)
		var s: Shot = null
		if who.size() >= (2 if decor else 1) and busy > 0:
			var sc := 3.0 + 0.5 * minf(who.size(), 5.0)
			var why := "people at it"
			if WORSHIP.has(b.id) and who.size() >= 2:
				sc += 1.5
				why = "a place of worship"
			elif TRADE.has(b.id) and who.size() >= 2:
				sc += 1.5 + (1.5 if night else 0.0)
				why = "a market with customers" if not night else "the tavern and the stalls by night"
			elif CRAFT.has(b.id):
				sc += 1.0
				why = "work being done"
			elif WATER.has(b.id):
				sc += 1.0
				why = "people at the water"
			elif SPORT.has(b.id):
				sc += 1.5
				why = "the arena"
			elif b.id == "sawah" and Life.season(b.prog) == "ripe":
				sc += 2.0
				why = "a field at harvest"
			s = _new("place", MIDDLE, b.center(), PLACE_ZOOM, "b%d" % b.uid, sc, why)
			s.who = who
			s.words = _at.bind(b)
			if night:
				s.tag = "night"
		elif night and b.id == "unggun":
			s = _new("place", MIDDLE, b.center(), 5.5, "b%d" % b.uid, 4.2, "the fire")
			s.words = _at.bind(b)
			s.tag = "night"
		elif asleep and (b.id == "rumah" or b.id == "rumah_panjang") and n_house < 6:
			n_house += 1
			s = _new("place", MIDDLE, b.center(), PLACE_ZOOM, "b%d" % b.uid, 3.6, "the sleepers")
			s.words = func() -> String: return L.t("tv_asleep") if g.sky.night > 0.45 else _at(b)
			s.tag = "night"
		elif rain and b.id == "rumah" and n_house < 4:
			n_house += 1
			s = _new("place", MIDDLE, b.center(), PLACE_ZOOM, "b%d" % b.uid, 4.4, "rain on a roof")
			s.words = func() -> String: return L.t("tv_rain") if g.sky.raining else day_line()
			s.tag = "rain"
		elif b.id == "istana":   # there is always the palace
			s = _new("place", MIDDLE, b.center(), PLACE_ZOOM + 1.0, "b%d" % b.uid, 1.0, "the palace")
			s.words = _at.bind(b)
		if s != null:
			s.b = b
			out.append(s)

# ---------- a group ----------

func _groups(out: Array[Shot], folk: Array, rain: bool) -> void:
	var p: Array = []
	for u: Agents.Unit in folk:
		if still(u):
			p.append(u)
	var root: Array[int] = []
	root.resize(p.size())
	for i in p.size():
		root[i] = i
	for i in p.size():
		var pi: Vector2 = (p[i] as Agents.Unit).pos
		for j in range(i + 1, p.size()):
			if pi.distance_squared_to((p[j] as Agents.Unit).pos) < KNOT * KNOT:
				var ri := i
				while root[ri] != ri:
					ri = root[ri]
				var rj := j
				while root[rj] != rj:
					rj = root[rj]
				if ri != rj:
					root[maxi(ri, rj)] = mini(ri, rj)
	var knots := {}
	for i in p.size():
		var r := i
		while root[r] != r:
			r = root[r]
		if not knots.has(r):
			knots[r] = []
		(knots[r] as Array).append(p[i])
	var part := {}   # who has a part in a scene -> that scene (Unit.director is the Festival, whichever scene it is)
	if g.fest != null:
		for x: Festival.Act in g.fest.acts:
			for q: Festival.Part in x.parts:
				part[q.u] = x
	for k: int in knots:
		var who: Array = knots[k]
		if who.size() < 3:
			continue
		var act: Festival.Act = null
		var rite := false
		var tune := false
		var does := {}
		for u: Agents.Unit in who:
			if part.has(u):
				act = part[u]
			rite = rite or u.rite != ""
			tune = tune or u.song or u.clocked
			var d := Life.doing(u)
			does[d] = int(does.get(d, 0)) + 1
		var doing := ""
		var most := 0
		for d: String in does:
			var n := int(does[d]) * (1 if DULL.has(d) else 3)
			if n > most or (n == most and d < doing):
				most = n
				doing = d
		# In a busy square a knot runs on from one stranger to the next: the group is those who do the one thing together.
		if act != null or not DULL.has(doing):
			var same: Array = []
			for u: Agents.Unit in who:
				if Life.doing(u) == doing or (act != null and part.get(u) == act):
					same.append(u)
			if same.size() >= 3:
				who = same
			elif who.size() > 5:
				continue
		elif who.size() > 6:
			continue
		var c := Vector2.ZERO
		for u: Agents.Unit in who:
			c += u.pos
		c /= float(who.size())
		var wide := 0.0
		for u: Agents.Unit in who:
			wide = maxf(wide, u.pos.distance_to(c))
		if wide > SPREAD:
			continue
		var sc := 4.5 + 0.4 * minf(who.size(), 8.0)
		var why := "three or more together"
		if act != null:
			sc += 6.0
			why = "a scene of a feast"
		elif rite:
			sc += 5.0
			why = "a custom"
		elif tune:
			sc += 2.0
			why = "doing one thing together"
		elif DULL.has(doing):
			sc -= 3.5   # (standing about: only where there is nothing else)
		if rain and doing == "do_shelter":
			sc += 3.0
			why = "sheltering from the rain"
		var s := _new("group", MIDDLE, Vector3(c.x, 0, c.y), GROUP_ZOOM, "g%d" % (who[0] as Agents.Unit).serial, sc, why)
		s.who = who
		s.act = act
		if act != null:
			s.rare = "feast"
		elif rite:
			s.rare = "custom"
		if rain and doing == "do_shelter":
			s.tag = "rain"
		elif g.sky.night > 0.55:
			s.tag = "night"
		s.words = _group_line.bind(who, doing)
		out.append(s)

## Whoever of a group has gone their own way is no longer of it, for good: the one farthest off first, one at a time. (When two walk
## off and two stay, the middle of all is between them and nobody is near it.) The programme does so while the picture is up, and
## the line, which has this same array, is then about those the camera shows.
static func part_ways(who: Array) -> void:
	while true:
		var c := Vector2.ZERO
		var n := 0
		for u: Agents.Unit in who:
			if seen(u):
				c += u.pos
				n += 1
		if n < 2:
			return
		c /= n
		var far: Agents.Unit = null
		for u: Agents.Unit in who:
			if seen(u) and (far == null or u.pos.distance_squared_to(c) > far.pos.distance_squared_to(c)):
				far = u
		if far.pos.distance_to(c) < EventCam.ABOUT:
			return
		who.erase(far)

func _group_line(who: Array, was: String) -> String:
	var does := {}
	var first := {}
	var n := 0
	for u: Agents.Unit in who:
		if not seen(u):
			continue
		n += 1
		var d := Life.doing(u)
		does[d] = int(does.get(d, 0)) + 1
		if not first.has(d):
			first[d] = u
	var doing := ""
	var most := 0
	for d: String in does:
		var k := int(does[d]) * (1 if DULL.has(d) else 3)
		if k > most or (k == most and d < doing):
			most = k
			doing = d
	if n == 0:
		return ""
	if doing == "":
		doing = was
	var lead: Agents.Unit = first.get(doing, who[0])
	if n > 1 and DULL.has(doing):   # standing about at a place: the place and the hour say more than "looking about"
		for d: Vector2 in AROUND:
			var b: Game.Bld = g.occ.get(Vector2i((lead.pos + d).floor()))
			if b != null and L.T.has("b_" + b.id) and not NOT_A_PLACE.has(b.id) and not D.is_decor(b.id):
				return _at(b)
	if n == 1:
		return is_doing(a.name_of(lead), doing)
	var said: String = (SAID[doing] as Array)[L.lang] if SAID.has(doing) else ""
	if said == "":
		said = _small(L.t(doing))
	if n == 2:
		for u: Agents.Unit in who:
			if seen(u) and u != lead:
				return L.t("tv_pair", [a.name_of(lead), a.name_of(u), said])
	return L.t("tv_group", [a.name_of(lead), n if L.lang == 0 else n - 1, said])

# ---------- one person ----------

func _persons(out: Array[Shot], folk: Array, rain: bool) -> void:
	for u: Agents.Unit in folk:
		if u.director != null or (u.walking and u.vel > 0.05):   # (in a scene: that is a group's picture; on their way: a journey's)
			continue
		var d := Life.doing(u)
		var sc := 1.0
		var why := ""
		var pair: Agents.Unit = u.mate if u.mate != null and seen(u.mate) and u.mate.mate == u and u.state == "chat" else null
		if u.age == 0 and PLAY.has(d):
			sc = 4.6
			why = "a child at play"
		elif u.song or d == "do_music" or d == "do_dance":
			sc = 4.6
			why = "a tune"
		elif pair != null and u.serial < pair.serial:
			sc = 4.2 if u.fem != pair.fem and u.wed == 0 and pair.wed == 0 and u.age == 1 and pair.age == 1 else 3.4
			why = "two who have stopped to talk"
		elif pair != null:
			continue   # (the other of the two stands for both)
		elif u.age == 2 and not DULL.has(d):
			sc = 4.0
			why = "an elder"
		elif u.work != null and u.beat != null and u.beat.anim != "idle" and not DULL.has(d):
			sc = 3.6
			why = "at their craft"
		elif u.visit != null and u.seat != "":
			sc = 3.2
			why = "at table of an evening"
		elif not DULL.has(d):
			sc = 3.0
			why = "what they are doing"
		if rain and d == "do_shelter":
			sc += 2.5
			why = "sheltering from the rain"
		if why == "":
			continue
		var s := _new("person", NEAR, flat(u), 3.6, "u%d" % u.serial, sc, why)
		s.who = [u, pair] if pair != null else [u]
		if rain and d == "do_shelter":
			s.tag = "rain"
		elif g.sky.night > 0.55:
			s.tag = "night"
		if pair != null:
			s.words = func() -> String:
				var k := Life.doing(u)
				var said: String = (SAID[k] as Array)[L.lang] if SAID.has(k) else ""
				return L.t("tv_pair", [a.name_of(u), a.name_of(pair), said if said != "" else _small(L.t(k))])
		else:
			s.words = func() -> String: return is_doing(a.name_of(u), Life.doing(u))
		out.append(s)

# ---------- on the way ----------

func _journeys(out: Array[Shot], folk: Array) -> void:
	for u: Agents.Unit in folk:
		if u.director != null:
			continue
		var s: Shot = null
		if u.afloat and not u.aboard:   # in a sampan between two landings
			s = _new("journey", MIDDLE, flat(u), JOURNEY_ZOOM, "u%d" % u.serial, 6.2, "a sampan on the water")
			s.words = func() -> String: return L.t("tv_cross", [a.name_of(u)])
			s.rare = "boat"
		elif u.pack != "" and u.vel > 0.25 and u.cargo != "":
			s = _new("journey", MIDDLE, flat(u), JOURNEY_ZOOM, "u%d" % u.serial, 4.8 + (0.6 if u.bear != "carry" else 0.0), "a porter with a load")
			var load_: String = u.cargo
			s.words = func() -> String:
				return L.t("tv_carry", [a.name_of(u), _small(L.t(load_))]) if L.T.has(load_) and u.pack != "" else is_doing(a.name_of(u), Life.doing(u))
		if s != null:
			s.who = [u]
			out.append(s)
	if g.outing.on_show():   # the litter or the royal elephant on a feast day
		var c := _new("journey", MIDDLE, g.outing.where(), JOURNEY_ZOOM, "court " + ("bath" if g.outing.st == "wash" else ""), 8.5, "the court goes out")
		c.who = g.outing.cast()
		c.thing = g.outing.body()
		c.words = g.outing.words
		c.rare = "court"
		out.append(c)
	for b in g.blds:   # the buffalo, when it is about
		if b.node == null or not b.node.has_meta("kerbau"):
			continue
		var k := b.node.get_meta("kerbau") as Kerbau
		if k == null or not is_instance_valid(k) or not k.is_visible_in_tree() or not (k.doing in ["walk", "plough"]):
			continue
		var s := _new("journey", MIDDLE, k.global_position, JOURNEY_ZOOM, "k%d" % b.uid, 5.0 + (1.4 if k.doing == "plough" else 0.0), "the buffalo")
		s.thing = k
		s.b = b
		s.words = func() -> String: return L.t("tv_plough") if is_instance_valid(k) and k.doing == "plough" else L.t("tv_buffalo", [L.t("b_" + b.id)])
		if k.doing == "plough":
			s.rare = "plough"
		out.append(s)
