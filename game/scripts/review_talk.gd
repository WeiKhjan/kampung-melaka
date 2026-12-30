class_name ReviewTalk
extends RefCounted
## --check=talk (on --demo=city): the words over people's heads fit the moment (Says, Bubbles).
##   the words   every set of lines is in three languages, fits the bubble of a 390 px screen in two lines, and has
##               nothing of a later age in it
##   the moments every situation the game knows is staged on real people of the town and yields lines of its own;
##               the general set is spoken only where nothing nearer exists; a feast day changes what people say,
##               differently for hosts and for guests, and each feast differently; at a funeral and among the graves
##               nothing but the respectful sets; nobody says the same thing twice running, nor two people the same
##               at once; no random number is drawn
##   the town    played for a while with the view close: bubbles come up, of the right kind, on an ordinary day, at a
##               feast and at a funeral
##   the why     the small conversations that explain a feast (ReviewWhy)
## Ends with "TALK all well". With a window, --talk=<n> holds the words of the n people nearest the middle of the
## picture over their heads, as the chooser gives them, for a picture (pose()).

static var _bad := 0
static var _notes := 0

static func _ok(yes: bool, what: String) -> void:
	if yes:
		print("TALK ok   " + what)
	else:
		print("bad: " + what)
		_bad += 1

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

const FIELDS: Array[String] = ["pos", "state", "anim", "cargo", "pack", "work", "home", "age", "kid", "wed", "role", "hero", "comm", "fem", "director", "look", "visit", "place", "tipsy", "ill", "since", "rite", "mate"]

static func _keep(u: Agents.Unit) -> Dictionary:
	var d := {}
	for k in FIELDS:
		d[k] = u.get(k)
	return d

static func _put(u: Agents.Unit, d: Dictionary) -> void:
	for k: String in d:
		u.set(k, d[k])

## What somebody says over many time slots, in every language: which sets, which tiers, how many different lines.
static func _hear(g: Game, u: Agents.Unit, m2: Agents.Unit = null, hint := {}, n := 60) -> Dictionary:
	var out := {"keys": {}, "tiers": {}, "texts": [{}, {}, {}], "blank": 0}
	var was := L.lang
	for lang in 3:
		L.lang = lang
		for salt in n:
			var s := Says.choose(g, u, salt * 13 + 5, [], m2, hint)
			if s.text == "" or s.text.contains("%"):
				out["blank"] = int(out["blank"]) + 1
				continue
			out["keys"][s.key] = true
			out["tiers"][s.tier] = true
			out["texts"][lang][s.text] = true
	L.lang = was
	return out

## A staged moment: the nearest tier is `tier`, the sets in `keys` are all heard, nothing from the general set is
## unless that is what is asked for, and there is more than one thing to say in each language.
static func _moment(g: Game, what: String, u: Agents.Unit, tier: String, keys: Array, m2: Agents.Unit = null, hint := {}, one := false) -> Dictionary:
	var h := _hear(g, u, m2, hint)
	var ts := Says.tiers(g, u, m2, hint)
	var top := str((ts[0] as Array)[0]) if not ts.is_empty() else "-"
	var good := top == tier and int(h["blank"]) == 0
	for k: String in keys:
		good = good and (h["keys"] as Dictionary).has(k)
	if tier != "general":
		good = good and not (h["tiers"] as Dictionary).has("general")
	var least := 99
	for lang in 3:
		least = mini(least, (h["texts"][lang] as Dictionary).size())
	good = good and least >= (1 if one else 2)
	_ok(good, "%s: %s, %d lines (%s)" % [what, top, least, " ".join((h["keys"] as Dictionary).keys())])
	return h

static func _texts(h: Dictionary, lang := 1) -> Dictionary:
	return h["texts"][lang]

static func _apart(a: Dictionary, b: Dictionary) -> bool:
	for k: String in a:
		if b.has(k):
			return false
	return not a.is_empty() and not b.is_empty()

# ---------- the words ----------

const LATER_EN: Array[String] = ["ok", "okay", "phone", "coffee", "tomato", "tomatoes", "plank", "planks", "cart", "carts", "carriage", "saw", "sawn", "school", "clock", "minute", "minutes", "tapioca", "bucket"]
const LATER_MS: Array[String] = ["ok", "okey", "telefon", "kopi", "tomato", "papan", "kereta", "pedati", "gergaji", "sekolah", "jam", "minit", "baldi", "cikgu"]
const LATER_ZH: Array[String] = ["咖啡", "番茄", "电话", "锯", "马车", "学校", "分钟", "木板"]

static func _rows(font: Font, s: String, wide := Bubbles.WIDE) -> int:
	var h := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, wide, 15).y
	return roundi(h / font.get_height(15))

static func _later(s: String, lang: int) -> String:
	if lang == 0:
		for wd in LATER_ZH:
			if s.contains(wd):
				return wd
		return ""
	var low := " " + s.to_lower() + " "
	for ch in [",", ".", "!", "?", "…", "'", ":", ";", "-"]:
		low = low.replace(ch, " ")
	for wd in (LATER_EN if lang == 1 else LATER_MS):
		if low.contains(" " + wd + " "):
			return wd
	return ""

static func _words(m: Node) -> void:
	var font: Font = m.ui.font if m.ui.font != null else ThemeDB.fallback_font
	var sets := Says.sets()
	var by := {}
	var total := 0
	var long: PackedStringArray = []
	var holes: PackedStringArray = []
	var late: PackedStringArray = []
	var twice: PackedStringArray = []
	var goods: Array = D.RES + D.WORKSHOP_GOODS
	var was := L.lang
	for k: String in sets:
		var l := Says.lines(k)
		by[sets[k]] = int(by.get(sets[k], 0)) + 1
		total += l.size()
		var seen := {}
		for e: Array in l:
			if e.size() != 3:
				holes.append(k)
				continue
			if seen.has(e[1]):
				twice.append(k)
			seen[e[1]] = true
			for lang in 3:
				L.lang = lang
				var s: String = e[lang]
				if s.strip_edges() == "" or (lang > 0 and s.unicode_at(0) > 0x2E80):
					holes.append("%s (%s)" % [k, L.NAMES[lang]])
				var fills: Array = [s]
				if s.contains("%s"):
					fills = []
					for r: String in goods:
						fills.append(Says._fill(s, [r]))
				for t: String in fills:
					if _rows(font, t) > 2 or t.contains("%"):
						long.append("%s: %s" % [k, t])
				var w := _later(s, lang)
				if w != "":
					late.append("%s: '%s' in %s" % [k, w, s])
	for l: Array in [SaysLife.REPLY.values(), SaysFest.GREET.values(), SaysLife.HAIL_ELDER["melayu"], SaysLife.HAIL_ELDER["cina"], SaysLife.HAIL_ELDER["india"], SaysLife.HAIL_ELDER["kadazan"], SaysLife.HAIL_ELDER["iban"], Talk.HAIL.values()]:
		for e: Array in l:
			for lang in 3:
				if e.size() != 3 or str(e[lang]) == "" or _rows(font, str(e[lang])) > 2:
					long.append("greeting: " + str(e))
	L.lang = was
	var tiers: PackedStringArray = []
	for t in Says.TIERS:
		tiers.append("%s %d" % [t, int(by.get(t, 0))])
	print("TALK sets: %d sets, %d lines; by tier: %s" % [sets.size(), total, ", ".join(tiers)])
	_ok(sets.size() >= 250 and total >= 700, "words of their own for the moments: %d sets, %d lines" % [sets.size(), total])
	_ok(holes.is_empty(), "every line in three languages" + ("" if holes.is_empty() else ": " + ", ".join(holes.slice(0, 6))))
	_ok(long.is_empty(), "every line and every greeting fits the bubble in two lines" + ("" if long.is_empty() else ": %d too long: %s" % [long.size(), " | ".join(long.slice(0, 8))]))
	_ok(late.is_empty(), "nothing of a later age in the words" + ("" if late.is_empty() else ": " + " | ".join(late.slice(0, 6))))
	_ok(twice.is_empty(), "no line twice in one set" + ("" if twice.is_empty() else ": " + ", ".join(twice.slice(0, 6))))
	var none: PackedStringArray = []
	for e: Dictionary in Festival.CAL:   # every feast: the day before, the day, the day after; and its neighbours
		var id := str(e["id"])
		for part: String in ["eve", "day", "after"] + (["guest"] if (e["comm"] as Array).size() == 1 else []):
			if Says.lines("f_%s_%s" % [id, part]).size() < 2:
				none.append("f_%s_%s" % [id, part])
	for id: String in D.B:   # every trade
		if int(D.B[id].get("workers", 0)) > 0 and not D.B[id].has("pop") and Says.lines("job_" + id).size() < 2:
			none.append("job_" + id)
	for k: String in ["job_bangsal", "job_busut", "job_pondok_serat", "job_tenun", "job_celup"]:   # (the workshops of the wood and the cloth chain)
		if Says.lines(k).size() < 2:
			none.append(k)
	for id: String in Threads.STORIES + Threads.SHOWS:
		if not Says.has("th_" + id):
			none.append("th_" + id)
	for kind: String in Nights.KINDS:
		if kind != "mengaji" and not Says.has("night_" + kind):
			none.append("night_" + kind)
	for id: String in D.HEROES:
		if not Says.has("hero_" + id):
			none.append("hero_" + id)
	_ok(none.is_empty(), "every feast (before, on the day, after, as a guest), every trade, story, night and hero has lines" + ("" if none.is_empty() else "; none for: " + ", ".join(none)))

# ---------- the moments ----------

## A day with no feast on it, before it or after it, and no fruit falling.
static func _plain(g: Game) -> bool:
	return g.fest.on_day(g.day).is_empty() and g.fest.on_day(g.day - 1).is_empty() and g.fest.on_day(g.day + 1).is_empty() and not g.story.fruit()

static func _quiet(g: Game) -> void:
	var f: Festival = g.fest
	f.today = {}
	f.tomorrow = {}
	f.events.now = {}
	f.threads.now = ""
	f.threads.show = ""
	g.ship = {}
	g.hungry = false
	g.happy = 60.0
	g.haz.storm = 0.0
	g.sky.t = 0.3
	g.sky.raining = false
	Says._built = {}

## A point with nothing about it that people would speak of: no well, jetty, field, market or grave, no hero, no visitor.
static func _nowhere(g: Game) -> Vector2:
	for j in range(6, Terrain.N - 6, 2):
		for i in range(6, Terrain.N - 6, 2):
			var p := Vector2(i + 0.5, j + 0.5)
			var free := true
			for b: Game.Bld in g.blds:
				if (Says.PLACES.has(b.id) or D.B[b.id].get("rest", false)) and Says._at(b, p, 4.0):
					free = false
			for h: Agents.Unit in g.agents.heroes:
				free = free and h.pos.distance_to(p) > 6.0
			if g.tours != null:
				for t: Tours.Party in g.tours.parties:
					for q: Tours.Guest in t.guests:
						free = free and (q.u == null or q.u.pos.distance_to(p) > 6.0)
			if free:
				return p
	return Vector2(3.5, 3.5)

static func _act(f: Festival, key: String, topic: String, who: Array) -> Festival.Act:
	var a := Festival.Act.new()
	a.f = f
	a.key = key
	a.topic = topic
	a.mid = Vector3((who[0] as Agents.Unit).pos.x, 0, (who[0] as Agents.Unit).pos.y) if not who.is_empty() else Vector3.ZERO
	for u: Agents.Unit in who:
		var p := Festival.Part.new()
		p.u = u
		p.act = a
		a.parts.append(p)
		u.director = f
	f.acts.append(a)
	return a

static func _unact(f: Festival, a: Festival.Act) -> void:
	for p: Festival.Part in a.parts:
		p.u.director = null
	f.acts.erase(a)

static func _all_from(texts: Dictionary, keys: Array, lang: int) -> bool:
	var may := {}
	for k: String in keys:
		for e: Array in Says.lines(k):
			may[e[lang]] = true
	for t: String in texts:
		if not may.has(t):
			return false
	return true

static func _moments(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var a: Agents = g.agents
	f.forced = ""
	f.events.forced = ""
	f.stop_all(true)
	for k in 200:
		if _plain(g):
			break
		g.day += 1
	f._day = g.day
	var was_ship := g.ship
	var was_hungry := g.hungry
	var was_happy := g.happy
	_quiet(g)
	var at := _nowhere(g)
	# the people: two grown villagers of one community and one of another, all with work, a house and a face to be seen
	var one: Agents.Unit = null
	var two: Agents.Unit = null
	var other: Agents.Unit = null
	var woman: Agents.Unit = null
	for u in a.folk:
		if u.gone or u.work == null or u.home == null or not u.node.visible or u.ill > 0.0 or u.director != null or u.age != 1 or not g.blds.has(u.work):
			continue
		if one == null:
			one = u
		elif u.comm == one.comm and u.home != one.home and two == null:
			two = u
		elif u.comm != one.comm and other == null:
			other = u
		elif u.fem and u.comm == one.comm and u.home != one.home and woman == null:
			woman = u
	_ok(one != null and two != null and other != null and woman != null, "people to stage the moments on")
	if one == null or two == null or other == null or woman == null:
		return
	var people: Array = [one, two, other, woman]
	var kept: Array = []
	for u: Agents.Unit in people:
		kept.append(_keep(u))
		u.pos = at
		u.state = "idle"
		u.anim = "idle"
		u.cargo = ""
		u.pack = ""
		u.wed = 0
		u.kid = 0
		u.since = 0
		u.tipsy = 0
		u.rite = ""
		u.mate = null
		u.look = 0
		u.visit = null
		u.place = -1
	var heroes: Array = []   # (the heroes of the town stand aside meanwhile: people near one speak of little else)
	for h: Agents.Unit in a.heroes:
		heroes.append(h.pos)
		h.pos = Vector2(-99, -99)
	var lang_was := L.lang
	L.lang = 1
	seed(4242)
	var dice := [randi(), randf()]
	seed(4242)

	# ---- small talk for no moment in particular: only when there is nothing else
	var plain := _moment(g, "nothing in particular", one, "general", ["gen", "tr_" + Talk.trait_of(one)])
	_ok(_all_from(_texts(plain), ["gen", "tr_" + Talk.trait_of(one), "sea_" + g.story.season()], 1), "...and then only the general set")

	# ---- at work: each trade its own
	var trades := {}
	for u in a.folk:
		if u.work != null and g.blds.has(u.work) and not u.gone and u.node.visible and u.director == null and u.ill <= 0.0 and not trades.has(u.work.id) and not people.has(u):
			trades[u.work.id] = u
	var own := 0
	var said: PackedStringArray = []
	for id: String in trades:
		var u: Agents.Unit = trades[id]
		var d := _keep(u)
		var b := u.work
		var why := b.idle_reason
		var woe := b.woe
		b.idle_reason = ""
		b.woe = ""
		_put(u, {"pos": at, "state": "work", "anim": "work", "cargo": "", "pack": ""})
		var h := _hear(g, u)
		if (h["keys"] as Dictionary).has("job_" + id) and not (h["tiers"] as Dictionary).has("general") and _texts(h).size() >= 2:
			own += 1
			said.append(id)
		else:
			print("bad: at work at %s people say %s" % [id, " ".join((h["keys"] as Dictionary).keys())])
			_bad += 1
		b.idle_reason = why
		b.woe = woe
		_put(u, d)
	_ok(own >= 3 and own == trades.size(), "at work, each trade speaks of its own work: %d trades (%s)" % [own, " ".join(said)])
	# what the workshop lacks, or is full of
	var shop: Game.Bld = null
	for b in g.blds:
		if D.B[b.id].has("in") and D.B[b.id].has("out") and int(D.B[b.id].get("workers", 0)) > 0 and shop == null:
			shop = b
	if shop != null:
		var stock := shop.stock
		var why := shop.idle_reason
		var from := shop.from
		shop.stock = {}
		shop.from = null
		shop.idle_reason = "no_input"
		_put(one, {"work": shop, "state": "work"})
		var miss := g.missing(shop)
		var lack := _moment(g, "the workshop is out of something (%s)" % shop.id, one, "doing", ["lack"])
		var named := not miss.is_empty()
		for t: String in _texts(lack):
			named = named and t.to_lower().contains(L.t(miss[0]).to_lower())
		_ok(named, "...and they name what is missing: %s" % ("" if miss.is_empty() else L.t(miss[0])))
		shop.idle_reason = "stock_full"
		_moment(g, "the workshop is full", one, "doing", ["plenty"])
		shop.idle_reason = ""
		shop.woe = "flood"
		_moment(g, "the water is in the workshop", one, "doing", ["woe_flood"])
		shop.woe = "scorch"
		_moment(g, "the workshop has burnt", one, "doing", ["woe_fire"])
		shop.woe = ""
		shop.stock = stock
		shop.from = from
		shop.idle_reason = why
		_put(one, {"work": kept[0]["work"], "state": "idle"})
	var camp := g.find("balak")
	if camp != null:
		var why := camp.idle_reason
		camp.idle_reason = "no_tree"
		_put(one, {"work": camp, "state": "work"})
		_moment(g, "no tree left to fell", one, "doing", ["no_tree"])
		camp.idle_reason = why
		_put(one, {"work": kept[0]["work"], "state": "idle"})
	# what they carry, where they are going
	_put(one, {"cargo": "padi"})
	_moment(g, "carrying rice", one, "doing", ["carry_padi", "carry"])
	_put(one, {"cargo": "emas"})
	_moment(g, "carrying something with no words of its own", one, "doing", ["carry"])
	_put(one, {"cargo": "", "state": "to_work"})
	_moment(g, "on the way to work", one, "doing", ["to_work"])
	_put(one, {"state": "home"})
	_moment(g, "going home", one, "doing", ["go_home"])
	_put(one, {"state": "shelter"})
	_moment(g, "sheltering", one, "doing", ["shelter"])
	_put(one, {"state": "gaze"})
	_moment(g, "looking at the lights on the water", one, "doing", ["gaze"])
	_put(one, {"state": "idle", "work": null})
	_moment(g, "a villager without work", one, "doing", ["idle"])
	_put(one, {"work": kept[0]["work"]})
	_put(one, {"role": "hero", "hero": "awang"})
	_moment(g, "a hero", one, "doing", ["hero_awang", "hero"])
	_put(one, {"role": "pendekar", "hero": ""})
	_moment(g, "a warrior", one, "doing", ["guard"])
	_put(one, {"role": "visitor"})
	_moment(g, "a visitor", one, "doing", ["visitor"])
	_put(one, {"role": "villager"})

	# ---- the two of them
	_moment(g, "friends", one, "pair", ["friend"], two)
	_moment(g, "people of two communities", one, "pair", ["cross"], other)
	_put(one, {"wed": two.pid})
	_moment(g, "husband and wife", one, "pair", ["spouse"], two)
	_put(one, {"wed": 0})
	var near: Array = []      # two houses close by
	for b in g.blds:
		for c in g.blds:
			if near.is_empty() and b != c and D.B[b.id].has("pop") and D.B[c.id].has("pop") and g.door(b).distance_to(g.door(c)) < 7.0:
				near = [b, c]
	if not near.is_empty():
		_put(one, {"home": near[0]})
		_put(two, {"home": near[1]})
		_moment(g, "neighbours", one, "pair", ["neighbour"], two)
		_put(one, {"home": kept[0]["home"]})
		_put(two, {"home": kept[1]["home"]})
	_put(two, {"age": 0, "role": "kin", "kid": woman.pid})
	_moment(g, "a child to its mother", two, "pair", ["kid_to_mother", "kid_to_parent"], woman)
	_moment(g, "a mother to her child", woman, "pair", ["parent_to_kid"], two)
	_put(two, {"kid": one.pid})
	_put(one, {"fem": false})
	_moment(g, "a child to its father", two, "pair", ["kid_to_father", "kid_to_parent"], one)
	_put(one, {"age": 2, "role": "kin", "home": two.home})
	_moment(g, "a child to its grandfather", two, "pair", ["kid_to_grandpa", "kid_to_elder"], one)
	_put(one, {"home": kept[0]["home"]})
	_put(two, {"kid": 0})
	_moment(g, "a child to an elder", two, "pair", ["kid_to_elder"], one)
	_moment(g, "an elder to a child", one, "pair", ["elder_to_kid"], two)
	_moment(g, "the young to an elder", woman, "pair", ["young_to_elder"], one)
	_moment(g, "an elder to the young", one, "pair", ["elder_to_young"], woman)
	_put(woman, {"age": 2})
	_moment(g, "two elders", one, "pair", ["elder_to_elder"], woman)
	_put(woman, {"age": 0})
	_moment(g, "two children", two, "pair", ["kid_to_kid"], woman)
	_put(woman, {"age": 1})
	_put(one, {"age": 1, "role": "villager", "fem": kept[0]["fem"]})
	_put(two, {"age": 1, "role": "villager"})
	_put(two, {"role": "hero"})
	_moment(g, "a villager to a hero", one, "pair", ["to_hero"], two)
	_put(two, {"role": "pendekar"})
	_moment(g, "a villager to a warrior", one, "pair", ["to_guard"], two)
	_put(two, {"role": "visitor"})
	_moment(g, "a villager to a visitor", one, "pair", ["to_visitor"], two)
	_put(two, {"role": "villager"})
	var stall: Game.Bld = null
	var seat := -1
	for b in g.blds:
		var sp: Array = a._spots(b)
		for k in sp.size():
			if stall == null and (sp[k] as Array).size() > 5 and str((sp[k] as Array)[5]) in ["eat", "shop"] and Says.has("buy_" + b.id):
				stall = b
				seat = k
	if stall != null:
		_put(one, {"work": stall, "state": "work", "anim": "sell"})
		_moment(g, "a seller (%s)" % stall.id, one, "pair", ["sell_" + stall.id])
		_put(one, {"work": kept[0]["work"], "state": "ev_at", "anim": "idle", "visit": stall, "place": seat})
		_moment(g, "a buyer (%s)" % stall.id, one, "pair", ["buy_" + stall.id])
		_put(one, {"state": "idle", "visit": null, "place": -1})
	else:
		_ok(false, "a stall to stage seller and buyer at")
	_put(one, {"state": "work"})
	_moment(g, "a worker to whoever lends a hand", one, "pair", ["help_thanks"], null, {"help": one.work})
	_put(one, {"state": "idle"})

	# ---- how things stand with them
	g.hungry = true
	_moment(g, "hungry", one, "self", ["hungry"])
	g.hungry = false
	_put(one, {"home": null})
	_moment(g, "without a house", one, "self", ["homeless"])
	g.day += Festival.YEAR * 2   # (the same day of the year, two years on: there is a past to have come from)
	_put(one, {"home": kept[0]["home"], "since": g.day - 1})
	_moment(g, "new in the kampung", one, "self", ["new"])
	_put(one, {"kid": -1, "since": g.day - Events.GROWN - 1})
	_moment(g, "just grown up", one, "self", ["grown"])
	g.day -= Festival.YEAR * 2
	_put(one, {"kid": 0, "since": 0, "age": 0, "role": "kin"})
	_moment(g, "a child", one, "self", ["child"])
	_put(one, {"age": 2})
	_moment(g, "an elder", one, "self", ["elder"])
	_put(one, {"age": 1, "role": "villager"})

	# ---- where they are, and when
	for id: String in ["perigi", "jeti", "sawah", "pasar"]:
		var b := g.find(id)
		if b == null:
			print("TALK note: the town has no %s to stand by" % id)
			_notes += 1
			continue
		_put(one, {"pos": Vector2(b.i + b.w() + 0.8, b.j + b.d() * 0.5)})
		var want := "harvest" if id == "sawah" and Life.season(b.prog) == "ripe" else str(Says.PLACES[id])
		_moment(g, "by the %s" % id, one, "place", [want])
	_put(one, {"pos": at})
	g.sky.raining = true
	_moment(g, "rain", one, "place", ["rain"])
	g.haz.storm = 20.0
	_moment(g, "the long rain", one, "place", ["storm"])
	g.haz.storm = 0.0
	g.sky.raining = false
	g.sky.t = 0.03
	_moment(g, "morning", one, "place", ["morning"])
	g.sky.t = 0.55
	_moment(g, "evening", one, "place", ["evening"])
	g.sky.t = 0.7
	var night := _moment(g, "night", one, "place", ["night"])
	g.sky.t = 0.3
	_ok(_apart(_texts(night), _texts(plain)), "night is not spoken of as the day is")

	# ---- what has happened today
	f.events.now = {"kind": "wedding", "comm": two.comm, "home": Events.key(two.home), "day": g.day}
	_moment(g, "a wedding in the kampung today", one, "news", ["wed_news"])
	_moment(g, "...in one's own house", two, "news", ["wed_family"])
	f.events.now = {"kind": "birth", "comm": two.comm, "home": Events.key(two.home), "day": g.day}
	_moment(g, "a baby born today", one, "news", ["birth_news"])
	_moment(g, "...in one's own house", two, "news", ["birth_family"])
	f.events.now = {}
	g.ship = {"docked": true}
	_moment(g, "a ship in harbour", one, "news", ["ship"])
	g.ship = {}
	Says.built(g, one.work)
	_put(one, {"pos": Vector2(one.work.i + one.work.w() * 0.5, one.work.j - 1.0), "state": "home"})
	_moment(g, "a building just finished", one, "news", ["built"])
	Says.built(g, one.home)
	_put(one, {"pos": Vector2(one.home.i + one.home.w() * 0.5, one.home.j - 1.0)})
	_moment(g, "a house just finished", one, "news", ["built_home"])
	Says._built = {}
	_put(one, {"pos": at, "state": "idle"})
	if not a.heroes.is_empty():
		a.heroes[0].pos = at + Vector2(1.5, 0)
		_moment(g, "a hero close by", one, "pair", ["to_hero"])
		a.heroes[0].pos = Vector2(-99, -99)
	for id: String in Threads.STORIES + Threads.SHOWS:
		f.threads.now = id
		f.threads.last[id] = g.day
		var h := _hear(g, one)
		if not (h["keys"] as Dictionary).has("th_" + id):
			_ok(false, "the day's story %s is spoken of" % id)
		f.threads.last.erase(id)
	f.threads.now = ""
	_ok(true, "the day's stories and shows are spoken of: %d" % (Threads.STORIES + Threads.SHOWS).size())

	# ---- the feasts: the day before, the day, the morning after; hosts and guests
	var feasts := 0
	var day_was := g.day
	for e: Dictionary in Festival.CAL:
		var id := str(e["id"])
		var comms: Array = e["comm"]
		var c_was := one.comm
		var o_was := other.comm
		one.comm = comms[0]
		var alone := comms.size() == 1
		if alone:
			other.comm = "cina" if comms[0] != "cina" else "melayu"
		var good := true
		f.today = e
		var hd := _hear(g, one)
		good = good and (hd["keys"] as Dictionary).keys() == ["f_%s_day" % id]
		if alone:
			var gd := _hear(g, other)
			good = good and (gd["keys"] as Dictionary).keys() == ["f_%s_guest" % id] and _apart(_texts(hd), _texts(gd))
			_put(other, {"state": "work"})   # (a neighbour at their own work speaks of that)
			good = good and not (_hear(g, other)["tiers"] as Dictionary).has("feast")
			_put(other, {"state": "idle"})
		f.today = {}
		f.tomorrow = e
		g.sky.t = 0.4
		var he := _hear(g, one)
		good = good and (he["keys"] as Dictionary).keys() == ["f_%s_eve" % id] and _apart(_texts(he), _texts(hd))
		if alone:
			good = good and (_hear(g, other)["keys"] as Dictionary).keys() == ["f_eve_guest"]
		f.tomorrow = {}
		g.sky.t = 0.03
		var found := false
		for k in Festival.YEAR + 1:
			g.day += 1
			if str(f.on_day(g.day - 1).get("id", "")) == id:
				found = true
				break
		if found:
			var ha := _hear(g, one)
			good = good and (ha["keys"] as Dictionary).has("f_%s_after" % id) and _apart(_texts(ha), _texts(hd))
			if alone:
				good = good and (_hear(g, other)["keys"] as Dictionary).has("f_after_guest")
		else:
			print("TALK note: nobody in this town keeps %s, so the morning after it was not staged" % id)
			_notes += 1
		g.day = day_was
		g.sky.t = 0.3
		good = good and _apart(_texts(hd), _texts(plain))
		one.comm = c_was
		other.comm = o_was
		if good:
			feasts += 1
		else:
			print("bad: the feast %s does not change what people say as it should (%s | %s)" % [id, " ".join((hd["keys"] as Dictionary).keys()), " ".join((he["keys"] as Dictionary).keys())])
			_bad += 1
	_ok(feasts == Festival.CAL.size(), "every feast changes what is said: before, on the day and after, by its own people and, differently, by their neighbours: %d of %d" % [feasts, Festival.CAL.size()])
	var raya := f.entry("raya")
	var cny := f.entry("cny")
	_put(one, {"comm": "melayu"})
	_put(two, {"comm": "melayu"})
	_put(other, {"comm": "cina"})
	f.today = raya
	var r1 := _hear(g, one)
	var greet := 0
	var guest := 0
	for k in 12:
		two.serial += 1
		greet += int(Says.hail(g, one, two) == "Selamat Hari Raya!")
		guest += int(Says.hail(g, other, two) == "Selamat Hari Raya!")
	two.serial -= 12
	_ok(greet >= 6 and guest >= 6 and Says.reply(g, two, one) != "", "on Hari Raya people greet with the greeting of the day, and so do their neighbours: %d and %d of 12" % [greet, guest])
	f.today = cny
	_put(one, {"comm": "cina"})
	var c1 := _hear(g, one)
	_ok(_apart(_texts(r1), _texts(c1)), "two feasts, two ways of talking: Hari Raya and Chinese New Year")
	f.today = {}
	_ok(Says.hail(g, other, two) == Talk.hail(other), "on an ordinary day the greeting of one's own community")
	_put(two, {"age": 2, "fem": false})
	_put(one, {"comm": "melayu"})
	_ok(Says.hail(g, one, two) == "Tok, apa khabar?" and Says.begins(g, one, two) and not Says.begins(g, two, one) and Says.reply(g, two, one) == "Khabar baik!", "the young greet an elder first and with respect, and are answered: %s / %s" % [Says.hail(g, one, two), Says.reply(g, two, one)])
	_put(two, {"age": 1, "fem": kept[1]["fem"]})

	# ---- the scenes
	f.today = raya
	var sc := _act(f, "main", "", [one])
	_put(other, {"look": sc.get_instance_id(), "state": "look"})
	var host := _moment(g, "in a scene of the feast, a host", one, "scene", ["f_raya_day"])
	var looker := _moment(g, "...and a neighbour looking on", other, "scene", ["f_raya_guest", "part_watch"])
	_ok(_apart(_texts(host), _texts(looker)), "hosts and guests say different things at the same scene")
	_put(one, {"anim": "eat"})
	_moment(g, "...eating at the feast", one, "scene", ["f_raya_day", "part_eat"])
	_put(one, {"anim": "idle"})
	sc.key = "fw"
	_moment(g, "...at the fireworks", one, "scene", ["f_raya_day", "part_fw"])
	_put(other, {"look": 0, "state": "idle"})
	_unact(f, sc)
	f.today = {}
	f.events.now = {"kind": "wedding", "comm": one.comm, "home": Events.key(one.home), "day": g.day}
	_put(woman, {"age": 0, "role": "kin"})
	sc = _act(f, "main", "wedding", [one, two, woman])
	_moment(g, "at a wedding, the family", one, "scene", ["wed_family"])
	_moment(g, "at a wedding, a guest", two, "scene", ["wed_guest"])
	_moment(g, "at a wedding, a child", woman, "scene", ["wed_child"])
	_unact(f, sc)
	_put(woman, {"age": 1, "role": "villager"})
	f.events.now = {"kind": "birth", "comm": one.comm, "home": Events.key(one.home), "day": g.day}
	sc = _act(f, "main", "birth", [one, two])
	_moment(g, "at the cradle, the family", one, "scene", ["birth_family"])
	_moment(g, "at the cradle, a guest", two, "scene", ["birth_guest"])
	_unact(f, sc)
	f.events.now = {}
	sc = _act(f, "main", "sport", [one])
	_put(two, {"look": sc.get_instance_id(), "state": "look"})
	_moment(g, "Sports Day, in a contest", one, "scene", ["sport_play"])
	_moment(g, "Sports Day, cheering", two, "scene", ["sport_cheer", "sport_team_%d" % g.sports.team_of(two)])
	_put(two, {"look": 0, "state": "idle"})
	_unact(f, sc)
	sc = _act(f, "fire", "", [one])
	_moment(g, "a roof on fire", one, "scene", ["fire"])
	sc.key = "evac"
	_moment(g, "the flood", one, "scene", ["flood"])
	_unact(f, sc)
	var nights := 0
	for kind: String in Nights.KINDS:
		sc = _act(f, Nights.KEY, "night_" + kind, [one])
		var h := _hear(g, one)
		if kind == "mengaji":
			nights += int((h["keys"] as Dictionary).is_empty())
		else:
			nights += int((h["keys"] as Dictionary).keys() == ["night_" + kind])
		_unact(f, sc)
	_ok(nights == Nights.KINDS.size(), "the small things of the night each have their words, and the children at their lesson say nothing: %d of %d" % [nights, Nights.KINDS.size()])
	sc = _act(f, "main", "worship", [one])
	_ok(Says.choose(g, one, 3).text == "" and Says.hail(g, one, two) == "" and Says.line(g, one, 3) == "…", "nobody talks at worship")
	_unact(f, sc)
	_put(one, {"anim": "doa"})
	_ok(Says.choose(g, one, 4).text == "", "...nor at prayer")
	_put(one, {"anim": "idle"})

	# ---- a funeral, the graves: few words, and only the respectful ones
	var gentle := true
	f.events.now = {"kind": "funeral", "comm": one.comm, "home": Events.key(one.home), "day": g.day}
	f.events.mourn[Events.key(one.home)] = g.day
	sc = _act(f, "main", "funeral", [one, two])
	_put(woman, {"pos": at + Vector2(3.0, 0)})          # (somebody who happens by)
	_put(other, {"pos": at + Vector2(20.0, 0)})         # (somebody far off)
	g.hungry = true                                       # (whatever else is the matter)
	g.sky.raining = true
	var fam := _hear(g, one)
	var guestf := _hear(g, two)
	var by := _hear(g, woman)
	for lang in 3:
		gentle = gentle and _all_from(fam["texts"][lang], ["res_family"], lang) and _all_from(guestf["texts"][lang], ["res_near"], lang)
	gentle = gentle and (fam["tiers"] as Dictionary).keys() == ["hush"] and (guestf["tiers"] as Dictionary).keys() == ["hush"]
	_ok(gentle, "at a funeral the family and the guests speak only from the respectful sets")
	_ok(Says.hail(g, two, one) == "" and Says.reply(g, one, two) == "" and Says.hail(g, woman, other) == "", "...and nobody calls out a greeting")
	_ok((by["keys"] as Dictionary).is_empty() and Says.choose(g, woman, 1).text == "", "...and whoever happens by says nothing at all")
	_put(woman, {"pos": at})
	_ok(not (_hear(g, other)["tiers"] as Dictionary).has("hush"), "...while far away life goes on")
	_unact(f, sc)
	g.sky.raining = false
	var house := _hear(g, one)
	_ok((house["keys"] as Dictionary).keys() == ["res_family"], "the house in mourning keeps to them all day")
	g.hungry = false
	f.events.mourn.erase(Events.key(one.home))
	f.events.now = {}
	sc = _act(f, "main", "grave", [one])
	_ok((_hear(g, one)["keys"] as Dictionary).keys() == ["res_grave"], "at the graves on a day of remembrance: only the words for the graves")
	_unact(f, sc)
	var rest: Game.Bld = null
	for b in g.blds:
		if D.B[b.id].get("rest", false):
			rest = b
	if rest != null:
		_put(one, {"pos": Vector2(rest.i + rest.w() * 0.5, rest.j + rest.d() * 0.5)})
		_ok((_hear(g, one)["keys"] as Dictionary).keys() == ["res_grave"], "among the graves on any day: the same")
		_put(one, {"pos": at})
	else:
		print("TALK note: the town has no resting ground to stand in")
		_notes += 1
	var jokes := 0
	for k: String in Says.RESPECT:
		for e: Array in Says.lines(k):
			for s: String in e:
				jokes += int(s.contains("!") or s.contains("！") or s.to_lower().contains("ha"+"ha") or s.contains("哈"))
	_ok(jokes == 0, "the respectful sets raise no voice and make no joke")

	# ---- never the same thing twice running, nor the same on two neighbours at once
	_put(one, {"state": "work"})
	_put(two, {"state": "work", "work": one.work})
	var again := 0
	var same := 0
	var prev := ""
	var card := ""
	for salt in 300:
		var s := Says.choose(g, one, salt, [prev]).text
		again += int(s == prev)
		prev = s
		var t := Says.choose(g, two, salt, [s]).text
		same += int(s == t)
		var c := Says.line(g, one, salt)
		again += int(c == card)
		card = c
	_ok(again == 0, "nobody says the same thing twice running (300 times over, in a bubble and on the card)")
	_ok(same == 0, "two people side by side do not say the same thing at once")
	var rolled := [randi(), randf()]
	_ok(rolled == dice, "choosing words throws no dice: the kampung's luck is where it was")

	for k in people.size():
		_put(people[k], kept[k])
	for k in heroes.size():
		a.heroes[k].pos = heroes[k]
	L.lang = lang_was
	g.ship = was_ship
	g.hungry = was_hungry
	g.happy = was_happy
	await _frames(m, 2)

# ---------- the town ----------

static func _key_of(text: String) -> Array:   # the sets a line is in, in the language of the moment
	var out: Array = []
	var sets := Says.sets()
	for k: String in sets:
		for e: Array in Says.lines(k):
			if str(e[L.lang]) == text or (str(e[L.lang]).contains("%s") and text.begins_with(str(e[L.lang]).get_slice("%s", 0)) and text.ends_with(str(e[L.lang]).get_slice("%s", 1))):
				out.append(k)
	for k: String in SaysWhy.TALKS:   # (and the small conversations that explain a feast)
		for t: Dictionary in SaysWhy.of(k):
			for e: Array in t["say"]:
				if str(e[L.lang]) == text:
					out.append("why_" + k)
	return out

## Plays on for so many pictures with the view kept where people are, and writes down what comes up over heads:
## [[the words, the person's number], ...]. Counts what must never be: the same words on two heads at once, and
## somebody saying again what they said last.
static func _listen(m: Node, n: int, where: Callable, flaws: Array) -> Array:
	var bub: Bubbles = m.walk.bubbles
	var heard: Array = []
	var seen := {}
	var last := {}
	for k in n:
		if k % 90 == 0:
			var p: Vector3 = where.call()
			if p != Vector3.INF:
				m.rig.target = p
				m.rig._has_goal = false
			m.rig.zoom = 5.0
		await m.get_tree().process_frame
		var now := {}
		for e: Array in bub.says:
			var id := (e[1] as Object).get_instance_id()
			if now.has(e[4]):
				flaws[0] = int(flaws[0]) + int(not seen.has(id))
			now[e[4]] = true
			if not seen.has(id):
				seen[id] = true
				var u: Agents.Unit = e[0]
				if str(last.get(u.serial, "")) == str(e[4]) and Says.tier_of(str(_key_of(str(e[4])).front())) != "pair":   # (a greeting is a greeting)
					flaws[1] = int(flaws[1]) + 1
				last[u.serial] = e[4]
				heard.append([e[4], u.serial])
	return heard

static func _busy(g: Game, k: int) -> Vector3:   # where the k-th of the people who are up and about is
	var l: Array = []
	for u in g.agents.folk:
		if not u.gone and u.node.visible and u.director == null:
			l.append(u)
	if l.is_empty():
		return Vector3.INF
	var u: Agents.Unit = l[(k * 7) % l.size()]
	return Vector3(u.pos.x, 0, u.pos.y)

static func _town(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var bub: Bubbles = m.walk.bubbles
	var flaws: Array = [0, 0]
	L.lang = 1
	m.ui.set_speed(1)
	g.sky.t = 0.12
	bub.clear()
	var round := [0]
	var heard := await _listen(m, 1500, func() -> Vector3:
		round[0] += 1
		return _busy(g, round[0]), flaws)
	var tiers := {}
	var unknown := 0
	var greets := 0
	var hails := {}
	for l: Array in [Talk.HAIL.values(), SaysLife.REPLY.values(), SaysLife.HAIL_ELDER["melayu"], SaysLife.HAIL_ELDER["cina"], SaysLife.HAIL_ELDER["india"], SaysLife.HAIL_ELDER["kadazan"], SaysLife.HAIL_ELDER["iban"], SaysFest.GREET.values()]:
		for e: Array in l:
			hails[e[L.lang]] = true
	for e: Array in heard:
		if hails.has(e[0]):
			greets += 1
			continue
		var ks := _key_of(str(e[0]))
		if ks.is_empty():
			unknown += 1
			print("bad: over a head, words from no set: %s" % str(e[0]))
		else:
			tiers[Says.tier_of(ks[0])] = int(tiers.get(Says.tier_of(ks[0]), 0)) + 1
	_bad += unknown
	var mix: PackedStringArray = []
	for t: String in tiers:
		mix.append("%s %d" % [t, int(tiers[t])])
	_ok(heard.size() >= 6 and unknown == 0, "an ordinary morning with the view close: %d bubbles (%d greetings; %s)" % [heard.size(), greets, ", ".join(mix)])
	_ok(int(tiers.get("general", 0)) * 4 <= heard.size(), "...and small talk for no moment in particular is the lesser part of it: %d of %d" % [int(tiers.get("general", 0)), heard.size()])

	# a feast, as the calendar plays it
	f.stop_all(true)
	while not f.on_day(g.day).is_empty():
		g.day += 1
	f.forced = "raya"
	f._day = g.day
	f._new_day()
	g.sky.t = 0.3
	f._slow = 0.0
	await _frames(m, 3)
	f.snap_for = 3
	await _frames(m, 8)
	bub.clear()
	heard = await _listen(m, 1200, func() -> Vector3: return f.scene_at(), flaws)
	var festive := 0
	for e: Array in heard:
		for k: String in _key_of(str(e[0])):
			if k.begins_with("f_raya") or k == "why_raya" or k.begins_with("part_"):
				festive += 1
				break
		festive += int(str(e[0]) == "Selamat Hari Raya!")
	_ok(not f.acts.is_empty() and festive >= 2 and festive * 2 >= heard.size(), "Hari Raya as the calendar plays it: %d bubbles at its scenes, %d of them about the feast" % [heard.size(), festive])
	f.forced = ""
	f.stop_all(true)

	# a funeral, as the households play it
	var c := "melayu"
	for k: String in D.GRAVE_OF:
		if g.find(D.GRAVE_OF[k]) != null and int(g.comm.get(k, 0)) >= 3:
			c = k
			break
	var ev: Events = f.events
	ev.forced = "funeral:" + c
	ev.now = {}
	ev._choose()
	g.sky.t = 0.16
	var a := ev.rite()
	var harsh := 0
	var quiet := 0
	if a != null:
		f.snap_for = 4
		f.run(a, "main")
		await _frames(m, 6)
		_ok(Says.topic_of(g, a) == "funeral", "the rite of a funeral is known for what it is")
		bub.clear()
		heard = await _listen(m, 900, func() -> Vector3: return a.where(), flaws)
		for e: Array in heard:
			var gentle := false
			for k: String in _key_of(str(e[0])):
				gentle = gentle or Says.RESPECT.has(k)
			if gentle:
				quiet += 1
			else:
				harsh += 1
				print("bad: said at a funeral: %s" % str(e[0]))
		_ok(harsh == 0, "a funeral as the households play it, the view on the grave: %d bubbles, every one from the respectful sets" % quiet)
	else:
		print("TALK note: no funeral could be held in this town (%s)" % c)
		_notes += 1
	ev.forced = ""
	f.stop_all(true)
	_ok(int(flaws[0]) == 0, "never the same words over two heads at once")
	_ok(int(flaws[1]) == 0, "never the same words from one person twice running")

# ---------- for a picture ----------

static func _everyone(g: Game) -> Array:
	var out: Array = []
	for l: Array in [g.agents.folk, g.agents.kin, g.agents.heroes, g.agents.guards]:
		out.append_array(l)
	if g.tours != null:
		for p: Tours.Party in g.tours.parties:
			for q: Tours.Guest in p.guests:
				if q.u != null:
					out.append(q.u)
	return out

## Waits for something, for so many seconds of the clock at the most (pictures: frames are not all the same length).
static func _until(m: Node, secs: float, done: Callable) -> void:
	var spent := 0.0
	while spent < secs and not done.call():
		await m.get_tree().process_frame
		spent += m.get_process_delta_time()

## A child and its mother (or father) brought together on open ground by their door, greeting one another.
static func _family(m: Node) -> Array:
	var g: Game = m.game
	var a := g.agents
	var child: Agents.Unit = null
	var parent: Agents.Unit = null
	for c in a.kin:
		for p in a.folk:
			if child == null and c.age == 0 and c.kid > 0 and c.kid == p.pid and ReviewCustoms._usable(c) and ReviewCustoms._usable(p):
				child = c
				parent = p
	if child == null:   # (nobody born here yet: a child and a woman of its house)
		for c in a.kin:
			for p in a.folk:
				if child == null and c.age == 0 and c.home == p.home and p.fem and ReviewCustoms._usable(c) and ReviewCustoms._usable(p):
					child = c
					parent = p
					c.kid = p.pid
	if child == null:
		return []
	var open := g.find("istana") if g.find("istana") != null else parent.home   # (the open ground before the palace: nothing in the way)
	var spot := ReviewCustoms._clear(g, g.door(open) + Vector2(0, 1.2), 3.0)
	if spot == Vector2.INF:
		spot = g.door(parent.home)
	for u: Agents.Unit in [child, parent]:
		a.take(u)
		u.state = "idle"
		u.timer = 90.0
		u.gr = 0.0
		u.gm = null
		u.cargo = ""
	child.pos = spot + Vector2(0.55, 0.55)     # (a good step apart, one above the other in the picture: room for both their words)
	parent.pos = spot + Vector2(-0.55, -0.55)
	m.rig.target = Vector3(spot.x, 0, spot.y)
	m.rig._has_goal = false
	return [child, parent]

## With a window: --talk=<n>[,<whom>] holds over the heads of the n people nearest the middle of the picture what
## the chooser gives them at that moment, and saves the picture once in each language (<shot>_zh.png, _en, _ms).
## <whom>: a tier of Says (those whose nearest tier it is come first), "family" (a child and its parent are brought
## together) or "visitor" (the view goes to a party of visitors). --talk=<n>,<whom>,rain: in a shower.
static func pose(m: Node, spec: String) -> void:
	if spec.begins_with("why"):
		await ReviewWhy.pose(m, spec)
		return
	var g: Game = m.game
	var bub: Bubbles = m.walk.bubbles
	var n := maxi(int(spec.get_slice(",", 0)), 1)
	var whom := spec.get_slice(",", 1) if spec.contains(",") else ""
	var first: Array = []
	var hold := func() -> void: pass   # (keeps the people of a staged picture where they were put)
	if whom == "family":
		first = _family(m)
		if first.size() == 2:   # (standing where they were put, turned to one another, a good step apart)
			var at: Array = [(first[0] as Agents.Unit).pos, (first[1] as Agents.Unit).pos]
			hold = func() -> void:
				for k in 2:
					var me: Agents.Unit = first[k]
					me.pos = at[k]
					me.path.clear()
					me.pi = 0
					me.state = "idle"
					me.anim = "idle"
					me.timer = 90.0
					var d: Vector2 = (at[1 - k] as Vector2) - (at[k] as Vector2)
					me.node.rotation.y = atan2(d.x, d.y)
			for f in 40:
				hold.call()
				await m.get_tree().process_frame
			hold.call()
	elif whom == "visitor" and g.tours != null:
		var come := false
		for p: Tours.Party in g.tours.parties:
			come = come or not p.local
		if not come and g.tours.open() and not g.tours.stops.is_empty():   # (nobody has landed yet: a boat comes in now)
			g.tours._arrive()
			await _frames(m, 420)
		for p: Tours.Party in g.tours.parties:
			if not p.local and not p.guests.is_empty() and p.guests[0].u != null and p.guests[0].u.node.visible:
				m.rig.target = p.guests[0].u.node.position
				m.rig._has_goal = false
				for q: Tours.Guest in p.guests:
					first.append(q.u)
				break
		await _frames(m, 6)
	elif whom == "scene" and g.fest != null and not g.fest.acts.is_empty() and m.arg("at") == "":
		m.rig.target = g.fest.scene_at()
		m.rig._has_goal = false
		await _frames(m, 6)
	elif whom == "doing" and g.find(str(m.arg("at"))) != null:   # (the people of that place, once they are at their work)
		var b: Game.Bld = g.find(str(m.arg("at")))
		await _until(m, 45.0, func() -> bool:
			first.clear()
			for u in g.agents.folk:
				if u.work == b and u.state == "work" and u.node.visible:
					first.append(u)
			return first.size() >= mini(2, int(D.B[b.id].get("workers", 1))))
		await _until(m, 1.5, func() -> bool: return false)
	elif Says.TIERS.has(whom):   # (until two people whose nearest words are of that kind are in the picture)
		await _until(m, 45.0, func() -> bool:
			var seen := 0
			var s: Vector2 = m.get_viewport().get_visible_rect().size
			for u: Agents.Unit in _everyone(g):
				if bub._can(u, s):
					var ts := Says.tiers(g, u, u.mate if u.state == "chat" else null)
					seen += int(not ts.is_empty() and str((ts[0] as Array)[0]) == whom)
			return seen >= 2)
	if spec.ends_with(",rain"):   # (a shower, and a moment for people to run for the eaves)
		g.sky.raining = true
		g.sky.rain_left = 600.0
		await _until(m, 14.0, func() -> bool: return false)   # (the cloud draws over, the first drops, people look for a roof)
		for u: Agents.Unit in _everyone(g):
			if u.state == "shelter":
				first.append(u)
	var size: Vector2 = m.get_viewport().get_visible_rect().size
	var mid := size * 0.5
	var slot := int(Luck.ms() / 1000.0 / Bubbles.SLOT)
	var l: Array = []
	var inside := 0
	for u: Agents.Unit in _everyone(g):
		if not bub._can(u, size) or u == m.walk.who:
			continue
		inside += 1
		var ts := Says.tiers(g, u, u.mate if u.state == "chat" else null)
		if ts.is_empty() and u.gr <= 0.0:
			continue
		var top := str((ts[0] as Array)[0]) if not ts.is_empty() else ""
		var d: float = (m.rig.screen_of(u.node.position + Vector3(0, 0.8, 0)) as Vector2).distance_to(mid)
		l.append([d - (4000.0 if first.has(u) else (2000.0 if top == whom else 0.0)), u])
	l.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	if first.size() >= n and (whom == "doing" or whom == "family"):   # (the people the picture is about, nobody passing by)
		l = l.filter(func(x: Array) -> bool: return first.has(x[1]))
	var chosen: Array[Agents.Unit] = []
	for e: Array in l:
		var u: Agents.Unit = e[1]
		var free := chosen.size() < n
		for o in (chosen if whom != "family" else []):
			var apart: Vector2 = ((m.rig.screen_of(o.node.position) as Vector2) - (m.rig.screen_of(u.node.position) as Vector2)).abs()
			free = free and (apart.x > 205.0 or apart.y > 64.0)
		if free:
			chosen.append(u)
	print("TALK pose: %d people in the picture, %d with something to say, %d chosen (zoom %.1f, hour %.2f)" % [inside, l.size(), chosen.size(), m.rig.zoom, g.sky.t])
	var shot: String = m.arg("shot")
	# what each of them says is settled at this one moment, in all three languages (the kampung goes on meanwhile)
	var about: PackedStringArray = str(m.arg("about")).split(",", false)   # --about=rain,shelter: such words first
	var words: Array = []
	var used: Array = []
	for u in chosen:
		var mate: Agents.Unit = u.mate if u.state == "chat" else null
		var greeting := u.gr > 0.0 and u.gm != null
		if whom == "family" and first.size() == 2 and first.has(u):   # (what the two of them say to one another)
			mate = first[1 - first.find(u)]
			greeting = false
		var salt := slot
		for k in 80:   # (a line they would say now, by preference one of those asked for, and not what another says)
			var sd := Says.choose(g, u, slot + k, [], mate)
			var fits := about.is_empty() and (not Says.TIERS.has(whom) or sd.tier == whom) and (whom != "family" or sd.tier == "pair")
			for pre in about:
				fits = fits or sd.key.begins_with(pre)
			if fits and not used.has("%s/%s" % [sd.key, sd.text]):
				salt = slot + k
				used.append("%s/%s" % [sd.key, sd.text])
				break
		var three: Array = []
		for lang in 3:
			L.lang = lang
			var text := ""
			if greeting:
				text = Says.hail(g, u, u.gm) if Says.begins(g, u, u.gm) else Says.reply(g, u, u.gm)
			if text == "":
				text = Says.choose(g, u, salt, [], mate).text
			three.append(text)
		words.append([u, three, u.anim, Says.choose(g, u, salt, [], mate).tier if not greeting else "greeting"])
	for lang in 3:
		L.lang = lang
		m.ui.rebuild()
		bub.clear()
		bub.quiet.clear()
		var told: PackedStringArray = []
		for e: Array in words:
			var u: Agents.Unit = e[0]
			var text := str((e[1] as Array)[lang])
			if text == "":
				continue
			bub.say(u, text, 999.0)
			bub.says[-1][2] = 990.0   # (well past its fading in)
			told.append("%s (%s, %s, %s): %s" % [g.agents.name_of(u), u.role, e[2], e[3], text])
		print("TALK pose %s | %s" % [L.NAMES[lang], " | ".join(told)])
		RenderingServer.render_loop_enabled = true
		for k in 6:
			hold.call()
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%s.png" % ["zh", "en", "ms"][lang]))
		RenderingServer.render_loop_enabled = false
	m.get_tree().quit()

static func check(m: Node) -> void:
	_bad = 0
	_notes = 0
	var g: Game = m.game
	var was := L.lang
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	await _frames(m, 10)
	if m.arg("only") == "why":   # (while writing them: the talks of the feasts alone; not a whole check)
		ReviewWhy.words(m, _ok)
		await ReviewWhy.playing(m, _ok)
		print("TALK why alone: %d wrong" % _bad)
		return
	_words(m)
	ReviewWhy.words(m, _ok)
	await _moments(m)
	await _town(m)
	await ReviewWhy.playing(m, _ok)
	_bad += await ReviewDoing.check(m)   # the small pictures over heads: what people are doing
	L.lang = was
	print("TALK all well" if _bad == 0 else "TALK %d wrong" % _bad)
