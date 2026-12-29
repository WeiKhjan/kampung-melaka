class_name Threads
extends RefCounted
## One thing leads to another. Stories that follow from what has happened in the kampung, and evenings of its arts
## that come for a reason. Nothing here changes what the kampung makes, eats or owns (but for a captain's gift);
## every one of them is something to watch, and ends well.
##
## Stories (at most one a day; none on the day of a funeral, of a great feast or of remembering the dead, and only
## in hours that no feast, wedding or cradle has taken):
##   durian   it rained in the night while the durians were dropping: at first light everybody is out gathering
##   syukur   a roof caught fire and the neighbours put it out: next morning the house gives them a meal of thanks
##   nakhoda  a ship lies in port while a wedding is kept: her master comes ashore with a gift for the couple
##   pelaut   a junk from China is in port at Chinese New Year: her crew come to see the lions at the hall
##   lakon    the elder told a tale at dawn: in the afternoon the children act it out
##   pikat    two who will be married in a few days sit by the lit river in the evening; the wedding remembers it
## Evenings of the arts (at most every other day, on the same days and in free hours only):
##   wayang   the granary is well filled: the shadow play comes, by lamplight
##   lipur    a ship brought a teller of tales: he tells one at dusk, and the kampung's book gains it
##   silat    tiger or pirates were driven off, or the silat ground has pupils to show: a silat evening by torchlight
##   wau      the monsoon is blowing: kites go up in the afternoon
##
## Festival owns one (f.threads): new_day() after the feasts and the households' events of the day are known adds
## scenes to the day's plan, tick() watches for what can only be seen as it happens (rain at night, a fire, a ship).
## A story that has been staged is kept as a tale (TALES) for the kampung's book: only those seen are listed there.

const STORIES := ["durian", "syukur", "nakhoda", "pelaut", "lakon", "pikat"]
const SHOWS := ["wayang", "lipur", "silat", "wau"]
## Days before the same may come again.
const GAP := {"durian": 3, "syukur": 1, "nakhoda": 10, "pelaut": 1, "lakon": 4, "pikat": 1, "wayang": 7, "lipur": 6, "silat": 6, "wau": 5}
## The hours each takes when it is planned at dawn (those that follow a ship take the hour she is in port).
const HOURS := {"durian": [-0.02, 0.1], "syukur": [0.06, 0.18], "lakon": [0.36, 0.46], "pikat": [0.505, 0.6],
	"wayang": [0.505, 0.615], "lipur": [0.505, 0.6], "silat": [0.505, 0.6], "wau": [0.3, 0.42]}
const FULL := 0.4            # the granary counts as full enough for a shadow play from this share of what it holds
const SHOW_GAP := 2          # days from one evening of the arts to the next
const TELLER_STAYS := 5      # days a teller of tales waits for a free evening before he sails on
const TELLER_EARLY := [0.39, 0.49]   # the hours he takes when the evening is spoken for: the late afternoon
const FIRST_DAY := 3
const TELLER_ODDS := 0.5     # ships that bring a teller of tales, when one is due
const FLAT := ["taman", "perigi", "pelita", "kubur", "kubur_cina", "kebun", "ladang", "sawah", "padang", "sepak_raga", "sasar"]   # built, but nothing that stands in the way of the eye

## What is heard of each while it goes on: [sound, gain], one of them every few seconds ([least, most]).
const VOICE := {
	"durian": [[["laugh", 0.5], ["children_laugh", 0.5], ["chop", 0.35]], [5.0, 9.0]],
	"syukur": [[["laugh", 0.45], ["cup", 0.4], ["pour_tea", 0.4]], [5.0, 9.0]],
	"nakhoda": [[["cheer", 0.5], ["clap", 0.5]], [6.0, 10.0]],
	"pelaut": [[["cheer", 0.5], ["clap", 0.45]], [5.0, 9.0]],
	"lakon": [[["children_laugh", 0.55], ["clap", 0.4], ["laugh", 0.4]], [4.0, 8.0]],
	"wayang": [[["gong_small", 0.5], ["hand_drum", 0.5], ["gong_phrase", 0.5], ["hand_drum", 0.5], ["laugh", 0.35], ["gong_big", 0.4]], [2.5, 5.0]],
	"lipur": [[["hand_drum", 0.4], ["laugh", 0.4], ["clap", 0.35], ["children_laugh", 0.35]], [5.0, 9.0]],
	"silat": [[["silat_drum", 0.6], ["kiai", 0.5], ["gong_small", 0.45], ["silat_drum", 0.6], ["cheer", 0.45]], [2.5, 5.0]],
	"wau": [[["kite_hum", 0.5], ["children_laugh", 0.5], ["kite_hum", 0.5], ["cheer", 0.4]], [5.0, 9.0]],
}

const BACK := PI
const RIGHT := PI * 0.5
const LEFT := -PI * 0.5

## What the book keeps of each: [title, text] in 中文, English, Bahasa Melayu.
const TALES := {
	"durian": [["榴梿落地的清晨", "The Morning the Durians Fell", "Pagi Durian Gugur"],
		["榴梿不能摘，只能等它自己掉下来。夜里一场雨，熟透的果子纷纷落地，天一亮，全甘榜的人都出来捡。捡到的不独吃：剖开来，左邻右舍围坐一圈，你一瓣我一瓣。老人说，榴梿季里没有隔夜的仇。",
		"A durian is never picked; it is waited for. Rain in the night brings the ripe ones down, and at first light the whole kampung is out gathering. Nobody eats a durian alone: it is split on the spot and passed round the neighbours. In durian season, the old people say, no quarrel lasts the night.",
		"Durian tidak dipetik; ia ditunggu gugur. Hujan malam menjatuhkan buah yang masak, dan sebaik fajar menyingsing seluruh kampung keluar memungutnya. Durian tidak dimakan seorang diri: dikopek di situ juga dan dikongsi dengan jiran. Kata orang tua, pada musim durian tiada sengketa yang kekal sampai pagi."]],
	"syukur": [["谢邻宴", "The Meal of Thanks", "Kenduri Kesyukuran"],
		["屋顶着了火，不用喊第二声，邻居提着水桶就来了，不分哪一族哪一家。第二天早上，这家人煮了饭菜，铺开草席，请昨夜帮忙的人坐下来吃一顿。这叫感恩宴：福气要谢，帮过手的人更要谢。",
		"When a roof takes fire nobody has to call twice: the neighbours come running with pails, whatever their community. Next morning the family cooks, spreads mats and sits down everyone who helped. It is a kenduri kesyukuran, a meal of thanks: one gives thanks for being spared, and thanks the hands that came.",
		"Apabila bumbung terbakar, tidak perlu dipanggil dua kali: jiran datang berlari membawa timba, tidak kira kaum. Esok paginya tuan rumah memasak, membentang tikar dan menjemput semua yang membantu. Itulah kenduri kesyukuran: bersyukur kerana selamat, dan berterima kasih kepada tangan yang menolong."]],
	"nakhoda": [["船长来贺喜", "The Captain at the Wedding", "Nakhoda di Majlis Kahwin"],
		["满剌加的港口一年到头有外国船。碰上甘榜办喜事，船长也会上岸道贺，带一箱远方的礼物。主人家请他坐上席：远客临门，是新人的福气。很多异乡人就这样在满剌加有了亲戚。",
		"Foreign ships lay in Melaka's harbour all year round. When a wedding fell while one was in port, her master would come ashore to wish the couple well, with a chest from far away. The family gave him a place of honour: a guest from across the sea is luck for a new household. Many a stranger gained kin in Melaka that way.",
		"Kapal asing berlabuh di pelabuhan Melaka sepanjang tahun. Jika ada majlis kahwin ketika kapal di pelabuhan, nakhodanya naik ke darat mengucapkan tahniah, membawa peti dari negeri jauh. Tuan rumah memberinya tempat terhormat: tetamu dari seberang laut membawa tuah kepada pengantin. Begitulah ramai orang dagang mendapat saudara di Melaka."]],
	"pelaut": [["船员看舞狮", "Sailors at the Lion Dance", "Kelasi Menonton Tarian Singa"],
		["农历新年，港里正好泊着中国来的帆船。船员们离家几个月了，听见锣鼓声，就循声走到议事厅前。狮子一跃，他们喊得比谁都响：在离家万里的地方，过了一个像家里一样的年。",
		"A junk from China lay in port over the New Year. Her crew had been months from home; when they heard the drum and gongs they followed the sound to the hall. When the lion leapt, nobody cheered louder: half a world from home, they had a New Year like the ones they knew.",
		"Sebuah jong dari China berlabuh ketika Tahun Baru Cina. Anak kapalnya sudah berbulan-bulan meninggalkan kampung halaman; mendengar gendang dan gong, mereka mengikut bunyi itu ke balai. Apabila singa melompat, sorakan merekalah yang paling kuat: jauh di rantau orang, mereka menyambut tahun baru seperti di kampung sendiri."]],
	"lakon": [["孩子们演故事", "The Children's Play", "Lakonan Kanak-kanak"],
		["清晨老人讲的故事，到了下午就成了孩子们的戏。一个当英雄，一个当对手，树枝是剑，木凳是王座，其余的坐在地上当观众。故事就是这样一代一代传下去的：先听，再演，长大了讲给自己的孩子听。",
		"The tale an elder tells at dawn is the children's play by afternoon. One is the hero, one the rival, a stick is a keris and a stool is the throne; the rest sit on the ground and are the audience. That is how a story is handed down: first heard, then played, and told again one day to children of one's own.",
		"Cerita yang dikisahkan orang tua pada waktu subuh menjadi lakonan kanak-kanak pada petangnya. Seorang jadi wira, seorang jadi lawan, ranting jadi keris dan bangku jadi singgahsana; yang lain duduk di tanah menjadi penonton. Begitulah cerita diwariskan: mula-mula didengar, kemudian dilakonkan, dan kelak diceritakan pula kepada anak sendiri."]],
	"pikat": [["河边的黄昏", "An Evening by the River", "Petang di Tepi Sungai"],
		["成亲之前，两个年轻人可以在傍晚到河边坐一坐，不过总有一位长辈提着灯，远远地陪着。灯影落在水上，说的不过是家常话。几天后的婚礼上，全甘榜都记得那个黄昏。",
		"Before a wedding the two might sit by the river of an evening, though never alone: an aunt kept them company from a little way off, lamp in hand. The lights lay on the water and the talk was of small things. At the wedding a few days later, the whole kampung remembered that evening.",
		"Sebelum bernikah, pasangan muda boleh duduk di tepi sungai pada waktu petang, tetapi tidak berdua sahaja: seorang ibu saudara menemani dari jauh sambil memegang pelita. Cahaya lampu berbalam di air dan bualnya hal-hal kecil sahaja. Pada hari kenduri beberapa hari kemudian, seluruh kampung terkenang petang itu."]],
	"wayang": [["皮影戏之夜", "A Night of Shadow Play", "Malam Wayang Kulit"],
		["谷仓满了，就有心情看戏。皮影师傅（dalang）坐在白布后面，一盏油灯，一双手，一个人演完所有角色的声音；鼓、锣和唢呐在他身后伴奏。皮偶用牛皮刻成，观众看的是布上的影子。戏常常演到深夜，孩子们在草席上睡着了。",
		"When the granary is full there is heart for a play. The dalang sits behind a white cloth with one oil lamp and gives every character its voice, while drum, gongs and the serunai play behind him. The puppets are cut from hide; what the audience watches is their shadows. A play could run deep into the night, with the children asleep on the mats.",
		"Apabila jelapang penuh, lapanglah hati untuk berhibur. Tok dalang duduk di belakang kelir putih dengan sebuah pelita, menghidupkan suara semua watak, diiringi gendang, gong dan serunai. Patungnya ditatah daripada kulit; yang ditonton ialah bayangnya. Persembahan boleh berlarutan hingga larut malam, dan kanak-kanak pun terlena di atas tikar."]],
	"lipur": [["说书人", "The Teller of Tales", "Penglipur Lara"],
		["说书人（penglipur lara，意思是「解忧的人」）搭着商船，从一个港口走到另一个港口。黄昏时点一盏灯，他一开口，王子、公主和巨人就都来了，一个故事可以讲好几个晚上。他不识字，故事全在肚子里；他走了，故事就留在甘榜。",
		"The penglipur lara, the 'soother of cares', went from port to port on the trading ships. At dusk he lit a lamp, and when he began, princes, princesses and giants came with him; one tale could last several evenings. He could not read: the stories lived in his memory. When he sailed on, the story stayed behind in the kampung.",
		"Penglipur lara menumpang kapal dagang dari satu pelabuhan ke satu pelabuhan. Menjelang senja dia memasang pelita, dan apabila dia mula bercerita, putera, puteri dan gergasi pun muncul; satu hikayat boleh bersambung beberapa malam. Dia tidak tahu membaca: cerita tersimpan dalam ingatan. Apabila dia belayar pergi, ceritanya tinggal di kampung."]],
	"silat": [["火把下的马来武术", "Silat by Torchlight", "Silat di Bawah Cahaya Jamung"],
		["赶走了老虎或海盗，或者武场的徒弟学有所成，甘榜就在晚上办一场武术表演。先向师父行礼，再随着鼓和唢呐起式（bunga），一招一式像在跳舞，其实处处是功夫。这不是比输赢，是让大家知道：这个甘榜有人守着。",
		"After a tiger or pirates have been driven off, or when the pupils of the silat ground are ready to be seen, the kampung holds a silat evening. The fighters salute their teacher and open with the bunga, the flower, to drum and serunai: it looks like a dance, and every move of it is a guard or a strike. Nobody wins; it shows the kampung that it is well watched over.",
		"Selepas harimau atau lanun dihalau, atau apabila anak murid gelanggang sudah layak dipertontonkan, kampung mengadakan malam silat. Pesilat menyembah guru, lalu membuka langkah dengan bunga silat mengikut paluan gendang dan tiupan serunai: nampak seperti tarian, tetapi setiap geraknya tangkisan atau serangan. Tiada yang menang; ia tanda kampung ini ada penjaganya."]],
	"wau": [["放风筝的下午", "The Afternoon of Kites", "Petang Bermain Wau"],
		["季候风一起，就是放风筝的时候。大风筝（wau）用竹篾扎骨，糊上镂花的彩纸，头上绑一张弓，飞起来嗡嗡作响。放风筝的是大人：比谁飞得高，谁的弓声好听。孩子们负责仰着头看，还有追掉下来的那一只。",
		"When the monsoon blows it is the season of kites. A wau is a bamboo frame under cut and layered paper, with a bow at its head that hums in the wind. Flying one is work for grown men, who are judged by how high it climbs and how sweetly it sings. The children's part is to look up, and to run after the one that comes down.",
		"Apabila angin monsun bertiup, tibalah musim wau. Wau berangka buluh, bersobek kertas warna berlapis, dan di kepalanya dipasang busur yang berdengung ditiup angin. Menaikkannya kerja orang dewasa: dinilai pada tingginya dan merdunya dengung. Kanak-kanak pula mendongak menonton, dan mengejar wau yang putus."]],
}

var f: Festival
var g: Game
var seen := {}        # id -> [the day it was first seen, how many times]
var last := {}        # id -> the day it was last staged
var facts := {}       # what later stories hang on: "rain" (the day whose night it rained), "fire" [day, "i,j"],
                      # "won" (day a tiger or pirates were driven off), "court" [day, man's pid, woman's pid, seen],
                      # "teller" (day a ship brought one), "show" (day of the last evening of the arts)
var now := ""         # today's story
var show := ""        # this evening's (or afternoon's) show
var forced := ""      # --story=<id>
var _t := 0.0
var _won := -1
var _docked := false
var _shores: Array = []      # places on the bank given out today (shore())
var _tried := {}      # stories of the moment that have had their chance today
var _on: Array = []   # scenes of ours that are on: [act, id, the act's time at which it is next heard]
var _puppets: Array[MeshInstance3D] = []
static var _installed := false

## The things these scenes put into people's hands.
static func install() -> void:
	if _installed:
		return
	_installed = true
	Anim.register_item("durian_open", ModelsTale.mesh.bind("durian_open"), "prop")

func clear() -> void:
	seen = {}
	last = {}
	facts = {}
	now = ""
	show = ""
	_won = -1
	_docked = false
	_on = []

func save() -> Dictionary:
	return {"seen": seen, "last": last, "facts": facts}

func load_from(d: Dictionary) -> void:
	clear()
	var sn: Variant = d.get("seen")
	if typeof(sn) == TYPE_DICTIONARY:
		for k: Variant in sn:
			var e: Variant = sn[k]
			if TALES.has(k) and typeof(e) == TYPE_ARRAY and (e as Array).size() >= 2:
				seen[k] = [_num(e[0]), _num(e[1])]
	var la: Variant = d.get("last")
	if typeof(la) == TYPE_DICTIONARY:
		for k: Variant in la:
			if GAP.has(k):
				last[k] = _num(la[k])
	var fa: Variant = d.get("facts")
	if typeof(fa) == TYPE_DICTIONARY:
		for k: Variant in fa:
			var e: Variant = fa[k]
			if typeof(e) == TYPE_ARRAY:
				var l: Array = []
				for q: Variant in e:
					l.append(q if typeof(q) == TYPE_STRING else _num(q))
				facts[str(k)] = l
			else:
				facts[str(k)] = _num(e)
	var co: Variant = facts.get("court")
	if co != null and (typeof(co) != TYPE_ARRAY or (co as Array).size() != 4):
		facts.erase("court")   # (a save that was cut short)
	var fi: Variant = facts.get("fire")
	if fi != null and (typeof(fi) != TYPE_ARRAY or (fi as Array).size() != 2):
		facts.erase("fire")

## A whole number out of a save, whatever was written there.
static func _num(v: Variant) -> int:
	return int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0

static func title(id: String) -> String:
	return TALES[id][0][L.lang]

static func body(id: String) -> String:
	return TALES[id][1][L.lang]

## What people are talking about today ("" = nothing out of the ordinary): a key of Talk.LINES.
func topic() -> String:
	for id: String in [now, show]:
		if id != "" and int(last.get(id, -9)) == g.day:
			return "th_" + id
	return ""

func due(id: String) -> bool:
	return forced == id or g.day - int(last.get(id, -99)) >= int(GAP[id])

# ---------- the day ----------

## At dawn, once the day's feast and the households' event are known.
func new_day() -> void:
	now = ""
	show = ""
	_puppets.clear()
	_shores.clear()
	_tried = {}
	if forced != "":
		_force()
		return
	if facts.has("teller") and g.day - int(facts["teller"]) > TELLER_STAYS:
		facts.erase("teller")   # he has sailed on
	if g.day < FIRST_DAY or g.pop < 8 or not quiet_day() or g.run != null:   # (a short run is played against the clock: the tales are the kampung's)
		return
	# a story, if something has happened that one follows from and its hours are free
	var fire: Array = facts.get("fire", [])
	if g.story.fruit() and int(facts.get("rain", -9)) == g.day - 1 and due("durian") and open_hours(HOURS["durian"]):
		_plan("durian")
	elif fire.size() == 2 and int(fire[0]) >= g.day - 1 and f.events.house(str(fire[1])) != null and due("syukur") and open_hours(HOURS["syukur"]):
		_plan("syukur")
	elif g.story.told != "" and g.pop >= 10 and due("lakon") and open_hours(HOURS["lakon"]):
		_plan("lakon")
	else:
		_court()
	if g.day - int(facts.get("show", -9)) < SHOW_GAP:
		return
	# an evening of the arts: whichever has a reason today and has waited longest
	var can: Array = []
	if int(facts.get("won", -9)) >= g.day - 1 or (g.find("gelanggang") != null and g.pop >= 14):
		can.append("silat")
	if g.pop >= 12 and float(g.res.get("padi", 0.0)) >= FULL * g.cap and g.find("wayang") == null:
		can.append("wayang")   # (a kampung with a shadow play stage of its own has its plays there)
	if g.story.season() != "calm" and g.pop >= 10:
		can.append("wau")
	can.shuffle()
	var best := ""
	for id: String in can:
		if due(id) and open_hours(HOURS[id]) and (best == "" or int(last.get(id, -99)) < int(last.get(best, -99))):
			best = id
	if can.has("silat") and due("silat") and open_hours(HOURS["silat"]) and int(facts.get("won", -9)) >= g.day - 1:
		best = "silat"   # while the fright is fresh
	if facts.has("teller") and due("lipur"):   # he will not stay long: his evening comes before the others
		var hours := _teller_hours()
		if not hours.is_empty():
			show = "lipur"
			_plan("lipur", hours)
			return
	if best != "":
		show = best
		_plan(best)

## The hours a teller of tales can have today: the evening, or the late afternoon if that is taken; [] if neither.
func _teller_hours() -> Array:
	for hours: Array in [HOURS["lipur"], TELLER_EARLY]:
		if open_hours(hours):
			return hours
	return []

## Is today a day for stories and shows at all? Not the day of a funeral, of a great feast, or of remembering the dead.
func quiet_day() -> bool:
	if str(f.events.now.get("kind", "")) == "funeral":
		return false
	return f.today.is_empty() or not (f.today.get("major", false) or str(f.today.get("music", "")) == "fest_mourning")

## Are these hours free of every other scene planned for today (a feast's, its eve's, a wedding's, a cradle's)?
func open_hours(hours: Array) -> bool:
	for p: Array in f._plan:
		if str(p[3]) != Nights.KEY and float(p[0]) < float(hours[1]) and float(p[1]) > float(hours[0]):
			return false   # (the small things of the night go on beside anything)
	return true

## --story=<id>: on from the first moment, whatever the day is like.
func _force() -> void:
	if forced == "pikat":
		facts.erase("court")
		_court()
	elif SHOWS.has(forced):
		show = forced
		_plan(forced, [-0.03, 0.97])
	elif forced != "nakhoda" and forced != "pelaut" and STORIES.has(forced):
		_plan(forced, [-0.03, 0.97])

func _plan(id: String, hours: Array = []) -> void:
	if g.run != null and forced == "":   # (not in a short run)
		return
	if hours.is_empty():
		hours = HOURS[id]
	if STORIES.has(id):
		now = id
	f._plan.append([hours[0], hours[1], func() -> Festival.Act: return _begin(id), "main" if id != "pelaut" else "th", null, false])

## The scene itself, when its hour has come: null if it cannot be after all (rain on a show, the house pulled down).
func _begin(id: String) -> Festival.Act:
	if SHOWS.has(id) and g.sky.raining and forced == "":
		show = ""   # rained off; it will come another day
		return null
	var a: Festival.Act = call(id)
	if a == null:
		if now == id:
			now = ""
		return null
	last[id] = g.day
	a.topic = "th_" + id   # (what its people talk about: Says)
	if SHOWS.has(id):
		facts["show"] = g.day
	var first := not seen.has(id)
	seen[id] = [g.day, 1] if first else [int(seen[id][0]), int(seen[id][1]) + 1]
	if first:
		g.story.fresh += 1
	_on.append([a, id, 2.0])
	g.story.note("th_" + id, _args(id))
	g.spot.emit(L.t("th_" + id + "_t"), 2, func() -> Vector3: return a.where() if f.acts.has(a) and a.where() != Vector3.ZERO else Vector3.INF)
	return a

func _args(id: String) -> Array:
	match id:
		"lakon": return ["k:" + g.story.told] if Cards.has(g.story.told) else ["k:istana"]
		"nakhoda": return ["s:" + str(g.ship.get("from", "ming"))]
		"pikat":
			var c: Array = facts.get("court", [])
			var man := _unit(int(c[1])) if c.size() >= 3 else null
			var woman := _unit(int(c[2])) if c.size() >= 3 else null
			if man != null and woman != null:
				return [Story.who(man), Story.who(woman)]
	return []

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.0
	for k in range(_on.size() - 1, -1, -1):
		var e: Array = _on[k]
		var a: Festival.Act = e[0]
		if not f.acts.has(a):
			_on.remove_at(k)
		elif VOICE.has(e[1]) and a.t >= float(e[2]) and not a.parts.is_empty():
			var v: Array = VOICE[e[1]]
			var s: Array = v[0][randi() % (v[0] as Array).size()]
			f.sound(s[0], a.where() + Vector3(0, 0.3, 0), s[1])
			e[2] = a.t + randf_range(v[1][0], v[1][1])
	if g.sky.raining and g.sky.is_night():
		facts["rain"] = g.day
	for b in g.blds:
		if b.woe == "fire":
			facts["fire"] = [g.day, Events.key(b)]
	var won := int(g.stats.get("raids", 0)) + int(g.stats.get("tigers", 0))
	if _won >= 0 and won > _won:
		facts["won"] = g.day
	_won = won
	var docked: bool = not g.ship.is_empty() and g.ship.get("docked", false)
	var h := f.hour()
	if docked and not _docked and forced == "" and g.day >= FIRST_DAY and g.pop >= 8 and h < 0.45 and due("lipur") and not facts.has("teller") and randf() < TELLER_ODDS:
		facts["teller"] = g.day   # a teller of tales came ashore with her; he stays a few days, until an evening is free
		g.story.note("th_teller", ["s:" + str(g.ship.get("from", "ming"))])
		var hours := _teller_hours()
		if show == "" and quiet_day() and not hours.is_empty() and g.day - int(facts.get("show", -9)) >= SHOW_GAP:
			show = "lipur"
			_plan("lipur", hours)
	_docked = docked
	# what can only happen while a ship lies in port
	if forced == "":
		if not docked or now != "" or g.day < FIRST_DAY:
			return
		var from := str(g.ship.get("from", ""))
		if str(f.events.now.get("kind", "")) == "wedding" and h >= 0.455 and h < 0.56 and due("nakhoda") and not _tried.has("nakhoda"):
			_tried["nakhoda"] = true
			_plan("nakhoda", [h, minf(h + 0.1, 0.63)])
		elif str(f.today.get("id", "")) == "cny" and h >= 0.345 and h < 0.42 and from in ["ming", "ryukyu"] and due("pelaut") and not _tried.has("pelaut"):
			_tried["pelaut"] = true
			_plan("pelaut", [h, 0.44])
	elif forced in ["nakhoda", "pelaut"] and not _tried.has(forced) and (forced == "pelaut" or (str(f.events.now.get("kind", "")) == "wedding" and h >= 0.44)):
		_tried[forced] = true
		_plan(forced, [h, 0.97])

# ---------- the two who will marry ----------

func _unit(pid: int) -> Agents.Unit:
	for u in g.agents.folk:
		if u.pid == pid and not u.gone:
			return u
	return null

func _free(u: Agents.Unit) -> bool:
	# (somebody who has given a promise in their own life waits for that one, not for the luck of the river)
	return u != null and not u.gone and u.wed == 0 and u.age == 1 and u.hero == "" and u.role == "villager" and not g.hayat.vowed(u)

## The two who are to be married next, if they have been chosen and are both still here: [man, woman, seen courting].
func betrothed() -> Array:
	var c: Array = facts.get("court", [])
	if c.size() < 4:
		return []
	var man := _unit(int(c[1]))
	var woman := _unit(int(c[2]))
	if not _free(man) or not _free(woman) or Agents.family(man, woman) or g.day - int(c[0]) > 12:
		facts.erase("court")
		return []
	return [man, woman, int(c[3]) == 1]

## A wedding has been kept: if it was theirs the two are no longer waiting; if it went to two others (who had given
## each other a promise), theirs is the next.
func wed() -> void:
	betrothed()

## When a wedding is near, two are promised to each other, and the evening is theirs.
func _court() -> void:
	var near: bool = forced == "pikat" or (g.day >= int(f.events.next["wedding"]) - 2 and g.pop >= 10 and open_hours(HOURS["pikat"]))
	if not near or not due("pikat"):
		return
	if betrothed().is_empty():
		var by := {}
		for u in g.agents.folk:
			if _free(u):
				var k := "%s%d" % [u.comm, 1 if u.fem else 0]
				if not by.has(k):
					by[k] = []
				by[k].append(u)
		var pairs: Array = []
		for c: String in D.COMM:
			if by.has(c + "0") and by.has(c + "1"):
				pairs.append(c)
		if pairs.is_empty():
			return
		var c: String = pairs[randi() % pairs.size()]
		var man: Agents.Unit = by[c + "0"][randi() % (by[c + "0"] as Array).size()]
		var brides: Array = (by[c + "1"] as Array).filter(func(u: Agents.Unit) -> bool: return not Agents.family(u, man))
		if brides.is_empty():
			return
		var woman: Agents.Unit = brides[randi() % brides.size()]
		facts["court"] = [g.day, man.pid, woman.pid, 0]
	if int(facts["court"][3]) == 0:
		_plan("pikat", HOURS["pikat"] if forced == "" else [-0.03, 0.97])

# ---------- helpers for the scenes ----------

static func m(x: float, z: float, a: float, anim: String, more := {}) -> Dictionary:
	return FestActs.m(x, z, a, anim, more)

## The angle at which someone at (x, z) looks toward (tx, tz).
static func look(x: float, z: float, tx: float, tz: float) -> float:
	return atan2(tx - x, tz - z)

func _lamp(a: Festival.Act, at: Vector2, y: float, col: Color, energy: float, reach: float) -> OmniLight3D:
	if Prefs.low:
		return null
	var l := OmniLight3D.new()
	l.shadow_enabled = false
	l.omni_attenuation = 0.8
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position = Vector3(at.x, g.terrain.walk_y(at.x, at.y) + y, at.y)
	f.add_child(l)
	a.props.append(l)
	return l

## Where the ship lies, for those who come ashore from her.
func _quay() -> Vector2:
	for id: String in ["pelabuhan", "jeti"]:
		var b := g.find(id)
		if b == null:
			continue
		var door := g.door(b)   # (a harbour at the edge of the land has its door beyond it: the nearest open ground then)
		var best := Vector2.INF
		for j in range(maxi(2, b.j - 3), mini(Terrain.N - 2, b.j + b.d() + 3)):
			for i in range(maxi(2, b.i - 3), mini(Terrain.N - 2, b.i + b.w() + 3)):
				var c := Vector2(i + 0.5, j + 0.5)
				if f.free_at(c) and not g.is_solid(Vector2i(i, j)) and c.distance_to(door) < best.distance_to(door):
					best = c
		if best != Vector2.INF:
			return best
	return f.hall_gate()

## The edge of the trees nearest to the homes: where the durians fall.
func _wild() -> Vector2:
	var heart := f._heart()
	for b in g.blds:
		if b.id == "pokok" and b.variant == 2:
			return Vector2(b.i + 0.5, b.j + 1.5)
	var best := heart + Vector2(-3, 2)
	var bd := 1e9
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			if g.terrain.tile(i, j) == Terrain.JUNGLE:
				var d := Vector2(i + 0.5, j + 0.5).distance_to(heart)
				if d < bd and d > 3.0:
					bd = d
					best = Vector2(i + 0.5, j + 0.5)
	return best.move_toward(heart, 2.0)

## What stands on a tile and in the way of the eye: 0 nothing, 1 a building or rock, 2 trees (which hide more).
func _tall(i: int, j: int) -> int:
	var t := Vector2i(i, j)
	var b: Game.Bld = g.occ.get(t)
	var tile := g.terrain.tile(i, j)
	if tile == Terrain.JUNGLE or (b != null and b.id in ["pokok", "pokok_hujan", "kelapa"]) or g.terrain.tall_plant(i, j):
		return 2
	# (the floor of a cave lies under its roof: nothing is staged there)
	return 1 if tile == Terrain.ROCK or tile == Terrain.CAVE or (b != null and g.is_solid(t) and not FLAT.has(b.id)) else 0

## Ground people can get to (in a land of rivers: by foot or by boat from the palace), and not inside a cave.
func _open(i: int, j: int) -> bool:
	return g.reachable(i, j) and g.terrain.tile(i, j) != Terrain.CAVE

## Is a spot behind something, as the camera sees it (from +x +z)?
func _screened(p: Vector2) -> bool:
	for k in range(1, 5):
		for q: Vector2i in [Vector2i(k, k), Vector2i(k + 1, k), Vector2i(k, k + 1)]:
			if _tall(floori(p.x) + q.x, floori(p.y) + q.y) > (0 if k < 4 else 1):
				return true
	return false

## Ground where nobody makes merry: at the gate of a burial ground.
func _solemn(i: int, j: int) -> bool:
	for b in g.blds:
		if b.id in ["kubur", "kubur_cina"] and Rect2(b.i - 3, b.j - 3, b.w() + 6, b.d() + 6).has_point(Vector2(i + 0.5, j + 0.5)):
			return true
	return false

## A place on the bank for a few people to stand or sit by the water, [where, which way the water is], near a
## point: first of all where they can be seen, then where lamplight lies on the water, then the nearer. Each call in
## a day gives another place, `apart` tiles or more from those given before. [] if there is none.
func shore(near: Vector2, apart := 5.0) -> Array:
	var lit := {}
	for s: Array in g.glim.spots:
		lit[Vector2i((s[0] as Vector2).floor())] = float(s[2])
	var best: Array = []
	var most := -1e9
	for j in range(2, Terrain.N - 2):
		for i in range(2, Terrain.N - 2):
			var c := Vector2(i + 0.5, j + 0.5)
			if not f.free_at(c) or g.occ.has(Vector2i(i, j)) or _solemn(i, j) or not _open(i, j):
				continue
			var crowded := false
			for o: Vector2 in _shores:
				if o.distance_to(c) < apart:
					crowded = true
			if crowded:
				continue
			for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if g.terrain.tile(i + q.x, j + q.y) != Terrain.WATER or g.terrain.tile(i + q.x * 2, j + q.y * 2) != Terrain.WATER or g.terrain.bridge.has(Vector2i(i, j) + q) \
						or g.terrain.ferry.has(Vector2i(i, j) + q) or g.terrain.ferry.has(Vector2i(i, j) + q * 2):   # (not where the boats come and go)
					continue
				var back := c - Vector2(q) * 1.2
				if not f.free_at(back):
					continue
				var score := minf(float(lit.get(Vector2i(i, j), 0.0)), 3.0) * 4.0 - c.distance_to(near) * 0.6
				if not _screened(c) and not _screened(back):
					score += 100.0
				if score > most:
					most = score
					best = [c + Vector2(q) * 0.22, Vector2(q)]
				break
	if not best.is_empty():
		_shores.append(best[0])
		if f._look:
			print("STAGE shore: %s facing %s, score %.1f" % [str(best[0]), str(best[1]), most])
	return best

## The clear ground of w x d tiles nearest to a point that the camera can see into: nothing built on it, and nothing
## tall (a building, a tree, the forest, rock) standing between it and the camera, which looks from +x +z.
## null if there is none within `reach` tiles.
func _ground(w: int, d: int, near: Vector2, reach := 12.0) -> Festival.Venue:
	var n := Terrain.N
	var tall := PackedByteArray()
	var bad := PackedByteArray()
	tall.resize(n * n)
	bad.resize(n * n)
	for j in n:
		for i in n:
			var b: Game.Bld = g.occ.get(Vector2i(i, j))
			tall[j * n + i] = _tall(i, j)
			bad[j * n + i] = 0 if f.free_at(Vector2(i + 0.5, j + 0.5)) and (b == null or b.id == "jalan") and tall[j * n + i] == 0 and not _solemn(i, j) and _open(i, j) else 1
	var m1 := n + 1
	var sb := PackedInt32Array()   # how many tiles above and to the left are taken / screened
	var ss := PackedInt32Array()
	sb.resize(m1 * m1)
	ss.resize(m1 * m1)
	for j in n:
		for i in n:
			var scr := 0
			for k in range(1, 5):
				for q: Vector2i in [Vector2i(k, k), Vector2i(k + 1, k), Vector2i(k, k + 1)]:
					if i + q.x < n and j + q.y < n and tall[(j + q.y) * n + i + q.x] > (0 if k < 4 else 1):
						scr = 1
			var at := (j + 1) * m1 + i + 1
			sb[at] = bad[j * n + i] + sb[at - 1] + sb[at - m1] - sb[at - m1 - 1]
			ss[at] = scr + ss[at - 1] + ss[at - m1] - ss[at - m1 - 1]
	var best := Vector2i(-1, -1)
	var bd := reach
	for j in range(1, n - d):
		for i in range(1, n - w):
			var dist := Vector2(i + w * 0.5, j + d * 0.5).distance_to(near)
			if dist >= bd:
				continue
			var p := (j + d) * m1 + i + w
			if sb[p] - sb[p - w] - sb[p - d * m1] + sb[p - d * m1 - w] > 0:
				continue
			if (ss[p] - ss[p - w] - ss[p - d * m1] + ss[p - d * m1 - w]) * 6 > w * d:
				continue   # more than a sixth of it would be behind something
			bd = dist
			best = Vector2i(i, j)
	if best.x < 0:
		return null
	var v := Festival.Venue.new()
	v.o = Vector2(best)
	v.w = w
	v.d = d
	return v

## The same, or failing that the nearest ground that is at least free: for scenes that belong to a place.
func _field(w: int, d: int, near: Vector2, key: String, reach := 8.0) -> Festival.Venue:
	if not f._venue.has(key):
		var v := _ground(w, d, near, reach)
		if v == null:
			return f.open_ground(w, d, near, key)
		f._venue[key] = v
	return f._venue[key]

## Where a show of w x d tiles is put on: clear ground in view near a point, otherwise the square of the hall, which
## is always both. [venue, what to add to the layout's x and z, the height of the floor there (-1: open ground)].
## _put() moves a layout made for open ground onto it.
func _stage(w: int, d: int, near: Vector2, key: String) -> Array:
	if not f._venue.has(key):
		var v := _ground(w, d, near)
		if v == null and f.hosting > 0.0:   # the hall is taken by a feast of the player's giving
			v = f.open_ground(w, d, near, "")
		if v != null:
			f._venue[key] = v
	if f._look:
		print("STAGE %s: %s" % [key, str((f._venue[key] as Festival.Venue).o) if f._venue.has(key) else "the hall"])
	if f._venue.has(key):
		return [f._venue[key], 0.0, 0.0, -1.0]
	var h := f.hall()
	return [h, (h.w - w) * 0.5, 1.75 if d > 3 else 2.05, FestActs.sq(h)]

func _put(st: Array, l: Array, things: Array) -> void:
	var v: Festival.Venue = st[0]
	for e: Array in things:
		while e.size() < 5:
			e.append(0.0)
	if float(st[3]) < 0.0:
		return
	for k in range(l.size() - 1, -1, -1):
		var e: Dictionary = l[k]
		e["x"] = float(e["x"]) + float(st[1])
		e["z"] = float(e["z"]) + float(st[2])
		if float(e["z"]) < 4.02:
			e["y"] = float(e.get("y", 0.0)) + float(st[3])
		elif not f.free_at(v.at(e["x"], e["z"])):
			l.remove_at(k)   # no room before the hall for the back rows
	for e: Array in things:
		e[1] = float(e[1]) + float(st[1])
		e[2] = float(e[2]) + float(st[2])
		e[4] = float(e[4]) + float(st[3])
	if l.size() < 16:   # those who found no room in front look on from the verandah
		l.append_array(FestActs.onlookers(v, 6, "any", 0))

func _at(st: Array, x: float, z: float) -> Vector2:
	return (st[0] as Festival.Venue).at(x + float(st[1]), z + float(st[2]))

func _listen(k: int) -> Array:
	var l := [["listen", 7.0], ["laugh", 3.0], ["listen", 6.0], ["clap", 3.0], ["watch", 5.0]]
	for q in k % l.size():
		l.append(l.pop_front())
	return l

# ---------- the stories ----------

func durian() -> Festival.Act:
	var v := _field(3, 3, _wild(), "th_durian")
	var eat := [["eat", 7.0], ["laugh", 3.0], ["eat", 6.0], ["talk", 4.0]]
	var l: Array = []
	var seats := [[0.92, 1.4], [2.08, 1.45], [1.25, 2.0], [1.85, 2.02], [1.5, 0.82]]
	for k in seats.size():
		var e: Array = seats[k]
		var turn := eat.duplicate()
		for q in k % 4:
			turn.append(turn.pop_front())
		l.append(m(e[0], e[1], look(e[0], e[1], 1.5, 1.42), turn[0][0], {"who": ["own", "guest", "own", "own", "kin"][k], "seat": "side" if k % 2 == 1 else "floor", "it": {"prop": "durian_open"}, "next": turn, "own": true}))
	# still gathering under the trees, and those who only came to look
	l.append(m(0.4, 0.55, 0.6, "lift_up", {"who": "own", "fem": 0, "own": true, "next": [["lift_up", 1.4], ["set_down", 1.4], ["wipe_brow", 3.0], ["lift_up", 1.4], ["set_down", 1.4]]}))
	l.append(m(2.6, 0.5, -0.5, "set_down", {"who": "own", "own": true, "next": [["set_down", 1.4], ["lift_up", 1.4], ["call_in", 3.0], ["lift_up", 1.4]]}))
	l.append(m(2.55, 2.5, look(2.55, 2.5, 1.5, 1.4), "laugh", {"who": "kin", "own": true, "next": [["laugh", 3.0], ["point", 3.0], ["talk", 5.0], ["clap", 3.0]]}))
	for k in 3:
		var x := 0.55 + k * 0.42
		l.append(m(x, 2.55 + 0.1 * (k % 2), look(x, 2.6, 1.5, 1.4), "cheer", {"who": "kid", "comm": Festival.ALL, "seat": "squat" if k != 1 else "", "own": true, "next": [["cheer", 3.0], ["watch", 5.0], ["clap", 3.0], ["point", 3.0]]}))
	var things: Array = [[ModelsTale.mesh("durian_heap"), 1.5, 1.42, 0.3]]
	for k in 4:
		things.append([ModelsTale.mesh("durian_hold"), [0.3, 0.62, 2.45, 2.78][k], [0.82, 0.3, 0.78, 0.35][k], k * 1.3, 0.045])
	return FestActs.scene(f, v, Festival.ALL, l, things)

func syukur() -> Festival.Act:
	var fire: Array = facts.get("fire", [])
	var hb: Game.Bld = f.events.house(str(fire[1])) if fire.size() == 2 else null
	if hb == null and forced == "syukur":
		var hs := f.homes(Festival.ALL)
		hb = hs[0] if not hs.is_empty() else null
	if hb == null:
		return null
	var c := "melayu"
	var n := {}
	for u in g.agents.folk:
		if u.home == hb:
			n[u.comm] = int(n.get(u.comm, 0)) + 1
	for k: String in n:
		if int(n[k]) > int(n.get(c, 0)):
			c = k
	var v := _field(3, 3, g.door(hb) + Vector2(0.5, 1.5), "th_syukur", 6.0)
	var l: Array = FestActs.round_mat(1.5, 1.6, 1.2, 0.9, 8, ["guest", "own", "guest", "guest", "own", "guest", "kin", "guest"])
	# the people of the house wait on their guests
	l.append(m(0.45, 1.0, look(0.45, 1.0, 1.5, 1.6), "serve", {"who": "own", "fem": 1, "own": true}))
	l.append(m(2.6, 2.45, look(2.6, 2.45, 1.5, 1.6), "greet", {"who": "kin", "own": true, "next": [["greet", 3.0], ["talk", 5.0], ["laugh", 3.0], ["call_in", 3.0]]}))
	l.append(m(0.5, 2.5, look(0.5, 2.5, 1.5, 1.6), "clap", {"who": "kid", "own": true, "next": [["clap", 3.0], ["watch", 5.0], ["cheer", 2.0]]}))
	if hb.woe in ["scorch", "mend"]:   # the roof is still being put right: the neighbours' sons are at it
		l.append(m(2.55, 0.5, BACK, "saw_log", {"who": "guest", "fem": 0, "own": true}))
		l.append(m(1.9, 0.35, BACK, "build_post", {"who": "guest", "fem": 0, "own": true}))
	return FestActs.scene(f, v, [c], l, [[ModelsFest.mesh(FestActs.FEAST_OF.get(c, "feast_raya")), 1.5, 1.6, 0.0]])

func nakhoda() -> Festival.Act:
	var v := f.hall()
	var y := FestActs.sq(v)
	var from := str(g.ship.get("from", "ming"))
	var junk: bool = str(Story.ORIGIN.get(from, {}).get("kind", "junk")) == "junk"
	var quay := _quay()
	var l: Array = [m(2.98, 3.08, look(2.98, 3.08, 2.0, 2.6), "bow_low", {"who": "@ming" if junk else "@nakhoda", "comm": ["cina" if junk else "india"], "y": y, "from": quay, "own": true,
		"next": [["bow_low", 6.0], ["talk", 5.0], ["greet", 3.0], ["laugh", 3.0], ["watch", 6.0]]})]
	for k in 2:
		l.append(m(3.38 + 0.1 * k, 3.32 + 0.44 * k, look(3.4, 3.4, 2.0, 2.6), "watch", {"who": "@nelayan", "comm": ["cina" if junk else "india"], "y": y, "from": quay + Vector2(0.3 * k, 0.2), "own": true,
			"next": [["watch", 6.0], ["clap", 4.0], ["talk", 4.0], ["cheer", 3.0]]}))
	# what he brings: a treasure of his country if the kampung has not got it yet, otherwise gold for the new household
	var gift := g.story._gift_of(from) if Story.ORIGIN.has(from) else ""
	if gift != "":
		g.story.goods[gift] = g.day
		g.story.fresh += 1
		g.story.note("gift", ["s:" + from, "t:" + gift])
		g.toast.emit(L.t("gift_new", [g.story.good_title(gift)]), 2)
	else:
		g.res["emas"] = float(g.res.get("emas", 0.0)) + 40.0
		g.changed.emit()
	return FestActs.scene(f, v, Festival.ALL, l, [[ModelsTale.mesh("chest"), 2.7, 2.98, 0.4, y]])

func pelaut() -> Festival.Act:
	var v := f.hall()
	var quay := _quay()
	var l: Array = []
	for k in 4:
		var x := 1.25 + k * 0.5
		var z := 4.9 + 0.12 * (k % 2)
		if not f.free_at(v.at(x, z)):
			continue
		l.append(m(x, z, BACK + (0.3 - 0.2 * k), "cheer", {"who": "@nelayan" if k > 0 else "@ming", "comm": ["cina"], "from": quay + Vector2(0.25 * k, 0.15 * (k % 2)), "own": true,
			"next": [["cheer", 3.0], ["clap", 4.0], ["point", 3.0], ["laugh", 3.0], ["watch", 5.0]]}))
	if l.is_empty():
		return null
	return FestActs.scene(f, v, ["cina"], l)

func lakon() -> Festival.Act:
	var st := _stage(3, 3, f.hall_gate() + Vector2(2.5, 2.0), "th_lakon")
	var grp := Cards.group(g.story.told) if Cards.has(g.story.told) else "legend"
	var kid := {"who": "kid", "comm": Festival.ALL, "own": true}
	var l: Array = []
	# the elder who told it looks on from a stool, and cannot help joining in
	l.append(m(0.5, 1.0, look(0.5, 1.0, 1.5, 1.3), "talk", {"who": "kin", "seat": "stool", "own": true, "next": [["talk", 5.0], ["point", 3.0], ["laugh", 3.0], ["clap", 3.0]]}))
	if grp in ["legend", "history", "people"]:   # a hero and his rival before a king on his throne
		l.append(m(1.2, 1.35, RIGHT, "silat", _with(kid, {"fem": 0})))
		l.append(m(1.86, 1.35, LEFT, "silat", _with(kid, {"fem": 0, "off": 1.7})))
		l.append(m(1.53, 0.62, 0.0, "clap", _with(kid, {"seat": "stool", "next": [["clap", 3.0], ["point", 3.0], ["cheer", 3.0], ["watch", 4.0]]})))
	else:   # beasts of the forest, or a dance: whatever the tale was about
		l.append(m(1.2, 1.3, 0.3, "dance_free", kid))
		l.append(m(1.85, 1.2, -0.3, "dance_free", _with(kid, {"off": 2.1})))
		l.append(m(1.53, 0.62, 0.0, "sing", kid))
	for k in 4:
		var x := 0.75 + k * 0.5
		l.append(m(x, 2.25 + 0.08 * (k % 2), look(x, 2.25, 1.5, 1.2), "watch", _with(kid, {"seat": "floor", "next": [["watch", 6.0], ["clap", 3.0], ["laugh", 3.0], ["cheer", 2.0]]})))
	for k in 2:
		l.append(m(1.0 + k * 1.1, 2.8, BACK, "watch", {"who": "own", "own": true, "next": [["watch", 7.0], ["laugh", 3.0], ["talk", 4.0], ["clap", 3.0]]}))
	var things: Array = [[FestActs.stool(), 0.5, 1.0, look(0.5, 1.0, 1.5, 1.3)], [FestActs.stool(), 1.53, 0.62, 0.0]]
	_put(st, l, things)
	return FestActs.scene(f, st[0], Festival.ALL, l, things)

static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate()
	d.merge(b, true)
	return d

func pikat() -> Festival.Act:
	var bt := betrothed()
	if bt.is_empty():
		return null
	var man: Agents.Unit = bt[0]
	var woman: Agents.Unit = bt[1]
	# a bank where they can be seen from, best with lamplight lying on the water, not too far from her home
	var home := g.door(woman.home) if woman.home != null and g.blds.has(woman.home) else f._heart()
	var sh := shore(home)
	if sh.is_empty():
		sh = f.bank(home)
	var spot: Vector2 = sh[0]
	var dir := (sh[1] as Vector2).normalized()
	var v := Festival.Venue.new()
	v.o = spot - Vector2(1.5, 1.5)
	v.w = 3.0
	v.d = 3.0
	var side := Vector2(-dir.y, dir.x)
	var face := atan2(dir.x, dir.y)
	var at := func(p: Vector2) -> Vector2: return p - v.o
	var a := at.call(spot + side * 0.2 + dir * 0.12) as Vector2
	var b := at.call(spot - side * 0.2 + dir * 0.12) as Vector2
	var c := at.call(spot - dir * 1.25 + side * 0.55) as Vector2
	var d := at.call(spot - dir * 1.1 + side * 0.9) as Vector2
	var l: Array = [
		m(a.x, a.y, face - 0.3, "talk", {"u": man, "seat": "floor", "own": true, "next": [["talk", 5.0], ["sit_floor", 5.0], ["point", 3.0], ["laugh", 3.0], ["listen", 5.0]]}),
		m(b.x, b.y, face + 0.3, "listen", {"u": woman, "seat": "side", "own": true, "next": [["listen", 5.0], ["laugh", 3.0], ["sit_floor", 5.0], ["talk", 5.0], ["sit_floor", 4.0]]}),
		m(c.x, c.y, face, "lamp_up", {"who": "kin", "comm": [man.comm], "fem": 1, "own": true, "next": [["lamp_up", 7.0], ["watch", 5.0], ["yawn_stretch", 3.0]]}),
		m(d.x, d.y, face - 0.2, "watch", {"who": "kid", "comm": [man.comm], "seat": "squat", "own": true, "next": [["watch", 6.0], ["point", 3.0], ["laugh", 2.0]]}),
	]
	var s := FestActs.scene(f, v, [man.comm], l)
	s.mid = Vector3(spot.x, 0, spot.y)
	facts["court"][3] = 1
	_lamp(s, spot - dir * 1.15 + side * 0.5, 0.45, Color(1.0, 0.72, 0.4), 1.0, 2.6)
	return s

# ---------- the evenings ----------

func wayang() -> Festival.Act:
	var st := _stage(3, 4, f.hall_gate() + Vector2(2.5, 1.5), "th_wayang")
	var c := Festival.ALL
	var l: Array = [
		m(1.5, 0.66, 0.0, "sing", {"who": "@lipur", "comm": ["melayu"], "seat": "floor", "own": true, "next": [["sing", 9.0], ["talk", 5.0], ["point", 3.0]]}),
		m(0.92, 0.5, 0.5, "rebana_sit", {"who": "own", "comm": ["melayu"], "fem": 0, "seat": "floor", "grp": ""}),
		m(2.08, 0.5, -0.5, "gong_beat", {"who": "own", "comm": ["melayu"], "fem": 0, "seat": "floor", "grp": ""}),
		m(1.5, 0.3, 0.0, "flute", {"who": "kin", "comm": ["melayu"], "fem": 0, "seat": "floor"}),
	]
	for row in 4:
		for q in 5:
			var x := 0.55 + q * 0.48 + (0.2 if row % 2 == 1 else 0.0)
			var z := 1.95 + row * 0.45
			var k := row * 5 + q
			if row == 0:
				if q < 4:
					l.append(m(x + 0.2, z, BACK, "watch", {"who": "kid", "comm": c, "seat": "floor", "own": true, "next": [["watch", 7.0], ["clap", 3.0], ["point", 3.0], ["laugh", 2.0]]}))
			else:
				l.append(m(x, z, BACK, "watch", {"who": "any", "seat": ["floor", "side", "floor", "legs"][k % 4] if row < 3 else "", "own": true, "next": [["watch", 8.0], ["laugh", 3.0], ["watch", 6.0], ["clap", 3.0], ["talk", 4.0]]}))
	var things: Array = [[ModelsTale.mesh("kelir"), 1.5, 1.0, 0.0]]
	_put(st, l, things)
	var s := FestActs.scene(f, st[0], c, l, things)
	var lamp := _lamp(s, _at(st, 1.5, 1.25), 0.5, Color(1.0, 0.8, 0.5), 1.5, 3.6)
	s.tick_cb = func(a: Festival.Act, _dt: float) -> void:
		if _puppets.is_empty():   # the two on the cloth, moved by the master's hands
			for n: Node3D in a.props:
				if n is MeshInstance3D and (n as MeshInstance3D).mesh == ModelsTale.mesh("kelir"):
					for k in 2:
						var p := MeshInstance3D.new()
						p.mesh = ModelsTale.mesh("puppet:%d" % k)
						p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						p.rotation.y = 0.0 if k == 0 else PI
						n.add_child(p)
						_puppets.append(p)
		for k in _puppets.size():
			var p := _puppets[k]
			if not is_instance_valid(p):
				continue
			var s1 := 1.0 if k == 0 else -1.0
			var clash := maxf(0.0, sin(a.t * 0.7 + 0.4))   # they close, strike and fall back
			p.position = Vector3(s1 * (-0.3 + 0.2 * clash + 0.02 * sin(a.t * 5.0 + k)), 0.3 + 0.025 * absf(sin(a.t * 3.1 + k * 1.7)), 0.008 + 0.002 * k)
			p.rotation.z = s1 * (0.12 * sin(a.t * 2.3 + k * 2.0) - 0.25 * clash * absf(sin(a.t * 6.0)))
		if lamp != null and is_instance_valid(lamp):
			lamp.light_energy = 1.5 + 0.25 * sin(a.t * 9.0) * sin(a.t * 3.7)
	return s

func lipur() -> Festival.Act:
	var tree := g.find("pokok_hujan")
	var st := _stage(3, 3, g.door(tree) if tree != null else f.hall_gate() + Vector2(-2.5, 2.0), "th_lipur")
	var l: Array = [m(1.5, 0.85, 0.0, "sing", {"who": "@lipur", "comm": ["melayu"], "seat": "floor", "from": _quay(), "own": true, "next": [["sing", 9.0], ["talk", 6.0], ["point", 3.0], ["talk", 5.0], ["laugh", 3.0]]})]
	for k in 5:   # the children nearest, the grown-ups in a ring behind them
		var a := -1.0 + k * 0.5
		var x := 1.5 + sin(a) * 0.85
		var z := 0.85 + cos(a) * 0.85
		l.append(m(x, z, look(x, z, 1.5, 0.85), "listen", {"who": "kid", "comm": Festival.ALL, "seat": "floor", "own": true, "next": _listen(k)}))
	for k in 8:
		var a := -1.15 + k * 0.33
		var x := 1.5 + sin(a) * 1.4
		var z := 0.85 + cos(a) * 1.4
		l.append(m(x, z, look(x, z, 1.5, 0.85), "listen", {"who": "any", "seat": ["side", "floor", "legs", "floor"][k % 4], "own": true, "next": _listen(k + 2)}))
	var things: Array = [[ModelsTale.mesh("teller"), 1.5, 0.85, 0.0]]
	_put(st, l, things)
	var s := FestActs.scene(f, st[0], Festival.ALL, l, things)
	_lamp(s, _at(st, 1.86, 0.75), 0.42, Color(1.0, 0.74, 0.42), 1.3, 3.0)
	facts.erase("teller")
	var id := g.story._tale()   # the tale he tells stays in the book
	if id != "":
		g.story.find(id, "tale_new")
	return s

func silat() -> Festival.Act:
	var st := _stage(3, 4, f.gate_of("gelanggang") + Vector2(0.5, 2.0), "th_silat")
	var men := {"who": "own", "comm": Festival.ALL, "fem": 0}
	var l: Array = [
		m(1.12, 1.25, RIGHT, "silat", _with(men, {"grp": "a"})), m(1.88, 1.25, LEFT, "silat", _with(men, {"grp": "a", "off": 1.6})),
		m(1.12, 2.0, RIGHT, "silat", _with(men, {"grp": "b", "off": 3.1})), m(1.88, 2.0, LEFT, "silat", _with(men, {"grp": "b", "off": 4.4})),
		m(1.5, 0.5, 0.0, "watch", {"who": "@pendekar", "comm": ["melayu"], "own": true, "next": [["watch", 7.0], ["point", 3.0], ["clap", 3.0], ["talk", 4.0]]}),
		m(0.42, 0.75, RIGHT, "drum_stand", _with(men, {"grp": ""})), m(0.42, 1.3, RIGHT, "gong_beat", _with(men, {"grp": ""})), m(0.42, 1.85, RIGHT, "flute", {"who": "kin", "fem": 0}),
	]
	for k in 4:
		l.append(m(0.72 + k * 0.52, 2.95, BACK, "cheer", {"who": "kid", "comm": Festival.ALL, "seat": "floor", "own": true, "next": [["cheer", 3.0], ["watch", 6.0], ["clap", 3.0], ["point", 3.0]]}))
	for k in 10:
		l.append(m(0.45 + (k % 5) * 0.52 + (0.2 if k > 4 else 0.0), 3.35 + (k / 5) * 0.42, BACK, "watch", {"who": "any", "own": true, "next": [["watch", 7.0], ["cheer", 3.0], ["clap", 4.0], ["talk", 4.0]]}))
	var things: Array = [[ModelsTale.mesh("ring"), 1.5, 1.6, 0.0]]
	_put(st, l, things)
	var s := FestActs.scene(f, st[0], Festival.ALL, l, things)
	var lamp := _lamp(s, _at(st, 1.5, 1.6), 0.7, Color(1.0, 0.66, 0.34), 1.6, 4.2)
	s.tick_cb = func(a: Festival.Act, _dt: float) -> void:
		if lamp != null and is_instance_valid(lamp):
			lamp.light_energy = 1.6 + 0.3 * sin(a.t * 8.0) * sin(a.t * 3.1)
	return s

func wau() -> Festival.Act:
	var field := g.find("sawah")
	var v := _field(4, 3, g.door(field) + Vector2(0, 2.5) if field != null else f._heart() + Vector2(3, 4), "th_wau", 12.0)
	var l: Array = []
	for k in 3:
		var x := 0.7 + k * 1.3
		var z := 1.0 + 0.3 * (k % 2)
		l.append(m(x, z, BACK + 0.5 - 0.25 * k, "kite", {"who": "own", "comm": Festival.ALL, "fem": 0, "own": true, "off": k * 2.7}))
		l.append(m(x + 0.4, z + 0.5, BACK + 0.4 - 0.25 * k, "look_up", {"who": "kid", "comm": Festival.ALL, "own": true, "next": [["look_up", 5.0], ["cheer", 3.0], ["point", 3.0], ["clap", 3.0]]}))
	l.append(m(0.5, 2.3, BACK + 0.4, "look_up", {"who": "kin", "own": true, "next": [["look_up", 6.0], ["point", 3.0], ["talk", 5.0], ["laugh", 3.0]]}))
	l.append(m(3.4, 2.4, BACK - 0.2, "point", {"who": "kin", "own": true, "next": [["point", 3.0], ["look_up", 6.0], ["clap", 3.0]]}))
	l.append(m(2.0, 2.45, BACK, "cheer", {"who": "kid", "comm": Festival.ALL, "own": true, "next": [["cheer", 3.0], ["look_up", 5.0], ["tag", 3.0]]}))
	return FestActs.scene(f, v, Festival.ALL, l)
