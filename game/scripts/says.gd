class_name Says
extends RefCounted
## What somebody says just now: words that fit the moment. Talk used to draw every bubble from one pool; here the
## nearest thing to the speaker decides, and the general lines are spoken only where nothing nearer is to be said.
##
## The order, nearest first (tiers() builds it, choose() draws from it):
##   hush    a funeral, the graves, a house in mourning, the grieving: the respectful sets (RESPECT) and nothing else
##   ill     somebody who is ill, or a wounded warrior
##   scene   the scene the speaker has a part in or stands watching: the day's feast and their part in it (host or
##           guest; eating, looking on, the fireworks), a wedding, a new baby, Sports Day, a fire, a flood, the
##           small things of the night, the day's story
##   feast   the feast of the day, the day before or the morning after, for its own people and, differently, for
##           their neighbours of the other communities
##   news    what has happened in the kampung today: a wedding, a baby, a ship in port, a building finished
##   pair    who the two people are to one another: parent and child, old and young, husband and wife, friends,
##           neighbours, people of two communities, seller and buyer, a worker and whoever lends a hand, a visitor
##           or a hero a few steps away
##   doing   what the speaker is doing: their trade, what the workshop lacks or is full of, the load on the
##           shoulder, the way to work or home, a game, an evening out
##   self    how things stand with them: hungry, without a house, new here, just grown up, merry
##           (the mood of the whole kampung is small talk, with the general lines)
##   place   where they are and when: the well, the jetty, the field, the market, rain, morning, evening, night
##   general small talk for no moment in particular (Talk: gen, the person's trait, the season of the winds)
## The nearest tier that has anything weighs most, the next two a little, so that people do not all say one thing;
## the general tier is drawn from only when it is the nearest, i.e. when there is nothing else.
##
## The words are data: says_fest.gd, says_life.gd, says_work.gd, talk.gd and WaterPlay.WORDS, each line [中文, English, Melayu].
## Nothing here draws a random number: the choice is a hash of who speaks and of the time slot, so a short run
## (Cabaran) plays out the same whether anybody looks at the bubbles or not.

## The only words spoken at a funeral, among the graves, in a house in mourning and by the grieving.
const RESPECT: Array[String] = ["res_family", "res_near", "res_grave", "hy_grief"]
const HUSH := 10.0                # tiles round a funeral within which nothing else is said
const STILL := "-"                 # hush(): a moment at which this person says nothing at all
const WEIGHT: Array[int] = [4, 2, 1]   # the nearest tier that has words, the next, the one after
const TIERS: Array[String] = ["hush", "ill", "scene", "feast", "news", "pair", "doing", "self", "place", "general"]
## Nobody talks through these (Life.DOING: do_pray).
const PRAYING: Array[String] = ["solat", "doa", "incense", "kneel_pray", "offer", "aarti", "chant", "bless", "miring", "bell"]
## What people are seen doing with their mouths open: somebody at this may be given a bubble (Walk).
const ALOUD: Array[String] = ["talk", "haggle", "haggle_sell", "sell", "serve", "call_in", "shout", "guide_tell", "cheer", "laugh", "teach", "fetch_wait", "tale_tell"]
const PLACES := {"perigi": "at_well", "jeti": "at_jetty", "sawah": "at_field", "pasar": "at_market", "tukar": "at_market"}
const NEAR_PLACE := 1.6           # tiles from the edge of such a place

## What was chosen: the words, the set they came from and the tier that set belongs to ("" words: nothing is said).
class Said:
	var text := ""
	var key := ""
	var tier := ""

static var _built := {}           # the building last finished: {"day", "home", "at"} (Walk tells: built())
static var _memo := {}            # serial -> [salt, language, words]: the card asks every frame

# ---------- the words ----------

## The lines of a set ([] = there is no such set).
static func lines(key: String) -> Array:
	for t: Dictionary in [SaysFest.LINES, SaysLife.LINES, SaysWork.LINES, WaterPlay.WORDS, Talk.LINES, BoatTrips.WORDS, DayLife.WORDS]:
		if t.has(key):
			return t[key]
	return []

static func has(key: String) -> bool:
	return not lines(key).is_empty()

## Every set there is, with the tier it is spoken in (for the check and the report).
static func sets() -> Dictionary:
	var out := {}
	for t: Dictionary in [SaysFest.LINES, SaysLife.LINES, SaysWork.LINES, WaterPlay.WORDS, Talk.LINES, BoatTrips.WORDS, DayLife.WORDS]:
		for k: String in t:
			out[k] = tier_of(k)
	return out

## The tier a set belongs to, by its name.
static func tier_of(k: String) -> String:
	if RESPECT.has(k):
		return "hush"
	if k == "ill" or k.begins_with("hurt_"):
		return "ill"
	if k.begins_with("part_") or k.begins_with("sport_") or k.begins_with("night_") or k.begins_with("th_") or k.begins_with("water_") or k.begins_with("boat_") or k.begins_with("day_") or k in ["fire", "flood", "wed_family", "wed_guest", "wed_child", "birth_family", "birth_guest"]:
		return "scene"
	if k.begins_with("f_"):
		return "feast"
	if k in ["wed_news", "birth_news", "ship", "built", "built_home", "durian"]:
		return "news"
	if k.begins_with("kid_to_") or k.begins_with("rite_") or k.begins_with("sell") or k.begins_with("buy") or k.begins_with("market_") or k in ["parent_to_kid", "elder_to_kid", "young_to_elder", "elder_to_young", "spouse", "friend", "neighbour", "cross", "elder_to_elder", "help_thanks", "to_visitor", "to_guard", "to_hero"]:
		return "pair"
	if k.begins_with("job_") or k.begins_with("fetch_") or k.begins_with("carry") or k.begins_with("play") or k.begins_with("hero") or k.begins_with("woe_") or (k.begins_with("at_") and not PLACES.values().has(k)) \
			or k in ["work", "lack", "plenty", "no_tree", "idle", "to_work", "go_home", "shelter", "gaze", "school", "guard", "visitor", "guide", "outing"]:
		return "doing"
	if k.begins_with("hy_") or k in ["hungry", "homeless", "new", "grown", "wed", "tipsy", "child", "elder"]:
		return "self"
	if k.begins_with("at_") or k in ["rain", "storm", "morning", "evening", "night", "harvest", "ears"]:
		return "place"
	return "general"

# ---------- what is going on round somebody ----------

## The scene somebody has a part in, or stands watching (null: none).
static func act_of(g: Game, u: Agents.Unit) -> Festival.Act:
	var f: Festival = g.fest
	if f == null:
		return null
	if u.director != null:
		for a: Festival.Act in f.acts:
			if a.over:
				continue
			for p: Festival.Part in a.parts:
				if p.u == u:
					return a
	if u.look != 0 and u.state == "look":
		for a: Festival.Act in f.acts:
			if not a.over and a.get_instance_id() == u.look:
				return a
	return null

## What the people of a scene talk about: what it was given (Festival.about), else the fire, the flood, or the feast.
static func topic_of(g: Game, a: Festival.Act) -> String:
	if a == null:
		return ""
	if a.topic != "":
		return a.topic
	if a.key.begins_with("fire"):
		return "fire"
	if a.key.begins_with("evac"):
		return "flood"
	var f: Festival = g.fest
	if f == null:
		return ""
	if not f.today.is_empty():
		return "feast"
	if a.key == "main" and f.events != null:   # (a household's own day, however its scene was begun)
		return str(f.events.now.get("kind", ""))
	return ""

## Is the day's feast (or the one before, or after) this person's own?
static func host(e: Dictionary, u: Agents.Unit) -> bool:
	return not e.is_empty() and (e["comm"] as Array).has(u.comm)

## The respectful set for this moment ("" = it is not such a moment): at a funeral, in a house in mourning, among
## the graves, and for somebody who grieves. STILL for whoever is merely near a funeral: they say nothing.
static func hush(g: Game, u: Agents.Unit, act: Festival.Act = null) -> String:
	var f: Festival = g.fest
	var topic := topic_of(g, act)
	var mourns := f != null and f.events != null and f.events.mourns(u)
	if topic == "funeral":
		return "res_family" if mourns else "res_near"
	if topic == "grave":
		return "res_grave"
	if mourns:
		return "res_family"
	if f != null:
		for a: Festival.Act in f.acts:
			if not a.over and topic_of(g, a) == "funeral":
				var w := a.where()
				if Vector2(w.x, w.z).distance_to(u.pos) < HUSH:
					return STILL
	for b: Game.Bld in g.blds:
		if D.B[b.id].get("rest", false) and _at(b, u.pos, 0.4):
			return "res_grave"
	if g.hayat != null and g.hayat.says(u).has("hy_grief"):
		return "hy_grief"
	return ""

## Somebody who says nothing at all just now: asleep, at prayer, leading a rite, or in a scene of worship.
static func silent(g: Game, u: Agents.Unit, act: Festival.Act = null) -> bool:
	if u.role == "clergy" or u.gone or u.dead or u.anim in ["sleep", "hurt_lie", "hurt_doze"] or PRAYING.has(u.anim) or not is_instance_valid(u.node) or not u.node.visible:
		return true
	if not g.agents.raid.is_empty() or u.state in ["fight", "advance", "flee"]:   # (no small talk while raiders are ashore)
		return true
	if act != null and act.has_meta(&"hush"):   # (they listen for something: HillDays.Bird)
		return true
	var topic := topic_of(g, act)
	if topic == "worship" or (topic.begins_with("night_") and not has(topic)):
		return true
	return _spot(g, u) == "pray"

static func _at(b: Game.Bld, p: Vector2, pad: float) -> bool:
	return p.x > b.i - pad and p.x < b.i + b.w() + pad and p.y > b.j - pad and p.y < b.j + b.d() + pad

## The kind of place somebody has taken for the evening ("" = none): eat, shop, browse, shore, show, sport, ...
static func _spot(g: Game, u: Agents.Unit) -> String:
	if u.visit == null or u.place < 0 or u.state != "ev_at" or not g.blds.has(u.visit):
		return ""
	var l: Array = g.agents._spots(u.visit)
	return str((l[u.place] as Array)[5]) if u.place < l.size() and (l[u.place] as Array).size() > 5 else ""

static func _free(u: Agents.Unit) -> bool:   # not at work, nor on the way there, nor under a load
	return not (u.state in ["work", "to_work", "work_walk", "to_tree", "pickup", "haul", "fetch", "bring", "chop", "planting", "to_plant", "hunt", "butcher", "thread_go", "thread_quay", "thread_off", "thread_home"]) and u.cargo == "" and u.pack == ""

static func _first(keys: Array) -> String:   # the first of these sets that there is
	for k: String in keys:
		if has(k):
			return k
	return ""

static func _add(out: Array, keys: Array) -> void:
	for k: String in keys:
		if k != "" and has(k) and not out.has(k):
			out.append(k)

# ---------- the tiers ----------

## The sets this person could speak from just now, nearest first: [[tier, [set, ...]], ...]; tiers with nothing in
## them are left out. `m` is whom they are speaking to, if anybody; `hint` what only the caller knows
## ({"help": the building where the player's villager is lending a hand}). `arg` is given the good a line names.
static func tiers(g: Game, u: Agents.Unit, m: Agents.Unit = null, hint := {}, arg: Array = []) -> Array:
	var out: Array = []
	var f: Festival = g.fest
	var act := act_of(g, u)
	var topic := topic_of(g, act)
	var quiet := hush(g, u, act)
	if quiet == STILL:
		return []
	if quiet != "":
		return [["hush", [quiet]]]
	if silent(g, u, act):
		return []
	if u.ill > 0.0:
		return [["ill", ["ill"]]]
	if u.state == "recover":   # a wounded warrior: waiting at the arena, on the way to a bed, in it (Wounded)
		return [["ill", ["hurt_bed" if u.lying else ("hurt_way" if u.visit != null else "hurt_wait")]]]
	var today: Dictionary = f.today if f != null else {}
	var mine := host(today, u)
	var watching := act != null and u.director == null
	# the scene they are in, or watching
	var sc: Array = []
	match topic:
		"feast":
			var id := str(today["id"])
			var part := ""
			if u.anim.contains("eat") or u.anim == "drink":
				part = "part_eat"
			elif act.key.begins_with("fw"):
				part = "part_fw"
			elif act.key.begins_with("kids"):
				part = "part_kids"
			elif act.key.begins_with("crack"):
				part = "part_crack"
			elif watching:
				part = "part_watch"
			elif act.key.begins_with("play"):
				part = "part_play"
			elif act.key.begins_with("walk"):
				part = "part_walk"
			_add(sc, [_first(["f_%s_day" % id, "f_day"]) if mine else _first(["f_%s_guest" % id, "f_guest"]), part])
		"wedding":
			_add(sc, ["wed_child" if u.age == 0 else ("wed_family" if _household(g, u) else "wed_guest")])
		"birth":
			_add(sc, ["birth_family" if _household(g, u) else "birth_guest"])
		"sport":
			if watching or u.anim in ["cheer", "clap", "watch"]:
				_add(sc, ["sport_cheer", "sport_team_%d" % g.sports.team_of(u)])
			else:
				_add(sc, ["sport_play"])
		"fire", "flood":
			_add(sc, [topic])
		"":
			pass
		_:
			_add(sc, [topic, "part_watch" if watching and not topic.begins_with("night_") else ""])
	if u.director != null and u.director == g.water:   # at play in the water, on the way there or home from it
		_add(sc, g.water.words(u))
	if u.director != null and u.director == g.boats:   # on the way to the landing boat, waiting for it, in it
		_add(sc, g.boats.words(u))
	_add(sc, g.day_life.words(u))   # one of the scenes of the hours of the day
	if not sc.is_empty():
		out.append(["scene", sc])
	# the feast: the day, the day before, the morning after
	var free := _free(u)
	var fe: Array = []
	if f != null:
		if not today.is_empty():
			var id := str(today["id"])
			if mine:
				_add(fe, [_first(["f_%s_day" % id, "f_day"])])
			elif free:
				_add(fe, [_first(["f_%s_guest" % id, "f_guest"])])
		elif not f.eve_of().is_empty():
			var e: Dictionary = f.eve_of()
			if host(e, u):
				_add(fe, [_first(["f_%s_eve" % str(e["id"]), "f_eve"])])
			elif free:
				_add(fe, ["f_eve_guest"])
		elif f.hour() < 0.2:
			var y: Dictionary = f.on_day(g.day - 1)
			if host(y, u):
				_add(fe, [_first(["f_%s_after" % str(y["id"]), "f_after"])])
			elif not y.is_empty() and free:
				_add(fe, ["f_after_guest"])
	if not fe.is_empty():
		out.append(["feast", fe])
	# what has happened today
	var nw: Array = []
	var ev: Dictionary = f.events.now if f != null and f.events != null else {}
	match str(ev.get("kind", "")):
		"wedding":
			_add(nw, ["wed_family" if _household(g, u) else "wed_news"])
		"birth":
			_add(nw, ["birth_family" if _household(g, u) else "birth_news"])
	if u.role == "villager" or u.role == "kin":
		if not _built.is_empty() and int(_built["day"]) == g.day and (_built["at"] as Vector2).distance_to(u.pos) < 7.0:
			_add(nw, ["built_home" if bool(_built["home"]) else "built"])
		if not g.ship.is_empty() and g.ship.get("docked", false) and free:
			_add(nw, ["ship"])
		if f != null and f.threads != null and free:
			_add(nw, [f.threads.topic()])
		if g.story != null and g.story.fruit() and free:
			_add(nw, ["durian"])
	if not nw.is_empty():
		out.append(["news", nw])
	# the two of them
	var pr: Array = []
	if m != null:
		_add(pr, pair(g, u, m))
	if hint.get("help", null) != null and u.work == hint["help"] and u.state == "work":
		_add(pr, ["help_thanks"])
	var spot := _spot(g, u)
	if spot in ["eat", "shop", "browse", "drink", "pub"]:
		_add(pr, [_first(["buy_" + u.visit.id, "buy"])])
	elif u.state == "work" and u.work != null and u.anim in ["sell", "haggle_sell", "serve", "call_in"]:
		_add(pr, [_first(["sell_" + u.work.id, "sell"])])
	var cloth := g.stall.words(u)   # (at the cloth stall: what fits the moment, and a kind word in the street)
	if cloth != "":
		_add(pr, [cloth])
	elif u.state in ["mk_at", "mk_home"] and g.selling.of(u) != null:   # (at market, and on the way home from it)
		if u.age == 0:
			_add(pr, ["market_kid"])
		elif u.state == "mk_at":
			_add(pr, [_first(["buy_" + g.selling.of(u).b.id, "buy"])])
		elif g.selling.of(u).got:
			_add(pr, ["market_home"])
	if m == null and (u.role == "villager" or u.role == "kin") and free:   # (nobody in particular before them, a hero a few steps away)
		for h: Agents.Unit in g.agents.heroes:
			if not h.gone and h.node.visible and h.pos.distance_to(u.pos) < 2.5:
				_add(pr, ["to_hero"])
				break
	if m == null and (u.role == "villager" or u.role == "kin") and free and g.tours != null:
		for p: Tours.Party in g.tours.parties:
			if not p.local and not p.guests.is_empty() and p.guests[0].u != null and p.guests[0].u.pos.distance_to(u.pos) < 3.0:
				_add(pr, ["to_visitor"])
				break
	if not pr.is_empty():
		out.append(["pair", pr])
	# what they are doing
	var dg: Array = []
	_add(dg, doing(g, u, spot, arg))
	if not dg.is_empty():
		out.append(["doing", dg])
	# how things stand with them
	var sf: Array = []
	if u.tipsy > 0:
		_add(sf, ["tipsy"])
	if g.hayat != null and u.role != "visitor":
		_add(sf, g.hayat.says(u))
	if u.role == "villager":
		if g.hungry:
			_add(sf, ["hungry"])
		if u.home == null:
			_add(sf, ["homeless"])
		if u.kid != 0 and u.since > 0 and g.day - u.since >= Events.GROWN and g.day - u.since <= Events.GROWN + 6:
			_add(sf, ["grown"])
		elif u.since > 0 and g.day - u.since <= 3 and u.kid == 0:
			_add(sf, ["new"])
		if u.wed > 0 and u.state == "home":
			_add(sf, ["wed"])
	elif u.role == "kin":
		_add(sf, ["child" if u.age == 0 else "elder"])
	if not sf.is_empty():
		out.append(["self", sf])
	# where they are, and when
	var pl: Array = []
	if u.role != "visitor":
		if g.haz != null and g.haz.storm > 0.0:
			_add(pl, ["storm"])
		elif g.sky.raining:
			_add(pl, ["rain"])
		if free:
			for b: Game.Bld in g.blds:
				if PLACES.has(b.id) and _at(b, u.pos, NEAR_PLACE):
					_add(pl, ["harvest" if b.id == "sawah" and Life.season(b.prog) == "ripe" else str(PLACES[b.id])])
					break
		var t: float = g.sky.t
		if t < 0.1 or t >= D.WAKE_AT:
			_add(pl, ["morning"])
		elif t >= D.WORK_END and t < D.SLEEP_AT:
			_add(pl, ["evening"])
		elif t >= D.SLEEP_AT:
			_add(pl, ["night"])
	if not pl.is_empty():
		out.append(["place", pl])
	# small talk for no moment in particular
	var gn: Array = []
	if u.role == "villager" or u.role == "kin":
		_add(gn, ["gen", "tr_" + Talk.trait_of(u), "sea_" + g.story.season() if g.story != null else ""])
		if u.role == "villager":   # (the mood of the kampung is small talk: it is not the first thing on everybody's lips)
			_add(gn, ["glad" if g.happy >= 80.0 else ("glum" if g.happy < 35.0 else "")])
	else:
		_add(gn, ["gen"])
	out.append(["general", gn])
	return out

static func _household(g: Game, u: Agents.Unit) -> bool:   # of the house where today's wedding or birth is
	var ev: Dictionary = g.fest.events.now if g.fest != null and g.fest.events != null else {}
	return u.home != null and str(ev.get("home", "")) == Events.key(u.home)

## Who two people are to one another, as the sets `u` would speak from to `m`.
static func pair(g: Game, u: Agents.Unit, m: Agents.Unit) -> Array:
	if m.role == "hero":
		return ["to_hero"]
	if m.role == "pendekar":
		return ["to_guard"] if u.role != "pendekar" else []
	if m.role == "visitor":
		return ["to_visitor"] if u.role != "visitor" else []
	if not (u.role == "villager" or u.role == "kin") or not (m.role == "villager" or m.role == "kin"):
		return []
	if u.wed > 0 and u.wed == m.pid:
		return ["spouse"]
	var fam := Agents.family(u, m) or (u.home != null and u.home == m.home)
	if u.age == 0:
		if m.age == 0:
			return ["kid_to_kid"]
		if m.age == 2:
			return ["kid_to_grandma" if m.fem else "kid_to_grandpa", "kid_to_elder"] if fam else ["kid_to_elder"]
		if u.kid > 0 and (u.kid == m.pid or u.kid == m.wed):
			return ["kid_to_mother" if m.fem else "kid_to_father", "kid_to_parent"]
		return ["kid_to_parent"] if fam else []
	if m.age == 0:
		return ["parent_to_kid"] if m.kid > 0 and (m.kid == u.pid or m.kid == u.wed) else ["elder_to_kid"]
	if u.age < m.age:
		return ["young_to_elder"]
	if u.age > m.age:
		return ["elder_to_young"]
	if u.age == 2:
		return ["elder_to_elder"]
	if u.comm != m.comm:
		return ["cross"]
	if u.home != null and m.home != null and u.home != m.home and g.door(u.home).distance_to(g.door(m.home)) < 7.0:
		return ["neighbour"]
	return ["friend"]

## What somebody is doing, as the sets they would speak from about it. `spot`: the kind of place taken for the
## evening; `arg` is given the name of the good a line is about.
static func doing(g: Game, u: Agents.Unit, spot := "", arg: Array = []) -> Array:
	match u.role:
		"hero":
			return ["hero_" + u.hero, "hero"]
		"pendekar":
			return ["guard"]
		"visitor":
			if g.tours != null:
				for p: Tours.Party in g.tours.parties:
					for q: Tours.Guest in p.guests:
						if q.u == u:
							return ["guide"] if p.guide == q else (["outing"] if p.local else ["visitor"])
			return ["visitor"]
	var fetching := g.homewater.saying(u)   # (for the jar at home: HomeWater)
	if fetching != "":
		return [fetching]
	if u.cargo != "" or u.pack != "":
		return ["carry_" + u.cargo, "carry"]
	var b := u.work
	if u.state == "work" and b != null and g.blds.has(b):
		if b.woe == "flood":
			return ["woe_flood"]
		if b.woe != "":
			return ["woe_fire"]
		match b.idle_reason:
			"no_input":
				var miss := g.missing(b)
				if not miss.is_empty():
					arg.append(miss[0])
					return ["lack"]
			"stock_full", "store_full":
				var outs: Dictionary = D.B[b.id].get("out", {})
				if not outs.is_empty():
					arg.append(str(outs.keys()[0]))
					return ["plenty"]
			"no_tree":
				return ["no_tree"]
		var l: Array = [_first(["job_" + b.id, "work"])]
		if b.id == "sawah" and Life.season(b.prog) == "ripe":
			l.append("harvest" if u.anim != "reap_ears" else "ears")
		return l
	if g.agents.kith != null and g.agents.kith._of.has(u):
		var what: String = (g.agents.kith._of[u] as Kin.Scene).what
		if what == "school":
			return ["school"]
		if what == "talk":
			return ["kid_to_kid"]
		return [_first(["play_" + what, "play"])] if what != "watch" else []
	match u.state:
		"to_work", "work_walk", "to_tree":
			return ["to_work"]
		"home", "dusk":
			return ["go_home"]
		"shelter":
			return ["shelter"]
		"gaze":
			return ["gaze"]
		"school":
			return ["school"]
	match spot:
		"show":
			return ["at_show"]
		"shore":
			return ["at_shore"]
		"sport", "cheer":
			return ["at_sport"]
		"square":
			return ["at_square"]
		"angle":
			return ["at_angle"]
		"gasing":
			return ["at_gasing"]
		"rest":
			return ["at_rest"]
	if u.role == "villager" and b == null:
		return ["idle"]
	return []

# ---------- choosing ----------

static func _hash(u: Agents.Unit, salt: int) -> int:
	return absi((u.pid * 7919 + u.serial * 613 + salt * 104729 + u.nm * 31) % 100003)

static func _fill(s: String, arg: Array) -> String:
	if not s.contains("%s"):
		return s
	var word := L.t(str(arg[0])) if not arg.is_empty() else ""
	if L.lang != 0 and not s.begins_with("%s"):   # (a good is named with a capital only at the head of a line)
		word = word.to_lower()
	return s % word

## What this person says just now. `salt` changes with the time slot; `avoid` holds words not to be said (their own
## last line, and what is over other heads at this moment); `m` whom they speak to; `hint` see tiers().
static func choose(g: Game, u: Agents.Unit, salt: int, avoid: Array = [], m: Agents.Unit = null, hint := {}) -> Said:
	var out := Said.new()
	var arg: Array = []
	var ts := tiers(g, u, m, hint, arg)
	if ts.is_empty():
		return out
	var pool: Array = []      # [set, which line, tier] once for every point of weight
	var rank := 0
	for t: Array in ts:
		if str(t[0]) == "general" and rank > 0:   # (only where nothing nearer is to be said)
			break
		if rank >= WEIGHT.size():
			break
		for k: String in t[1]:
			var n := lines(k).size()
			for i in n:
				for w in WEIGHT[rank]:
					pool.append([k, i, t[0]])
		rank += 1
		if str(t[0]) in ["hush", "ill", "scene"]:   # these moments are spoken of alone
			break
	if pool.is_empty():
		return out
	var h := _hash(u, salt)
	for step in pool.size():   # (the first that is not to be avoided; if all are, the first)
		var e: Array = pool[(h + step) % pool.size()]
		var s := _fill(str(((lines(e[0]) as Array)[e[1]] as Array)[L.lang]), arg)
		var fresh := not avoid.has(s)
		if step == 0 or fresh:
			out.text = s
			out.key = e[0]
			out.tier = e[2]
		if fresh:
			break
	return out

## The same as plain words, for the card of whoever is being watched: asked every frame, so kept for the time slot.
## Never the same line twice running.
static func line(g: Game, u: Agents.Unit, salt: int) -> String:
	var was: Array = _memo.get(u.serial, [])
	if was.size() == 3 and int(was[0]) == salt and int(was[1]) == L.lang:
		return was[2]
	var s := choose(g, u, salt, [was[2]] if was.size() == 3 else []).text
	if s == "":
		s = "…"
	if _memo.size() > 600:
		_memo.clear()
	_memo[u.serial] = [salt, L.lang, s]
	return s

# ---------- greetings ----------

## Of two who greet one another, the one who speaks first: who begins the custom between them, else the younger.
static func begins(g: Game, u: Agents.Unit, m: Agents.Unit) -> bool:
	var r: Customs.Rite = g.customs.in_rite(u) if g.customs != null and u.rite != "" else null
	if r != null and r.b != null:
		return r.a == u
	if u.age != m.age:
		return u.age < m.age
	return u.serial < m.serial

static func _greeting(g: Game, u: Agents.Unit, m: Agents.Unit) -> String:   # the greeting of today's feast, if these two would use it
	var f: Festival = g.fest
	if f == null or f.today.is_empty() or not SaysFest.GREET.has(str(f.today["id"])):
		return ""
	if not (host(f.today, u) or host(f.today, m)) or not (u.role in ["villager", "kin"]):
		return ""
	return str((SaysFest.GREET[str(f.today["id"])] as Array)[L.lang])

## What `u` calls out on meeting `m`: the greeting of the day's feast (a neighbour of another community uses the
## hosts' own), the words of the custom the two are keeping, a word of respect to an elder, else the greeting of
## their community.
static func hail(g: Game, u: Agents.Unit, m: Agents.Unit) -> String:
	var act := act_of(g, u)
	if hush(g, u, act) != "" or silent(g, u, act):
		return ""
	var s := _greeting(g, u, m)
	if s != "" and _hash(u, m.serial) % 4 != 0:
		return s
	if u.rite != "" and g.customs != null:
		var r: Customs.Rite = g.customs.in_rite(u)
		if r != null:
			var k := _first(["rite_%s_a" % r.why, "rite_%s_a" % r.id]) if r.why in ["pagi", "pulang", "belayar"] else _first(["rite_%s_a" % r.id])
			if k != "":
				var l := lines(k)
				return str((l[_hash(u, m.serial) % l.size()] as Array)[L.lang])
	if m.role == "hero" or m.role == "visitor":
		var l2 := lines("to_hero" if m.role == "hero" else "to_visitor")
		return str((l2[_hash(u, m.serial) % l2.size()] as Array)[L.lang])
	if m.age == 2 and u.age < 2 and u.comm == m.comm and SaysLife.HAIL_ELDER.has(u.comm):
		return str(((SaysLife.HAIL_ELDER[u.comm] as Array)[1 if m.fem else 0] as Array)[L.lang])
	return Talk.hail(u)

## What `u` answers to `m`, who has just greeted them.
static func reply(g: Game, u: Agents.Unit, m: Agents.Unit) -> String:
	var act := act_of(g, u)
	if hush(g, u, act) != "" or silent(g, u, act):
		return ""
	var s := _greeting(g, u, m)
	if s != "" and _hash(m, u.serial) % 4 != 0:   # (the same throw as the one who greeted)
		return s
	if u.rite != "" and g.customs != null:
		var r: Customs.Rite = g.customs.in_rite(u)
		if r != null:
			var k := _first(["rite_%s_b" % r.why, "rite_%s_b" % r.id]) if r.why in ["pagi", "pulang", "belayar"] else _first(["rite_%s_b" % r.id])
			if k != "":
				var l := lines(k)
				return str((l[_hash(u, m.serial) % l.size()] as Array)[L.lang])
	if u.role != "villager" and u.role != "kin":
		return ""
	return str((SaysLife.REPLY.get(u.comm, SaysLife.REPLY["melayu"]) as Array)[L.lang])

# ---------- who gets a bubble ----------

## Somebody who is not chatting but may think aloud for a moment: at their work, under a load, on the way, at
## play, in a scene. One in `one_in` of them in any time slot, by a hash, so that it is never a chorus.
static func muses(g: Game, u: Agents.Unit, slot: int, one_in := 8) -> bool:
	if absi((u.serial * 7919 + slot * 104729) % 100003) % one_in != 0:
		return false
	if u.director != null or u.state in ["work", "look", "ev_at", "shelter", "gaze", "to_work", "home", "school", "mk_at", "mk_home"] or u.cargo != "" or u.pack != "":
		return true
	if u.role in ["hero", "pendekar", "visitor"]:
		return true
	return u.role == "kin" and g.agents.kith != null and g.agents.kith._of.has(u)

## A building has just been finished: people near it speak of it for the rest of the day (Walk tells).
static func built(g: Game, b: Game.Bld) -> void:
	if b != null and D.B.has(b.id):
		_built = {"day": g.day, "home": D.B[b.id].has("pop"), "at": Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)}
