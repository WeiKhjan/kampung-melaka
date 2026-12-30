class_name Chain
extends RefCounted
## Where a building stands among the others, in one line of pictures: what it needs → what it makes → who uses it.
## On its card before it is built (BuildCard.open), and on its own panel after (UI.open_info), where a small clock then
## lies on what is missing right now, with a few words about it.
##
## The line is worked out from data.gd ("in", "any", "keep", "pour", "grill", "sell", "out", "serve", "pop", "store",
## "faith", and the costs that name a good), so a new building or a new good has its line by itself. What the data
## cannot say stands in two small tables: SAYS (what else a good is for) and OWN (a building that handles no goods).
##
## A line is an array of steps, a step an array of items. An item is a good of D.RES, a building ("b:tukang"), or a word
## of WORDS; "/ikan" is a good that may stand in for the one before it. --check=buildcard goes over every one of them.

const MOST_USERS := 6   # so many are named; the rest is "+2", and a tap on it names them too

## [glyph, Chinese, English, Malay]
const WORDS := {
	"building": ["build", "盖房子", "Building", "Pembinaan"],
	"upgrades": ["upgrade", "高级升级", "Best upgrades", "Naik taraf"],
	"training": ["shield", "训练武士", "Training", "Latihan"],
	"arms": ["shield", "武士佩剑", "Arms a warrior", "Senjata pendekar"],
	"eat": ["food", "大家吃", "Everyone's food", "Santapan harian"],
	"room": ["build", "可以盖房", "Room to build", "Ruang membina"],
	"fields": ["padi", "田园", "Fields", "Sawah"],
	"ships": ["trade", "商船", "Ships", "Kapal dagang"],
	"armour": ["shield", "武士护身", "Protects a warrior", "Melindungi pendekar"],
	"cheaper": ["build", "盖房更省", "Cheaper building", "Binaan lebih murah"],
	"beds": ["bed", "床位", "Beds", "Katil"],
	"homes": ["home", "家家户户", "Homes", "Rumah"],   # every household's water jar (HomeWater)
	"newcomers": ["people", "新村民", "New villagers", "Penduduk baharu"],
	"hands": ["worker", "更多人手", "More hands", "Tenaga kerja"],
	"space": ["box", "更大的仓库", "Bigger stores", "Stor lebih besar"],
	"any_good": ["cart", "每样货物", "Every good", "Setiap barang"],
	"villagers": ["people", "村民", "Villagers", "Penduduk"],
	"happiness": ["smile", "大家开心", "Happiness", "Kegembiraan"],
	"sick": ["heart", "病人", "The sick", "Orang sakit"],
	"guests": ["people", "晚上的客人", "Evening guests", "Tetamu petang"],
	"food": ["food", "饮食", "Food", "Makanan"],
	"health": ["health", "健康", "Health", "Kesihatan"],
	"faith": ["faith", "信仰", "Faith", "Ibadat"],
	"learn": ["learn", "求知", "Learning", "Ilmu"],
	"fun": ["fun", "娱乐", "Fun", "Hiburan"],
	"safety": ["shield", "安全", "Safety", "Keselamatan"],
	"peace": ["faith", "心里安宁", "Peace of mind", "Ketenangan hati"],
	"paving": ["road", "石板路", "Stone path", "Jalan batu"],
	"quick": ["walk", "走得快", "Faster walking", "Lebih pantas"],
	"sooner": ["cart", "货物早到", "Goods home sooner", "Barang cepat sampai"],
	"jungle": ["tree", "树林", "Jungle", "Hutan"],
	"meadow": ["ok", "草地", "Meadow", "Padang"],
	"saplings": ["up", "树苗", "Saplings", "Anak pokok"],
	"trees": ["tree", "树林", "New trees", "Pokok baharu"],
	"boats": ["trade", "舢板", "Boats", "Perahu"],
	"far_bank": ["map", "对岸的土地", "The far bank", "Tebing seberang"],
	"spare": ["box", "多余的货", "Goods to spare", "Barang lebihan"],
	"lacking": ["cart", "缺少的货", "Goods you lack", "Barang yang kurang"],
	"warriors": ["shield", "武士", "Warriors", "Pendekar"],
	"watch": ["moon", "守夜", "Night watch", "Kawalan malam"],
	"lookout": ["target", "看火", "Fire watch", "Kawalan api"],
	"quench": ["fire", "及早灭火", "Fires put out", "Api dipadam"],
	"roofs": ["home", "房屋平安", "Safe roofs", "Rumah selamat"],
	"scholars": ["worker", "学者", "Scholars", "Cendekiawan"],
	"studies": ["book", "研究", "Studies", "Kajian"],
	"for_good": ["star", "永久的好处", "Gains for good", "Manfaat kekal"],
	"visitors": ["people", "游人", "Visitors", "Pelawat"],
	"raft": ["trade", "木排", "Log raft", "Rakit balak"],
}
## What a good is for besides the buildings that ask for it: told first. (A good named here that is not in D.RES yet waits.)
const SAYS := {
	"keris": ["arms"],
	"emas": ["training"],
	"air": ["fields"],
	"baju_kulit": ["armour"],
	"tarah": ["cheaper"],   # hewn timber: one beam pays for two of timber in any cost
}
## Buildings whose keys in data.gd do not say what goes in and what comes of it.
const OWN := {
	"istana": [["villagers"], ["emas"], ["building", "training"]],
	"jalan": [["paving"], ["quick"], ["sooner"]],
	"tebang": [["jungle"], ["meadow"], ["room"]],
	"semaian": [["saplings"], ["trees"], ["b:balak"]],
	"pangkalan": [["boats"], ["far_bank"]],
	"tukar": [["spare"], ["lacking"]],
	"pelabuhan": [["spare"], ["ships"], ["emas"]],
	"gelanggang": [["padi", "emas", "keris"], ["warriors"], ["safety"]],
	"menara": [["watch"], ["safety"], ["happiness"]],
	"bomba": [["lookout"], ["quench"], ["roofs"]],
	"akademi": [["scholars"], ["studies"], ["for_good"]],
	"rumah_pelawat": [["visitors"], ["emas"], ["building", "training"]],
	"pangkalan_balak": [["kayu"], ["raft"], ["sooner"]],   # the Log Landing (Moving)
	"gerai_kain": [["kain", "kain_celup"], ["villagers"], ["emas", "happiness"]],   # cloth for new clothes (ClothStall)
}
## Names too long for the line.
const SHORT := {
	"kedai": ["店屋", "Shophouse", "Rumah Kedai"],
}
const T := {
	"wait": ["缺%s，先等等", "No %s: waiting", "Tiada %s: menunggu"],
	"come": ["正在搬来：%s", "Being fetched: %s", "Sedang dibawa: %s"],
	"slower": ["缺%s，改用%s，慢一些", "No %s: working with %s, slower", "Tiada %s: guna %s, lebih perlahan"],
	"without": ["缺%s，照样做，慢一些", "No %s: working without it, slower", "Tiada %s: tetap bekerja, lebih perlahan"],
	"trees": ["附近没有树了，先等等", "No trees in reach: waiting", "Tiada pokok berdekatan: menunggu"],
	"spare": ["还没有多余的货可卖", "Nothing to spare yet: waiting", "Belum ada barang lebihan: menunggu"],
	"plain": ["没有多余的%s：全用%s", "No %s to spare: paid in %s alone", "Tiada %s lebihan: dibayar dengan %s sahaja"],
	"or": ["或", " or ", " atau "],
	"both": ["、", " or ", " dan "],
	"comma": ["、", ", ", ", "],
	"folk": ["%s", "%s villagers", "Orang %s"],
	"used_by": ["用在：%s", "Used by: %s", "Digunakan oleh: %s"],
}

static func t(key: String, args: Array = []) -> String:
	var s: String = (T[key] as Array)[L.lang]
	return s if args.is_empty() else s % args

# ---------- working it out ----------

## A workshop good is met with once a building that makes it stands, or some of it is in the stores.
static func met(g: Game, r: String) -> bool:
	if float(g.res.get(r, 0.0)) > 0.0:
		return true
	if not _from.has(r):
		var l: Array = []
		for id: String in D.makers(r):
			var way: Dictionary = D.BETTER.get(id, {})
			if (way.get("out", {}) as Dictionary).has(r) and not (D.B[id].get("out", {}) as Dictionary).has(r):   # made there the better way only (ore): once what that way needs stands
				id = str(way.get("manned", way.get("needs", id)))
			l.append(id)
		_from[r] = l
	for id: String in _from[r]:
		if not g.ways.kind(id).is_empty():
			return true
	return false

static var _from := {}   # good -> the kinds of building whose standing makes it known

## What the better way of working (Ways, D.BETTER) puts in place of the usual goods at a workshop, or with the
## builders ("build"): {the usual good: the better one}. Empty for nearly all of them.
static func better(g: Game, id: String) -> Dictionary:
	var w: Dictionary = g.ways.of(id) if g != null else D.BETTER.get(id, {})
	var out := {}
	for r: String in w.get("swap", {}):
		out[r] = str(w["swap"][r][0])
	return out

## The goods under these keys of a building, those the player has not met left out.
static func _goods(g: Game, id: String, keys: Array) -> Array:
	var out: Array = []
	var either := false
	for key: String in keys:
		for r: String in D.B[id].get(key, {}):
			if not out.has(r) and (key == "in" or g == null or g.good_known(r)):   # (what it cannot do without is told in any case)
				out.append("/" + r if key == "any" and either else r)
				either = key == "any"
	return out

static func _makes(id: String, g: Game = null) -> String:
	if id == "pemburu":   # (hunters bring meat without an "out" of their own)
		return "daging"
	if g != null and g.ways.open_at(id):   # what it makes the better way, while that is how it works (a mine's ore)
		for r: String in g.ways.of(id).get("out", {}):
			return r
	for r: String in D.B[id].get("out", {}):
		return r
	return ""

## The buildings that ask for a good, workshops first: [those that make something else of it, all].
static func users(r: String) -> Array:
	var shops: Array = []
	var others: Array = []
	for id: String in D.ORDER:
		var def: Dictionary = D.B[id]
		if def.get("in", {}).has(r) or def.get("any", {}).has(r) or better(null, id).values().has(r):
			shops.append(id)
		else:
			for key: String in ["keep", "pour", "grill", "sell"]:
				if def.get(key, {}).has(r):
					others.append(id)
					break
	var sooner := func(p: String, q: String) -> bool:   # those a kampung has first come first
		var a := int(D.B[p].get("unlock", 1))
		var c := int(D.B[q].get("unlock", 1))
		return a < c if a != c else D.ORDER.find(p) < D.ORDER.find(q)
	shops.sort_custom(sooner)
	others.sort_custom(sooner)
	return [shops, shops + others]

## Everything a good is for, best first.
static func uses(r: String) -> Array:
	var out: Array = []
	if r in D.FOOD or r == "makanan":
		out.append("eat")
	# what is built of it: most buildings, or only the best levels, or a few that can be named
	var all := 0
	var best := 0
	var few: Array = []
	for id: String in D.ORDER:
		if D.B[id]["cat"] == "decor" or D.tool(id):
			continue
		all += 1
		if D.cost(id, 0).has(r):
			few.append("b:" + id)
		elif D.max_lvl(id) >= D.MAX_LVL and D.cost(id, D.MAX_LVL - 1).has(r):
			best += 1
	if few.size() * 2 >= all:
		out.append("building")
	if r == "air" and HomeWater.used:
		out.append("homes")
	out.append_array(SAYS.get(r, []))
	for id: String in users(r)[1]:
		out.append("b:" + id)
	if few.size() * 2 < all and D.WORKSHOP_GOODS.has(r):
		for e: String in few:
			if not out.has(e):
				out.append(e)
	if best >= 3 and few.size() * 2 < all:
		out.append("upgrades")
	if out.size() < 2 and D.PRICE.has(r):
		out.append("ships")
	return out

## The whole line of a building: its steps, from left to right ([] for an ornament).
static func steps(id: String, g: Game = null) -> Array:
	var def: Dictionary = D.B[id]
	if D.is_decor(id) or def["cat"] == "decor":
		return []
	if OWN.has(id):
		var own := (OWN[id] as Array).duplicate(true)
		if id == "gelanggang" and g != null and g.good_known(Armour.SET):   # armour, once the kampung makes it
			(own[0] as Array).append(Armour.SET)
		return own
	var out: Array = []
	var need := _goods(g, id, ["in", "any", "keep", "pour", "grill", "sell"])
	var alt := better(g, id)
	for r: String in alt:   # the better good may stand in for the usual one
		if need.has(r) and not need.has("/" + str(alt[r])) and (g == null or g.good_known(alt[r])):
			need.insert(need.find(r) + 1, "/" + str(alt[r]))
	if not need.is_empty():
		out.append(need)
	var r := _makes(id, g)
	if r != "":
		out.append([r])
		var shops: Array = users(r)[0]
		if need.is_empty() and shops.size() == 1 and not r in D.FOOD and not D.cost("rumah", 0).has(r):
			# a raw good with one workshop to go to: what comes of it there is the point of it
			var next := _makes(shops[0])
			out.append(["b:" + str(shops[0])])
			out.append([next])
			out.append(uses(next).slice(0, 1))
		else:
			out.append(uses(r))
	elif def.has("pop"):
		if HomeWater.used:
			out.append(["air"])   # the household's water jar
		out.append_array([["beds"], ["newcomers"], ["hands"]])
	elif def.has("store"):
		out.append_array([["space"], ["any_good"]])
	elif def.has("serve"):
		var what: Array = (def["serve"] as Dictionary).keys()
		var pays: bool = def.has("pour") or def.has("grill") or def.has("sell")
		out.append(what + (["emas"] if pays else []))
		out.append(["guests"] if pays else (["sick"] if what[0] == "health" else ["happiness"]))
	elif def.has("faith"):
		out.append_array([["faith"], ["c_" + str(def["faith"])], ["happiness"]])
	elif def.get("rest", false):
		out.append_array([["peace"], ["c_" + str(D.GRAVE_OF.find_key(id))]])
	return out

static func word(e: String) -> String:
	if e.begins_with("b:"):
		var id := e.substr(2)
		return (SHORT[id] as Array)[L.lang] if SHORT.has(id) else L.t("b_" + id)
	if WORDS.has(e):
		return (WORDS[e] as Array)[L.lang + 1]
	if e.begins_with("c_"):
		return t("folk", [L.t(e)])
	return L.t(e.trim_prefix("/"))

## The picture of an item: a good's own, a word's glyph, a building as it looks at level 1.
static func picture(e: String) -> String:
	if e.begins_with("b:"):
		return e.substr(2) + "1"
	return (WORDS[e] as Array)[0] if WORDS.has(e) else e.trim_prefix("/")

## The line in words, "Tin, Timber, Water → Keris → One warrior, Chitty House".
static func text(id: String, g: Game = null) -> String:
	var out: PackedStringArray = []
	var all := steps(id, g)
	for n in all.size():
		var names: PackedStringArray = []
		for e: String in all[n]:
			if n < all.size() - 1 or names.size() < MOST_USERS:
				names.append(word(e))
		out.append(t("comma").join(names))
	return " → ".join(out)

# ---------- what is missing now ----------

static func _names(goods: Array, between: String) -> String:
	var n: PackedStringArray = []
	for r: String in goods:
		n.append(L.t(r) if L.lang == 0 else L.t(r).to_lower())   # (in the middle of a sentence)
	return between.join(n)

## It goes on without `goods`, only more slowly: with `instead` in their place, or with nothing.
static func slower(goods: Array, instead: Array = []) -> Dictionary:
	if instead.is_empty():
		return {"marks": goods, "say": t("without", [_names(goods, t("both"))])}
	return {"marks": goods, "say": t("slower", [_names(goods, t("both")), _names(instead, t("comma"))])}

## What a standing building lacks at this moment: {"marks": items of its line, "say": a few words}; {} when it lacks nothing.
## What is only a moment away (there is some in the stores, and a batch still on the bench) is not worth a word.
static func lack(g: Game, b: Game.Bld) -> Dictionary:
	if g.works.is_site(b) or b.woe != "":
		return {}
	var def: Dictionary = D.B[b.id]
	if def.has("pop"):   # a home: its water jar is empty (HomeWater); somebody is on the way with water, or there is none to fetch
		if not g.homewater.short(b):
			return {}
		return {"marks": ["air"], "say": t("come" if g.homewater.out_of(b) > 0 else "wait", [_names(["air"], "")])}
	if b.id == "perigi" and g.homewater.shorts() > 0:
		return {"marks": [], "say": g.homewater.short_line()}
	if b.id == "gelanggang":   # wounded warriors waiting there for a bed (Wounded): how many, and what would help
		var hurt := Wounded.say(g)
		return {"marks": [], "say": hurt} if hurt != "" else {}
	if def.get("fell", false):
		return {"marks": [_makes(b.id)], "say": t("trees")} if b.no_tree and b.workers > 0 else {}
	if def.has("grill"):
		for r: String in def["grill"]:
			if float(g.res[r]) < 1.0:
				return {"marks": [r], "say": t("wait", [_names([r], "")])}
	if def.has("sell"):
		for r: String in def["sell"]:
			if g.stock_of(b, r) >= 1.0 or g.available(b, r) >= 1.0:
				return {}
		return {"marks": _goods(g, b.id, ["sell"]), "say": t("spare")}
	if def.has("keep"):
		var out: Array = []
		for r: String in def["keep"]:
			if g.stock_of(b, r) < 1.0 and g.available(b, r) < 1.0:
				out.append(r)
		return slower(out) if not out.is_empty() else {}
	var idle := b.idle_reason == "no_input"
	var any: Dictionary = def.get("any", {})
	var none: Array = []    # there is none of it to be had
	var way: Array = []     # there is, and it stands still until it comes
	var words: PackedStringArray = []
	for r: String in g.missing(b):
		var these: Array = any.keys().filter(g.good_known) if any.has(r) else [r]   # (either of them would do)
		if these.any(func(k: String) -> bool: return g.piles.reach(b, k) >= 1.0):
			if idle:
				way.append_array(these)
		else:
			none.append_array(these)
			words.append(_names(these, t("or")))
	if not none.is_empty():
		return {"marks": none, "say": t("wait", [t("both").join(words)])}
	if not way.is_empty():
		return {"marks": way, "say": t("come", [_names(way, t("comma"))])}
	# nothing is wanting for the usual way. Its better way (Ways) may still want a good the kampung knows: it works on meanwhile
	var alt := better(g, b.id)
	var poor: Array = Array(g.ways.lacking(b)).filter(func(r: String) -> bool: return alt.values().has(r) and g.good_known(r))
	if not poor.is_empty() and b.workers > 0:
		return slower(poor, poor.map(func(r: String) -> String: return str(alt.find_key(r))))
	return {}

## The builders' better way (Ways.bill), for a price that is shown: this cost asks for a good a better one could pay,
## the kampung knows the better one, and none of it can be spared. {} otherwise: also when some of it does go in,
## for the price then says so itself.
static func plain(g: Game, cost: Dictionary) -> Dictionary:
	var alt := better(g, "build")
	var bill := g.bill(cost)
	var none: Array = []
	var with: Array = []
	for r: String in alt:
		if cost.has(r) and not bill.has(alt[r]) and g.good_known(alt[r]):
			none.append(alt[r])
			with.append(r)
	if none.is_empty():
		return {}
	return {"marks": none, "say": t("plain", [_names(none, t("both")), _names(with, t("comma"))])}

# ---------- on the screen ----------

const HIGH := 38.0   # an item answers a tap

## The line as a strip. With `b`, a building that stands: it follows what is missing there.
static func strip(ui: UI, id: String, b: Game.Bld = null) -> PanelContainer:
	var size := 20 if ui._wide else 21
	var p := PanelContainer.new()
	var sb := ui.sbox(Color(UI.PAPER2, 0.45), UI.R_CHIP, Color(UI.TEAK, 0.25), 1, 3)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("chain", id)
	var v := ui.vbox(0)
	p.add_child(v)
	var fl := ui.flow(7, 0)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(fl)
	var all := steps(id, ui.g)
	var made := all.find([_makes(id)])   # the step that is its own work stands out a little
	var spots := {}   # good -> its item, for the mark
	for n in all.size():
		var step: Array = all[n]
		var last := n == all.size() - 1
		var shown: Array = step.slice(0, MOST_USERS) if last else step
		for k in shown.size():
			var e: String = shown[k]
			var it := _item(ui, e, size, n == made, last and k < step.size() - 1)
			e = e.trim_prefix("/")
			if (k == 0 and n > 0) or e != shown[k]:   # the arrow, or "or", never stands alone at the end of a line
				var h := ui.hbox(5)
				h.add_child(ui.icon("right", 22) if k == 0 else ui.lbl("/", size, UI.TEAK))
				h.add_child(it)
				fl.add_child(h)
			else:
				fl.add_child(it)
			if not spots.has(e):
				spots[e] = it
		if step.size() > shown.size():
			var more := ui.lbl("+%d" % (step.size() - shown.size()), size, UI.TEAK)
			var hold := _hold(more)
			ui.tappable(hold, func() -> void: ui.bubble(_all_of(step), hold), true)
			fl.add_child(hold)
	if b == null:
		return p
	var row := ui.hbox(5)
	row.add_child(ui.icon("clock", 24))
	var say := ui.lbl("", size - 1, UI.TONE_FG["warn"], true)
	row.add_child(say)
	row.custom_minimum_size.y = 32.0
	row.visible = false
	v.add_child(row)
	var was := [""]
	var live := func() -> void:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not ui.g.blds.has(b):
			return
		var no := lack(ui.g, b)
		if str(no) == was[0]:
			return
		was[0] = str(no)
		for e: String in spots:
			_mark(ui, spots[e], (no.get("marks", []) as Array).has(e))
		say.text = no.get("say", "")
		row.visible = say.text != ""
		p.set_meta("lack", no)
	ui.updaters.append(live)
	live.call()
	return p

static func _hold(c: Control) -> PanelContainer:
	var hold := PanelContainer.new()
	hold.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hold.custom_minimum_size = Vector2(HIGH, HIGH)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hold.add_child(c)
	return hold

static func _item(ui: UI, what: String, size: int, own: bool, comma: bool) -> PanelContainer:
	var e := what.trim_prefix("/")
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.name = "Pill"
	pill.set_meta("own", own)
	_paint(ui, pill, false)
	var h := ui.hbox(3)
	pill.add_child(h)
	var ic := ui.icon(picture(e), 30 if D.RES.has(e) else (34 if e.begins_with("b:") else 25))
	h.add_child(ic)
	var c := ui.icon("clock", 18)   # the mark: a small clock at the corner of the picture
	c.name = "Mark"
	c.position = Vector2(-6.0, -5.0)
	c.size = Vector2(18, 18)
	c.visible = false
	ic.add_child(c)
	h.add_child(ui.lbl(word(e) + (t("comma").strip_edges() if comma else ""), size, UI.INK))
	var hold := _hold(pill)
	hold.set_meta("item", e)
	var tip := func() -> void: ui.bubble(_tip(ui, e), pill)
	if _tip(ui, e) != "":
		ui.tappable(hold, tip, true)
	else:
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hold

static func _paint(ui: UI, pill: PanelContainer, marked: bool) -> void:
	var own: bool = pill.get_meta("own")
	var bg: Color = UI.TONE_BG["warn"] if marked else (UI.TONE_BG["good"] if own else Color(0, 0, 0, 0))
	var sb := ui.sbox(bg, UI.R_CHIP, Color(UI.TONE_FG["warn" if marked else "good"], 0.28 if marked or own else 0.0), 1 if marked or own else 0, 1)
	sb.content_margin_left = 5.0 if marked or own else 0.0
	sb.content_margin_right = 7.0 if marked or own else 0.0
	pill.add_theme_stylebox_override("panel", sb)

static func _mark(ui: UI, item: Control, on: bool) -> void:
	var pill: PanelContainer = item.get_child(0)
	((pill.get_child(0).get_child(0) as Control).get_node("Mark") as Control).visible = on
	_paint(ui, pill, on)

static func _all_of(step: Array) -> String:
	var names: PackedStringArray = []
	for e: String in step:
		names.append(word(e))
	return t("used_by", [t("comma").join(names)])

## For the review: this building has none of `goods` and there is none to be had.
static func starve(g: Game, b: Game.Bld, goods: Array) -> void:
	for r: String in goods:
		g.res[r] = 0.0
		for o in g.blds:
			o.stock.erase(r)
	b.prog = 0.0
	b.idle_reason = g.idle_reason(b)

## What a tap on an item tells: a good as in the stores, and all it is used for; a building what it is for. ("" nothing.)
static func _tip(ui: UI, e: String) -> String:
	if e.begins_with("b:"):
		return "%s — %s" % [L.t("b_" + e.substr(2)), BuildCard.purpose(e.substr(2))]
	if WORDS.has(e) or not D.RES.has(e):
		return ""
	return ui.good_tip(e) + "\n" + _all_of(uses(e))
