class_name Story
extends RefCounted
## The kampung's memory, and the turning of its year.
##   name      what the player calls the kampung ("" = the name of the place)
##   log       the chronicle: what happened, day by day (see note and text)
##   seen      the book: culture cards (cards.gd) found so far, by building, keeping a feast, meeting a community,
##             or told as a tale by an elder (one each dawn)
##   goods     treasures that trading ships have left as gifts (GOODS)
##   done      milestones reached (MILES): long-run goals that go on after the last task
##   seasons   the trade winds: north-east monsoon, south-west monsoon and the calm between, by the day of the
##             festival year; they decide the rain, which ships call, and when the durians drop
##   news      what happened while the player was away, for the welcome-back card
## Everything here is extra: a save without it loads as before, and nothing here can make the kampung fail.

signal noted(e: Array)   # a line has been written into the chronicle (AlbumWatch)

const LOG_MAX := 240

## Where ships come from: the model they sail in, and the treasures they may leave.
const ORIGIN := {
	"ming": {"kind": "junk", "goods": ["porcelain", "silk"]},
	"ryukyu": {"kind": "junk", "goods": ["lacquer", "fan"]},
	"gujarat": {"kind": "dhow", "goods": ["cloth", "beads"]},
	"keling": {"kind": "dhow", "goods": ["pelikat", "lamp"]},
	"arab": {"kind": "dhow", "goods": ["rosewater", "incense"]},
}
const CALLS := {"ne": ["ming", "ming", "ryukyu"], "sw": ["gujarat", "keling", "arab"], "calm": ["ming", "gujarat", "keling", "ryukyu", "arab"]}
const GIFT_CHANCE := 0.25       # that a ship's first deal of a visit brings a gift, while it still has one to give (three or four ships call a day)
const RAIN_GAP := {"ne": 0.6, "sw": 1.0, "calm": 1.5}    # time between two showers, times the usual
const WIND := {"ne": 0.45, "sw": 0.42, "calm": 0.18}
const SHIP_GAP := {"ne": 1.0, "sw": 1.0, "calm": 1.8}    # time between two ships, times the usual
const RETELL := 0.35            # dawns on which an elder tells an old legend again, once every card is known
const FRUIT_LIFT := 3.0         # happiness while the durians drop
const FRUIT_DAYS := [14, 20]    # days of the festival year (about June to August)

## Treasures: title and text as [中文, English, Bahasa Melayu]. The goods are those the ports of the age were known for.
const GOODS := {
	"porcelain": {
		"title": ["青花瓷", "Blue-and-white porcelain", "Tembikar biru putih"],
		"body": [
			"白底青花的瓷器，出自景德镇的窑。中国帆船把它运遍南洋，至今在古老的海岸边仍能捡到碎片。",
			"White porcelain painted in cobalt blue, fired in the kilns of Jingdezhen. Chinese junks carried it across the southern seas, and shards of it still turn up on old shores.",
			"Tembikar putih berlukis biru kobalt dari tanur Jingdezhen. Jong China membawanya ke seluruh lautan selatan, dan serpihannya masih ditemui di pantai-pantai lama.",
		]},
	"silk": {
		"title": ["丝绸", "Silk", "Sutera"],
		"body": [
			"成匹的丝绸与锦缎，是中国南运的货物之一。在宫廷里，上好的布料既是衣料，也是君王之间往来的礼物。",
			"Bolts of silk and damask were among the goods China sent south. At court, fine cloth was a gift between rulers as much as a thing to wear.",
			"Gulungan sutera dan kain damask antara barang yang dihantar China ke selatan. Di istana, kain halus bukan sahaja dipakai, malah dijadikan hadiah antara raja.",
		]},
	"lacquer": {
		"title": ["漆器", "Lacquerware", "Barang lakuer"],
		"body": [
			"一层又一层髹上亮漆的盒子和托盘。琉球来的船，常把这类精巧的器物带到满剌加。",
			"Boxes and trays coated in layer upon layer of glossy lacquer. Ships from the Ryukyu islands called at Melaka with fine wares like these.",
			"Kotak dan dulang yang disapu berlapis-lapis lakuer berkilat. Kapal dari kepulauan Ryukyu singgah di Melaka membawa barang halus sebegini.",
		]},
	"fan": {
		"title": ["折扇", "Folding fan", "Kipas lipat"],
		"body": [
			"纸和竹做的扇子，一合就收在手里。琉球商人把扇子、纸和刀剑从更北的地方带到南方来。",
			"A fan of paper and bamboo that folds away into the hand. Ryukyu traders carried fans, paper and swords south from the lands beyond their islands.",
			"Kipas kertas dan buluh yang boleh dilipat ke dalam genggaman. Pedagang Ryukyu membawa kipas, kertas dan pedang ke selatan dari negeri di seberang kepulauan mereka.",
		]},
	"cloth": {
		"title": ["古吉拉特花布", "Gujarati cloth", "Kain Gujerat"],
		"body": [
			"在古吉拉特的作坊里印染的棉布。印度的布是那个年代最要紧的货物，在各个岛上都能用它换到香料。",
			"Cotton cloth, printed and dyed in the workshops of Gujarat. Cloth from India was the great trade good of the age: it bought spices all over the islands.",
			"Kain kapas yang dicetak dan dicelup di bengkel Gujerat. Kain dari India ialah barang dagangan utama zaman itu: dengannya rempah dibeli di serata kepulauan.",
		]},
	"beads": {
		"title": ["红玉髓珠", "Carnelian beads", "Manik akik"],
		"body": [
			"橘红色的玉髓珠子，在坎贝切割打磨。一串串珠子辗转易手，一直传到东边很远的岛上。",
			"Beads of red-orange carnelian, cut and polished in Cambay. Strings of them passed from hand to hand far into the islands of the east.",
			"Manik akik merah jingga yang dipotong dan digilap di Cambay. Untaiannya berpindah tangan hingga jauh ke pulau-pulau di timur.",
		]},
	"pelikat": {
		"title": ["布利卡特格子布", "Pulicat cloth", "Kain pelikat"],
		"body": [
			"来自科罗曼德海岸布利卡特的格子棉布。马来语至今仍叫它 kain pelikat，名字里就留着那个港口。",
			"Checked cotton from Pulicat on the Coromandel coast. The Malay word for it, kain pelikat, still carries the name of that port.",
			"Kain kapas berpetak dari Pulicat di pantai Koromandel. Nama kain pelikat masih membawa nama pelabuhan itu hingga hari ini.",
		]},
	"lamp": {
		"title": ["黄铜灯", "Brass lamp", "Pelita loyang"],
		"body": [
			"黄铜铸成的立式油灯，出自南印度工匠之手，黄昏和节日时点亮。",
			"A standing oil lamp of cast brass, made by the metalworkers of southern India and lit at dusk and on feast days.",
			"Pelita minyak berdiri daripada loyang tuang, buatan tukang logam India Selatan, dinyalakan waktu senja dan pada hari perayaan.",
		]},
	"rosewater": {
		"title": ["玫瑰水", "Rosewater", "Air mawar"],
		"body": [
			"用玫瑰花瓣蒸出来的香水，装在瓶里从西边运来。直到今天，人们还在迎客和婚礼上洒它。",
			"Water distilled from rose petals, brought in flasks from the lands of the west. It is sprinkled on guests and at weddings to this day.",
			"Air sulingan kelopak mawar, dibawa dalam kendi dari negeri-negeri barat. Hingga kini ia direnjis kepada tetamu dan dalam majlis perkahwinan.",
		]},
	"incense": {
		"title": ["乳香", "Frankincense", "Kemenyan Arab"],
		"body": [
			"阿拉伯南部的树上流出的淡色树脂。几粒放在炭火上，满屋子都是香气。",
			"Pale beads of resin from the trees of southern Arabia. A few grains on hot coals fill a whole house with scent.",
			"Butir damar pucat dari pokok di selatan Tanah Arab. Beberapa butir di atas bara mengharumkan seisi rumah.",
		]},
}
const GOODS_ORDER := ["porcelain", "silk", "lacquer", "fan", "cloth", "beads", "pelikat", "lamp", "rosewater", "incense"]

## How a card is found, other than by building the thing it is about or keeping the feast it belongs to (those two are
## automatic). Each card: a list of ways, any one of which will do. A way is [kind, argument, ...]:
##   b id        a building or decoration of that kind stands        comm id     people of that community live here
##   bc id comm  both of the above                                   stat key n  a count in Game.stats has reached n
##   fest id     that feast has been kept                            site id     the kampung stands at that place
##   ist n       the palace has that level                           troops n    so many warriors
##   comms n     so many communities                                 hero id     that hero has joined
##   night       a night has passed                                  fruit       the durians are dropping
##   season      the first turn of the winds has been seen           won         the kampung is an imperial capital
const WAYS := {
	"melayu": [["comm", "melayu"]], "cina": [["comm", "cina"]], "india": [["comm", "india"]], "kadazan": [["comm", "kadazan"]], "iban": [["comm", "iban"]],
	"baba_nyonya": [["b", "kedai"]], "chitty": [["b", "chetti"]], "mamak": [["bc", "warung", "india"]],
	"bobohizan": [["b", "kaamatan"]], "lemambang": [["b", "gawai"]], "pendekar": [["troops", 1]], "nelayan": [["b", "jeti"]], "petani": [["b", "sawah"]],
	"ketupat": [["fest", "raya"]], "lemang": [["fest", "haji"], ["fest", "raya"]], "rendang": [["stat", "meals", 40]], "nasi_lemak": [["stat", "meals", 1]],
	"satay": [["b", "pasar"]], "roti_canai": [["bc", "warung", "india"]], "teh_tarik": [["stat", "served", 30]], "kuih": [["b", "kedai"], ["fest", "solstice"]],
	"hinava": [["comm", "kadazan"]], "pansoh": [["comm", "iban"]], "tuak_lihing": [["fest", "kaamatan"], ["fest", "gawai"], ["b", "kedai_tuak"]],
	"durian": [["fruit"]], "durian_tree": [["fruit"]], "rempah": [["stat", "trades", 1]],
	"keris": [["stat", "keris", 1]], "pua_kumbu": [["b", "rumah_panjang"]], "kompang": [["fest", "maulid"], ["stat", "weddings", 1]],
	"gamelan_gong": [["b", "balai"]], "kavadi": [["fest", "thaipusam"]], "kolam": [["fest", "ponggal"], ["fest", "deepavali"]],
	"wayang_kulit": [["fest", "ghost"]], "silat": [["b", "gelanggang"], ["fest", "sultan"]], "lion_dance": [["fest", "cny"]],
	"sumazau": [["fest", "kaamatan"]], "ngajat": [["fest", "gawai"]], "congkak": [["b", "congkak"]], "wau": [["b", "wau"]],
	"harimau": [["stat", "tigers", 1]], "rusa": [["stat", "hunts", 1]], "kerbau": [["b", "kandang"]], "kelip": [["night"]],
	"enggang": [["site", "rajang"]], "tapir": [["site", "negara"]], "rafflesia": [["site", "kinabalu"]], "penyu": [["site", "langkawi"]],
	"bekantan": [["site", "rajang"]], "orangutan": [["site", "rajang"], ["site", "kinabalu"]], "mahsuri": [["site", "langkawi"]],
	"kancil": [["stat", "kancil", 1]], "hang_tuah": [["hero", "laksamana"]],
	"monsoon": [["season"]], "zheng_he": [["stat", "junks", 1], ["won"]], "tin_money": [["stat", "trades", 5]], "languages": [["comms", 2]],
	"shahbandar": [["stat", "trades", 3]], "orang_laut": [["stat", "raids", 1]], "undang": [["ist", 3]], "gotong_royong": [["fest", "fair"], ["stat", "upgrades", 3]],
	"national": [["fest", "founding"]], "open_house": [["fest", "raya"]], "wedding": [["stat", "weddings", 1]],
}
## Cards an elder may tell as a tale at dawn, one a day, while any of them is still unknown: every legend, and whatever
## of history, wildlife, craft and play the kampung has not come across by itself.
const TALE_GROUPS := ["legend", "history", "wildlife", "craft", "game", "food", "people"]

## Milestones: id, what is counted, how much, gold. Their titles are "ms_<what>" in lang.gd, with the number.
const MILES := [
	["pop25", "pop", 25, 150], ["pop50", "pop", 50, 400], ["pop80", "pop", 80, 900],
	["day30", "day", 30, 200], ["day100", "day", 100, 800],
	["kinds10", "kinds", 10, 300], ["kinds19", "kinds", 19, 1500],
	["wed3", "weddings", 3, 200], ["born5", "births", 5, 300],
	["meals300", "meals", 300, 300], ["keris20", "keris", 20, 400], ["trades20", "trades", 20, 500],
	["happy90", "happy", 90, 500], ["seri60", "seri", 60, 400], ["comm5", "comm", 5, 500],
	["cards50", "cards", 50, 200], ["cards90", "cards", 90, 600], ["cards119", "cards", 119, 2000],
	["goods5", "goods", 5, 400], ["goods10", "goods", 10, 1500],
	["photo1", "photos", 1, 50],
	["found10", "found", 10, 200], ["found25", "found", 25, 600], ["found45", "found", 45, 2000],
	["friends3", "friends", 3, 150], ["friends10", "friends", 10, 600], ["errands10", "errands", 10, 400], ["places15", "places", 15, 400],
]
const POP_MARKS := [10, 20, 30, 40, 50, 60, 80, 100]

## Parts for a kampung's name, as Malay place names are made: what kind of place, then what it is known for.
const NAME_A := ["Kampung", "Kuala", "Bukit", "Sungai", "Tanjung", "Teluk", "Pantai", "Padang", "Pulau", "Ayer", "Seri", "Pengkalan"]
const NAME_B := ["Melati", "Cempaka", "Kenanga", "Mawar", "Emas", "Damai", "Indah", "Baru", "Merbok", "Kancil", "Nibong", "Rambai", "Pinang", "Keris", "Bahagia", "Tenang", "Jaya", "Tualang"]

## The name of a township on the scoreboard. The game itself only makes names from the words above or takes the place's
## own; anything else was sent by other means and is not shown: the entry goes by its number then.
static func board_name(e: Dictionary) -> String:
	var n := str(e.get("name", ""))
	var parts := n.split(" ")
	if parts.size() == 2 and NAME_A.has(parts[0]) and NAME_B.has(parts[1]):
		return n
	for s: Dictionary in Terrain.SITES:
		if (L.T["s_" + str(s["id"])] as Array).has(n):
			return n
	return "Kampung #%d" % int(e.get("id", 0))

var g: Game
var name := ""
var log: Array = []          # [day, kind, argument...]
var seen := {}               # card id -> the day it was found
var goods := {}              # treasure id -> the day it came
var done := {}               # milestone id -> the day it was reached
var marks := {}              # things noted once: "b:<building id>", "tiger", "raid", "ship", "kancil", "durian", "pop<N>", "season"
var unread := {}             # cards that came into the book and have not been looked at: a small dot on them (CardView)
var fresh := 0               # entries in the book the player has not looked at yet
var photos := 0
var news: Array = []         # [language key, arguments] for the welcome-back card
var away := 0.0              # seconds the player was away (not capped)
var quiet := false           # nothing is announced (a save is being read, or an older one brought up to date)
var _t := 0.5
var _season := ""
var _fruit := false
var _gifted := false         # the ship in port has given its gift
var _nights := 0
var told := ""              # the card an elder told this dawn ("" = none)

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	name = ""
	log = []
	seen = {}
	unread = {}
	goods = {}
	done = {}
	marks = {}
	fresh = 0
	photos = 0
	news = []
	away = 0.0
	quiet = false
	_t = 0.5
	_season = ""
	_fruit = false
	_gifted = false
	_nights = 0

## A new kampung: the first line of its chronicle.
func begin() -> void:
	clear()
	note("founded", ["p:" + str(Terrain.site().get("id", "melaka"))])
	marks["b:istana"] = true   # what the founders brought with them is not news
	marks["b:rumah"] = true
	fresh = 0
	_t = 25.0   # the first look round waits until the player has found their feet

func save() -> Dictionary:
	var d := {"name": name, "log": log, "seen": seen, "goods": goods, "done": done, "marks": marks.keys(), "fresh": fresh, "photos": photos, "nights": _nights}
	if not unread.is_empty():
		d["unread"] = unread.keys()
	return d

func load_from(d: Dictionary) -> void:
	clear()
	if d.is_empty():   # a kampung from before there was a book: it starts its chronicle today, and knows what it has
		quiet = true
		return
	name = str(d.get("name", ""))
	for e in d.get("log", []):
		if typeof(e) == TYPE_ARRAY and (e as Array).size() >= 2:
			log.append(e)
	for k: String in d.get("seen", {}):
		if Cards.has(k):
			seen[k] = int(d["seen"][k])
	for k in d.get("unread", []):   # (a save from before there were dots has none: what was found is not new)
		if seen.has(str(k)):
			unread[str(k)] = true
	for k: String in d.get("goods", {}):
		if GOODS.has(k):
			goods[k] = int(d["goods"][k])
	for k: String in d.get("done", {}):
		done[k] = int(d["done"][k])
	for k in d.get("marks", []):
		marks[str(k)] = true
	fresh = int(d.get("fresh", 0))
	photos = int(d.get("photos", 0))
	_nights = int(d.get("nights", 0))

# ---------- the chronicle ----------

## Write a line into the chronicle. Arguments are numbers, or words with a prefix that says how to read them in the
## player's language when shown: b: building, c: community, f: feast, e: era, h: hero, p: place, t: treasure, s: the land a ship is from,
## m: milestone "<what>:<n>", n: a villager "<community>:<0 man 1 woman>:<name number>", k: culture card.
func note(kind: String, args: Array = []) -> void:
	var e: Array = [g.day, kind]
	e.append_array(args)
	log.append(e)
	if log.size() > LOG_MAX:
		log.pop_front()
	if not quiet:
		fresh += 1
		noted.emit(e)

## Something that is written down only the first time it happens.
func once(mark: String, kind: String, args: Array = []) -> bool:
	if marks.has(mark):
		return false
	marks[mark] = true
	if kind != "" and not quiet:
		note(kind, args)
	return true

static func who(u: Agents.Unit) -> String:
	if u.hero != "":
		return "h:" + u.hero
	return "n:%s:%d:%d" % [u.comm, 1 if u.fem else 0, u.nm if u.nm >= 0 else u.serial]

func word(a) -> String:
	if typeof(a) != TYPE_STRING:
		return str(int(a)) if typeof(a) in [TYPE_FLOAT, TYPE_INT] else str(a)
	var s: String = a
	var k := s.substr(2)
	match s.substr(0, 2):
		"b:": return L.t("b_" + k)
		"c:": return L.t("c_" + k)
		"f:": return L.t("fest_" + k)
		"e:": return L.t("era" + k)
		"h:": return L.t("h_" + k)
		"p:": return L.t("s_" + k)
		"t:": return good_title(k)
		"s:": return L.t("land_" + k)
		"k:": return Cards.title(k, L.lang)
		"y:": return g.kisah.word(k)
		"m:": return L.t("ms_" + k.get_slice(":", 0), [int(k.get_slice(":", 1))])
		"n:":
			var p := k.split(":")
			if p.size() == 3 and Life.NAMES.has(p[0]):
				return Life.name_of(p[0], int(p[1]) == 1, int(p[2]))
	return s

## One line of the chronicle, in the player's language.
func text(e: Array) -> String:
	var key := "log_" + str(e[1])
	if not L.T.has(key):
		return str(e[1])
	var args: Array = []
	for k in range(2, e.size()):
		if typeof(e[k]) in [TYPE_FLOAT, TYPE_INT]:
			args.append(int(e[k]))
		else:
			args.append(word(e[k]))
	var s: String = (L.T[key] as Array)[L.lang]
	if s.count("%s") + s.count("%d") != args.size():
		return s.replace("%s", "…").replace("%d", "…")
	return s % args

# ---------- the book ----------

func cards_total() -> int:
	return Cards.CARDS.size()

## A culture card comes into the book. `tell` says how to announce it ("" = not at all).
func find(id: String, tell := "book_new") -> bool:
	if not Cards.has(id) or seen.has(id):
		return false
	seen[id] = g.day
	if quiet:
		return true
	unread[id] = true
	fresh += 1
	if tell != "":
		g.toast.emit(L.t(tell, [Cards.title(id, L.lang)]), 0)
	return true

func good_title(id: String) -> String:
	return str((GOODS[id]["title"] as Array)[L.lang]) if GOODS.has(id) else id

func good_body(id: String) -> String:
	return str((GOODS[id]["body"] as Array)[L.lang]) if GOODS.has(id) else ""

## Where a treasure comes from: the land whose ships carry it.
func good_from(id: String) -> String:
	for o: String in ORIGIN:
		if (ORIGIN[o]["goods"] as Array).has(id):
			return o
	return ""

func _way(w: Array) -> bool:
	match str(w[0]):
		"b": return g.built(str(w[1])) > 0
		"comm": return int(g.comm.get(w[1], 0)) > 0
		"bc": return g.built(str(w[1])) > 0 and int(g.comm.get(w[2], 0)) > 0
		"stat": return int(g.stats.get(w[1], 0)) >= int(w[2])
		"fest": return g.fest != null and g.fest.held.has(w[1])
		"site": return str(Terrain.site().get("id", "")) == str(w[1])
		"ist": return g.istana_lvl() >= int(w[1])
		"troops": return g.troops >= int(w[1])
		"comms": return g.communities().size() >= int(w[1])
		"hero": return g.hero_lvl(str(w[1])) > 0
		"night": return _nights > 0
		"fruit": return fruit() and g.day > 1
		"season": return marks.has("season")
		"won": return g.won
	return false

## Look over the kampung for anything new to write down.
func _scan() -> void:
	for b in g.blds:
		if g.works.is_site(b):
			continue
		find(Later.of("ui").culture_of(b.id), "")
		var mk := "b:" + b.id
		if marks.has(mk):
			continue
		marks[mk] = true
		if not quiet and b.id != "jalan" and b.id != "istana" and not D.is_decor(b.id):
			note("first_b", ["b:" + b.id])
	if g.fest != null:
		for id: String in g.fest.held:
			var e = Later.of("festival").entry(id)
			if not e.is_empty():
				find(str(e.get("card", "")))
	var told := false   # one piece of news at a time; the rest waits for the next look
	for id: String in WAYS:
		if seen.has(id) or told:
			continue
		for w: Array in WAYS[id]:
			if _way(w):
				find(id)
				told = not quiet
				break
	if int(g.stats.get("tigers", 0)) > 0:
		once("tiger", "tiger")
	if int(g.stats.get("raids", 0)) > 0:
		once("raid", "raid")
	if int(g.stats.get("kancil", 0)) > 0:
		once("kancil", "kancil")
	for n: int in POP_MARKS:
		if g.pop >= n and once("pop%d" % n, ""):
			if not quiet and g.pop < n + 10:   # a kampung that is already big does not recite all it has passed
				note("pop", [n])
	_miles()

func value(what: String) -> int:
	match what:
		"pop": return g.pop
		"day": return g.day - 1
		"kinds": return g.fest.held.size() if g.fest != null else 0
		"happy": return int(g.happy)
		"seri": return g.seri
		"comm": return g.communities().size()
		"cards": return seen.size()
		"goods": return goods.size()
		"photos": return photos
		"friends": return g.bonds.friends() if g.agents != null else 0
		"places": return g.bonds.places.size()
		"found": return g.finds.found()
	return int(g.stats.get(what, 0))

func _miles() -> void:
	for m: Array in MILES:
		var goal := int(m[2]) if m[1] != "cards" else mini(int(m[2]), cards_total())
		if done.has(m[0]) or value(m[1]) < goal:
			continue
		done[m[0]] = g.day
		if quiet:
			continue
		var tok := "m:%s:%d" % [m[1], int(m[2])]
		note("mile", [tok])
		g.res["emas"] = float(g.res["emas"]) + float(m[3])
		g.toast.emit(L.t("mile_new", [word(tok)]), 2)
		g.changed.emit()

# ---------- the year of the winds ----------

## "ne" north-east monsoon, "sw" south-west monsoon, "calm" between the two.
func season(day := -1) -> String:
	if g.fest == null:
		return "calm"
	var y = g.fest.yd(g.day if day < 0 else day)
	if y >= 26 or y <= 8:
		return "ne"
	if y >= 12 and y <= 23:
		return "sw"
	return "calm"

func fruit(day := -1) -> bool:
	if g.fest == null:
		return false
	var y = g.fest.yd(g.day if day < 0 else day)
	return y >= int(FRUIT_DAYS[0]) and y <= int(FRUIT_DAYS[1])

## What the durian season adds to everybody's happiness.
func lift() -> float:
	return FRUIT_LIFT if fruit() and g.day > 1 else 0.0

## A land whose ships are at sea in this season.
func ship_from() -> String:
	var l: Array = CALLS[season()]
	return str(l[randi() % l.size()])

func ship_gap() -> float:
	return float(SHIP_GAP[season()])

func _winds() -> void:
	var s := season()
	if g.sky != null:
		g.sky.rain_gap = float(RAIN_GAP[s])
		g.sky.wind = float(WIND[s])
	var first := _season == ""   # just begun or just loaded: the season is what it is, no news
	if s != _season:
		_season = s
		if not first and not quiet:
			marks["season"] = true
			g.toast.emit(L.t("sea_%s_t" % s), 2 if s != "calm" else 0)
	var fr := fruit() and g.day > 1
	if fr != _fruit:
		_fruit = fr
		if fr:
			once("durian", "durian")
			if not first and not quiet:
				g.toast.emit(L.t("durian_t"), 2)
		g._refresh_needs()   # the lift shows at once

# ---------- ships and their gifts ----------

func ship_came(from: String) -> void:
	_gifted = false
	once("ship", "ship", ["s:" + from])
	if str(ORIGIN[from]["kind"]) == "junk":
		g.stats["junks"] = int(g.stats.get("junks", 0)) + 1

## Something this land's ships carry that the kampung does not have yet ("" = it has it all).
func _gift_of(from: String) -> String:
	for id: String in ORIGIN[from]["goods"]:
		if not goods.has(id):
			return id
	return ""

## Called when a deal is struck with the ship in port: now and then the captain leaves a gift.
func dealt() -> void:
	if _gifted or g.ship.is_empty():
		return
	var from := str(g.ship.get("from", ""))
	if not ORIGIN.has(from):
		return
	var id := _gift_of(from)
	if id == "" or randf() > GIFT_CHANCE:
		_gifted = true
		return
	_gifted = true
	goods[id] = g.day
	fresh += 1
	note("gift", ["s:" + from, "t:" + id])
	g.toast.emit(L.t("gift_new", [good_title(id)]), 2)

# ---------- the people ----------

func _single(c: String, fem: bool, home_key: String, to: Agents.Unit = null) -> Agents.Unit:
	var best: Agents.Unit = null
	for u in g.agents.folk:
		if to != null and Agents.family(u, to):
			continue
		if u.comm != c or u.fem != fem or u.wed > 0 or u.gone or g.hayat.vowed(u):   # (the promised wait for their own)
			continue
		if best == null or (u.home != null and Later.of("events").key(u.home) == home_key):
			best = u
	return best

## A wedding in a community: two of its people who are not yet married become husband and wife.
## Two who are promised to each other (a choice made in somebody's life) come before anybody else; after them `pair`,
## the two who were seen together by the river [man, woman, seen courting] (Threads.betrothed), if there are such.
## Returns the numbers of the two [man, woman], [] if nobody was free.
func wedding(c: String, home_key: String, pair: Array = []) -> Array:
	var vow = g.hayat.promised(c)
	if not vow.is_empty():
		pair = vow
	var man: Agents.Unit = pair[0] if pair.size() >= 2 else _single(c, false, home_key)
	var woman: Agents.Unit = pair[1] if pair.size() >= 2 else _single(c, true, home_key, man)
	if man != null and woman == null:   # nobody but his own mother and sisters: then she chooses
		woman = _single(c, true, home_key)
		man = _single(c, false, home_key, woman) if woman != null else null
	if man == null or woman == null:
		note("wedding_c", ["c:" + c])
		return []
	man.wed = woman.pid
	woman.wed = man.pid
	g.hayat.wed(man, woman)
	note("wedding_th" if pair.size() >= 3 and pair[2] else "wedding", [who(man), who(woman)])
	return [man.pid, woman.pid]

## A child is born: its name, and a mother if the community has one to give. Returns [girl, name number, parent's number].
func birth(c: String, home_key: String) -> Array:
	var mother: Agents.Unit = null   # a married woman of the community, sooner one of the house where the cradle stands
	for u in g.agents.folk:
		if u.comm != c or not u.fem or u.gone or u.wed <= 0:
			continue
		if mother == null or (u.home != null and Later.of("events").key(u.home) == home_key):
			mother = u
	var girl := randi() % 2 == 0
	var nm = g.agents.free_name(c, girl)
	var tok := "n:%s:%d:%d" % [c, 1 if girl else 0, nm]
	if mother != null:
		note("birth", [tok, who(mother)])
		g.hayat.mile(mother, "child", [tok])
		var father = g.agents.by_pid(mother.wed)
		if father != null:
			g.hayat.mile(father, "child", [tok])
	else:
		note("birth_c", [tok])
	return [girl, nm, mother.pid if mother != null else 0]

# ---------- every step, every dawn ----------

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 2.0
	_winds()
	_scan()
	if quiet:   # an older save is now up to date: from here on things are announced
		quiet = false
		if log.is_empty():
			note("begin")
			fresh = 0

func new_day() -> void:
	_nights += 1
	told = ""
	if g.day >= 3 and g.pop >= 6:
		var id := _tale()
		if id != "" and find(id, "tale_new"):
			told = id   # (the children may make a play of it in the afternoon: Threads)
		elif id == "" and randf() < RETELL:   # every tale is known: now and then an old favourite is told again
			var old := Cards.ids("legend")
			if not old.is_empty():
				told = old[randi() % old.size()]

## A card nobody here knows yet, for an elder to tell.
func _tale() -> String:
	var l: Array = []
	for grp: String in TALE_GROUPS:
		for id in Cards.ids(grp):
			if not seen.has(id):
				l.append(id)
		if l.size() >= 4:   # legends first, then history, and so on
			break
	return str(l[randi() % l.size()]) if not l.is_empty() else ""

# ---------- while the player was away ----------

## Called once after a save is read, with the real seconds since it was written.
func came_back(secs: float) -> void:
	away = secs
	news = []
	if secs < 600.0:
		return
	var was := quiet
	quiet = true    # told on the welcome-back card, not as a row of messages
	# newcomers, if there are beds and food for them: one for each half hour away, three at most
	var n := 0
	for k in mini(3, int(secs / 1800.0)):
		if g.pop < g.pop_cap and g.homeless == 0 and not g.hungry and g.food() >= maxf(15.0, g.pop * D.EAT * g.rule("eat") * D.GROW_FOOD_DAYS * DaySky.DAY_LEN / 60.0) * 2.0:
			var c := g._next_comm()
			if c == "":
				break
			g.pop += 1
			g.comm[c] = int(g.comm.get(c, 0)) + 1
			n += 1
	if n > 0:
		g.recompute(false)
		news.append(["news_new", [n]])
	# a ship that called and found nobody to trade with leaves a gift with the harbour master
	if secs >= 3600.0 and g.find("pelabuhan") != null:
		var from := ship_from()
		var id := _gift_of(from)
		if id != "":
			goods[id] = g.day
			log.append([g.day, "gift", "s:" + from, "t:" + id])
			news.append(["news_gift", [good_title(id)]])
	# and the elders went on telling their tales
	if secs >= 1800.0 and g.day >= 3:
		var id := _tale()
		if id != "":
			seen[id] = g.day
			unread[id] = true
			news.append(["news_tale", [Cards.title(id, L.lang)]])
	quiet = was
	fresh += news.size()

static func span(secs: float) -> String:
	var m := int(secs / 60.0)
	if m >= 60:
		return L.t("span_hm", [m / 60, m % 60])
	return L.t("span_m", [maxi(1, m)])
