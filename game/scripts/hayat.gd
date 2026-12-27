class_name Hayat
extends RefCounted
## Everybody's road through life. Now and then a villager comes to a crossroads: a small choice that belongs to their
## time of life (a child, somebody young, the newly married, a parent, an elder). Each way on offer asks something of
## them over the next few days. Whether they do it or not is remembered: it marks them, changes whom they are close to,
## and decides which crossroads they come to later.
##
## People choose and keep their word, or do not, by themselves. Whoever the player walks as (Walk) is the player's for
## the while: the choice is theirs to make and the promise theirs to keep, to let go, or to leave to the villager, who
## carries on from wherever the player left it.
##
## Every text is [中文, English, Bahasa Melayu]; {me} and {to} stand for the names of the two people. Everyday matters
## only, as in Talk: nothing here speaks for a faith. For a native reader of each language to go over.

const OFTEN := 0.55          # the chance, each dawn, that somebody with nothing in hand comes to a crossroads
const KEEPS := 0.65          # how often people keep their word when left to themselves...
const KEEPS_BY := {"diligent": 0.2, "devout": 0.15, "dreamy": -0.2, "playful": -0.15}   # ...and how their nature moves that
const PATH_MAX := 10         # crossroads remembered for each person (a save holds every life)
const GREET_AGAIN := 40.0    # seconds before a second greeting of the same person counts
const WATCH_NEAR := 1.8      # how near the door of a workplace a child must stand to be watching the work

## Which workplaces make a trade.
const GROUPS := {"sea": ["jeti"], "land": ["sawah", "kebun", "ladang", "kandang"], "craft": ["tukang", "lombong", "balak"]}
## Marks of something left undone. An elder may yet put them right.
const SORE := ["heartsore", "unreliable", "cold", "distant", "absent", "busy", "aloof", "proud"]

## The crossroads. "stage": whose it is (child youth wed parent elder); "to": whom it is about (sweet spouse child old
## friend young), and without such a person there is no such crossroads; "need": marks they must carry ("a|b" either,
## "!a" not, "a*" beginning so); "again": days before it may come round again (none: once in a life).
## Each way: "if" (b:<trade> such a workplace stands, u:kid u:old u:cat there is one about, t:<mark>), "do" the things
## to be done [what, whom or where, how much] within "days", and what comes of keeping ("keep") or not ("fail"):
## marks gained ("tag") and shed ("drop"), warmth with the other ("bond"), something more ("fx"), and a line to tell it by.
const CHOICES := [
	{"id": "c_morning", "stage": ["child"], "again": 6,
		"t": ["晴朗的早晨", "A bright morning", "Pagi yang cerah"],
		"d": ["大人去干活了，朋友们在外面喊。今天做什么好？", "The grown-ups are off to work and friends are calling outside. What shall today be for?", "Orang dewasa pergi bekerja, kawan-kawan memanggil di luar. Hari ini nak buat apa?"],
		"opts": [
			{"id": "watch", "days": 2, "do": [["watch", "any", 25]],
				"t": ["去看大人干活", "Go and watch the grown-ups work", "Pergi tengok orang dewasa bekerja"],
				"keep": {"tag": ["handy"], "say": ["看了一上午，{me}的手也痒了，想自己试试。", "A morning of watching, and {me}'s hands itch to try.", "Sepagi menonton, tangan {me} pun gatal nak mencuba."]},
				"fail": {"tag": ["dreamy"], "say": ["{me}半路上追蝴蝶去了。", "{me} went chasing butterflies on the way instead.", "Di tengah jalan, {me} pergi mengejar rama-rama pula."]}},
			{"id": "play", "days": 2, "if": "u:kid", "do": [["greet", "kid", 2]],
				"t": ["找朋友玩", "Play with friends", "Main dengan kawan"],
				"keep": {"tag": ["friendly"], "drop": ["shy"], "say": ["{me}交了新朋友，笑到肚子疼。", "{me} made new friends and laughed till it hurt.", "{me} dapat kawan baru, ketawa sampai sakit perut."]},
				"fail": {"tag": ["shy"], "say": ["{me}站在远处看，没敢走过去。", "{me} stood watching from far off and never dared go over.", "{me} hanya memandang dari jauh, tak berani mendekat."]}},
			{"id": "tale", "days": 2, "if": "u:old", "do": [["greet", "old", 1], ["sit", "", 1]],
				"t": ["听老人讲故事", "Listen to an elder's tale", "Dengar cerita orang tua"],
				"keep": {"tag": ["tales"], "fx": "card", "say": ["这个故事，{me}会记一辈子。", "A story {me} will remember for a lifetime.", "Cerita yang akan {me} ingat seumur hidup."]},
				"fail": {"tag": ["restless"], "say": ["{me}坐不住，故事没听完就跑了。", "{me} could not sit still, and ran off before the end.", "{me} tak boleh duduk diam, lari sebelum cerita habis."]}},
		]},
	{"id": "c_cat", "stage": ["child"], "if": "u:cat",
		"t": ["一只小猫", "A little cat", "Seekor anak kucing"],
		"d": ["一只瘦瘦的猫跟着走了一路。", "A thin little cat has followed all the way home.", "Seekor kucing kurus mengikut sepanjang jalan pulang."],
		"opts": [
			{"id": "care", "days": 2, "do": [["pet", "", 2]],
				"t": ["照顾它", "Look after it", "Jaga dia"],
				"keep": {"tag": ["gentle"], "say": ["猫认得{me}了，一见面就蹭过来。", "The cat knows {me} now, and comes rubbing up at the sight.", "Kucing itu sudah kenal {me}, terus menggesel bila nampak."]},
				"fail": {"tag": ["forgetful"], "say": ["后来{me}忘了，猫自己走了。", "Then it slipped {me}'s mind, and the cat went its own way.", "Kemudian {me} terlupa, kucing itu pun pergi sendiri."]}},
			{"id": "shoo", "do": [],
				"t": ["赶它走", "Shoo it away", "Halau dia"],
				"keep": {"tag": ["tough"], "say": ["猫跑了，头也没回。", "The cat ran off and did not look back.", "Kucing itu lari, tak menoleh lagi."]}},
		]},
	{"id": "y_trade", "stage": ["youth"], "need": ["!trade:*"],
		"t": ["这双手，做什么？", "What will these hands do?", "Tangan ini nak buat apa?"],
		"d": ["该学一门本事了。家里人都在等一句话。", "Time to settle on a trade. The family is waiting to hear which.", "Sudah tiba masa memilih satu kerja. Keluarga menunggu jawapan."],
		"opts": [
			{"id": "sea", "days": 3, "if": "b:sea", "do": [["work", "sea", 45]],
				"t": ["跟着海走", "Follow the sea", "Ikut laut"],
				"keep": {"tag": ["trade:sea"], "drop": ["drifter"], "fx": "job:sea", "say": ["{me}的网撒得又圆又远，大家都叫渔夫了。", "{me} casts a net round and far now, and is called a fisher.", "{me} menebar jala bulat dan jauh, sudah dipanggil nelayan."]},
				"fail": {"tag": ["drifter"], "say": ["{me}没去几回码头，有什么活就做什么。", "{me} hardly went down to the jetty, and takes whatever work comes.", "{me} jarang turun ke jeti; apa kerja yang ada, itulah dibuat."]}},
			{"id": "land", "days": 3, "if": "b:land", "do": [["work", "land", 45]],
				"t": ["守着田地", "Keep to the land", "Setia pada tanah"],
				"keep": {"tag": ["trade:land"], "drop": ["drifter"], "fx": "job:land", "say": ["{me}插的秧又直又齐，是把种田的好手了。", "{me} plants a straight row now: a farmer through and through.", "{me} menanam lurus dan kemas, sudah jadi petani sejati."]},
				"fail": {"tag": ["drifter"], "say": ["{me}没下几回田，有什么活就做什么。", "{me} was seldom in the fields, and takes whatever work comes.", "{me} jarang turun ke bendang; apa kerja yang ada, itulah dibuat."]}},
			{"id": "craft", "days": 3, "if": "b:craft", "do": [["work", "craft", 45]],
				"t": ["学一门手艺", "Learn a craft", "Belajar bertukang"],
				"keep": {"tag": ["trade:craft"], "drop": ["drifter"], "fx": "job:craft", "say": ["{me}手上磨出了茧，活也做出了样子。", "{me} has the calluses now, and the work to show for them.", "Tangan {me} sudah berbelulang, hasil kerjanya pun menjadi."]},
				"fail": {"tag": ["drifter"], "say": ["{me}学了几天就放下了，有什么活就做什么。", "{me} gave it up after a few days, and takes whatever work comes.", "{me} berhenti selepas beberapa hari; apa kerja yang ada, itulah dibuat."]}},
		]},
	{"id": "y_heart", "stage": ["youth"], "to": "sweet", "need": ["!vow"], "again": 12,
		"t": ["心里有个人", "Someone on the mind", "Ada seseorang di hati"],
		"d": ["最近老是想起{to}。", "Lately the thoughts keep turning to {to}.", "Sejak akhir-akhir ini asyik teringat kepada {to}."],
		"opts": [
			{"id": "court", "days": 3, "do": [["greet", "to", 3]],
				"t": ["去找{to}说说话", "Go and talk to {to}", "Pergi berbual dengan {to}"],
				"keep": {"tag": ["vow"], "drop": ["heartsore"], "fx": "vow", "bond": 3, "say": ["{to}笑了。两家人开始商量日子。", "{to} smiled. The two families have begun to talk of a day.", "{to} tersenyum. Dua keluarga mula berbincang tentang hari baik."]},
				"fail": {"tag": ["heartsore"], "bond": -1, "say": ["{me}话到嘴边，又咽了回去。", "The words came as far as {me}'s lips, and went back down.", "Kata-kata {me} sampai di bibir, lalu ditelan semula."]}},
			{"id": "friend", "days": 3, "do": [["greet", "other", 2]],
				"t": ["托朋友去说", "Ask a friend to speak for you", "Minta kawan sampaikan hajat"],
				"keep": {"tag": ["vow", "matched"], "drop": ["heartsore"], "fx": "vow", "bond": 2, "say": ["朋友把话带到了，{to}点了头。", "A friend carried the word, and {to} nodded.", "Kawan menyampaikan hajat, dan {to} mengangguk."]},
				"fail": {"tag": ["heartsore"], "say": ["朋友等了很久，{me}始终没开口。", "The friend waited, and {me} never asked.", "Kawan menunggu, tetapi {me} tidak pernah meminta."]}},
			{"id": "wait", "days": 3, "do": [["work", "any", 40]],
				"t": ["先把活干好", "Work first", "Kerja dahulu"],
				"keep": {"tag": ["steady"], "drop": ["idle"], "say": ["{me}活干得漂亮，心事先放一放。", "{me}'s work is good and steady; the heart can wait.", "Kerja {me} kemas dan tekun; hal hati biar dahulu."]},
				"fail": {"tag": ["idle"], "say": ["{me}活没干好，人也没去见。", "{me} neither did the work nor made the visit.", "Kerja {me} tak siap, orangnya pun tak dijumpai."]}},
		]},
	{"id": "y_neighbour", "stage": ["youth", "wed", "parent"], "to": "friend", "again": 9,
		"t": ["邻居有难处", "A neighbour in a fix", "Jiran dalam kesusahan"],
		"d": ["{to}家里忙不过来，开口请帮忙。", "{to} has more work than hands, and has asked for help.", "{to} tidak menang tangan, dan meminta pertolongan."],
		"opts": [
			{"id": "help", "days": 2, "do": [["work", "any", 30], ["greet", "to", 1]],
				"t": ["放下手里的事去帮忙", "Drop everything and help", "Tinggalkan kerja sendiri dan tolong"],
				"keep": {"tag": ["kind"], "drop": ["unreliable", "aloof"], "bond": 2, "say": ["{to}说，这份情记下了。", "{to} says this will not be forgotten.", "Kata {to}, budi ini tidak akan dilupakan."]},
				"fail": {"tag": ["unreliable"], "bond": -2, "say": ["{me}答应了，却没有去。{to}没说什么。", "{me} said yes and did not come. {to} said nothing.", "{me} sudah berjanji tetapi tidak datang. {to} diam sahaja."]}},
			{"id": "refuse", "do": [],
				"t": ["自己也忙，推掉", "Too busy: say no", "Sibuk juga: tolak"],
				"keep": {"tag": ["aloof"], "bond": -1, "say": ["{to}点点头，自己去忙了。", "{to} nodded and got on with it alone.", "{to} mengangguk, lalu meneruskan seorang diri."]}},
		]},
	{"id": "w_home", "stage": ["wed", "parent"], "to": "spouse",
		"t": ["新的一家人", "A new household", "Rumah tangga baru"],
		"d": ["成了家，日子怎么过，得和{to}商量。", "Married now, and how the days are to be lived is for {to} and {me} to settle.", "Sudah berumah tangga; bagaimana hari dilalui, {me} dan {to} yang menentukan."],
		"opts": [
			{"id": "together", "days": 3, "do": [["greet", "to", 2], ["sit", "", 1]],
				"t": ["每天坐下来说说话", "Sit down together every day", "Duduk berbual setiap hari"],
				"keep": {"tag": ["close"], "drop": ["distant", "cold"], "bond": 3, "say": ["{me}和{to}话越说越多。", "{me} and {to} have more to say to each other each day.", "{me} dan {to} makin hari makin banyak cerita."]},
				"fail": {"tag": ["distant"], "bond": -1, "say": ["{me}和{to}各忙各的，一天说不上几句话。", "{me} and {to} are each busy with their own, and hardly speak in a day.", "{me} dan {to} masing-masing sibuk, sehari tak sampai beberapa patah kata."]}},
			{"id": "save", "days": 3, "do": [["work", "any", 50]],
				"t": ["多干活，攒点东西", "Work harder and put something by", "Kerja lebih, simpan sedikit"],
				"keep": {"tag": ["provider"], "drop": ["weary"], "say": ["米缸满了，{me}心里踏实。", "The rice jar is full, and {me}'s mind is easy.", "Tempayan beras penuh, hati {me} pun tenang."]},
				"fail": {"tag": ["weary"], "say": ["{me}想得多，做得少，人倒先累了。", "{me} planned more than was done, and is tired all the same.", "{me} banyak merancang, sedikit berbuat, penat juga akhirnya."]}},
		]},
	{"id": "w_quarrel", "stage": ["wed", "parent"], "to": "spouse", "need": ["distant|weary|idle|unreliable|busy|proud"], "again": 10,
		"t": ["一场口角", "A quarrel", "Satu pertengkaran"],
		"d": ["为了一点小事，和{to}拌了嘴。", "Over next to nothing, there were hard words with {to}.", "Kerana hal kecil, bertikam lidah dengan {to}."],
		"opts": [
			{"id": "sorry", "days": 2, "do": [["greet", "to", 2]],
				"t": ["先开口说对不起", "Be the first to say sorry", "Minta maaf dahulu"],
				"keep": {"tag": ["close"], "drop": ["distant", "cold", "proud"], "bond": 2, "say": ["话说开了。{to}把饭又热了一遍。", "It was talked through, and {to} warmed the rice again.", "Sudah berterus terang, dan {to} memanaskan nasi semula."]},
				"fail": {"tag": ["cold"], "bond": -2, "say": ["{me}和{to}谁也没开口，屋里静得很。", "Neither {me} nor {to} spoke first. The house is very quiet.", "{me} dan {to} sama-sama membisu. Rumah sunyi sekali."]}},
			{"id": "proud", "do": [],
				"t": ["等对方先开口", "Wait for them to speak", "Tunggu dia bersuara dahulu"],
				"keep": {"tag": ["proud"], "bond": -1, "say": ["{me}等了很久。", "It was a long wait for {me}.", "Lama juga {me} menunggu."]}},
		]},
	{"id": "p_child", "stage": ["parent"], "to": "child", "again": 10,
		"t": ["孩子一天天大了", "The child is growing", "Anak makin besar"],
		"d": ["{to}什么都想学。教点什么好？", "{to} wants to learn everything. What is it to be?", "{to} mahu belajar semuanya. Apa yang patut diajar?"],
		"opts": [
			{"id": "trade", "days": 3, "if": "t:trade:*", "do": [["work", "own", 40], ["greet", "to", 1]],
				"t": ["把本事传下去", "Pass on the trade", "Turunkan kepandaian"],
				"keep": {"tag": ["teacher"], "drop": ["busy"], "fx": "to:apprentice", "bond": 2, "say": ["{to}学得有模有样。", "{to} has the way of it already.", "{to} sudah pandai meniru gayanya."]},
				"fail": {"tag": ["busy"], "fx": "to:left", "say": ["{me}总说改天，改天一直没来。", "With {me} it was always another day, and the day did not come.", "{me} selalu kata esok lusa, tetapi hari itu tak kunjung tiba."]}},
			{"id": "play", "days": 3, "do": [["greet", "to", 3]],
				"t": ["陪孩子玩，童年很短", "Play with them: childhood is short", "Bermain bersama: zaman kanak-kanak singkat"],
				"keep": {"tag": ["doting"], "drop": ["busy"], "fx": "to:loved", "bond": 3, "say": ["{to}笑得停不下来。", "{to} could not stop laughing.", "{to} ketawa tak henti-henti."]},
				"fail": {"tag": ["busy"], "fx": "to:left", "bond": -1, "say": ["{to}在门口等了很久。", "{to} waited a long while at the door.", "{to} lama menunggu di muka pintu."]}},
		]},
	{"id": "a_elder", "stage": ["youth", "wed", "parent"], "to": "old", "again": 12,
		"t": ["家里的老人", "The old one at home", "Orang tua di rumah"],
		"d": ["{to}近来话少了，常常一个人坐在门口。", "{to} says less these days, and sits alone by the door.", "{to} makin pendiam, selalu duduk seorang diri di muka pintu."],
		"opts": [
			{"id": "sit", "days": 3, "do": [["greet", "to", 2], ["sit", "", 1]],
				"t": ["每天陪着坐一会儿", "Sit with them a while each day", "Duduk menemani setiap hari"],
				"keep": {"tag": ["filial"], "drop": ["absent"], "fx": "to:cherished", "bond": 2, "say": ["{to}又讲起了从前的事。", "{to} has begun telling the old stories again.", "{to} mula bercerita kisah lama semula."]},
				"fail": {"tag": ["absent"], "fx": "to:lonely", "say": ["{me}总是太忙。门口的凳子上还是一个人。", "{me} is always too busy. The stool by the door still seats one.", "{me} sentiasa sibuk. Bangku di muka pintu masih diduduki seorang."]}},
			{"id": "work", "days": 3, "do": [["work", "any", 40]],
				"t": ["多干活，让老人吃得好些", "Work more, so they eat well", "Kerja lebih supaya dia makan sedap"],
				"keep": {"tag": ["provider"], "drop": ["weary"], "say": ["{to}碗里多了一块鱼。", "There is a piece of fish more in {to}'s bowl.", "Ada lebih sepotong ikan di dalam pinggan {to}."]},
				"fail": {"tag": ["weary"], "say": ["{me}想得多，做得少。", "{me} meant to, and did not.", "{me} berniat, tetapi tidak berbuat."]}},
		]},
	{"id": "e_tale", "stage": ["elder"], "again": 6,
		"t": ["孩子们围过来了", "The children gather round", "Kanak-kanak berkerumun"],
		"d": ["“讲个故事吧！”", "“Tell us a story!”", "“Ceritalah satu kisah!”"],
		"opts": [
			{"id": "tell", "days": 2, "if": "u:kid", "do": [["greet", "kid", 2], ["sit", "", 1]],
				"t": ["坐下来，慢慢讲", "Sit down and tell it properly", "Duduk dan bercerita"],
				"keep": {"tag": ["teller"], "drop": ["silent"], "fx": "card", "say": ["孩子们听得入了神。{me}的故事传下去了。", "The children hung on every word. {me}'s story has been handed on.", "Kanak-kanak terpaku mendengar. Cerita {me} sudah diwariskan."]},
				"fail": {"tag": ["silent"], "say": ["{me}的故事，留在了肚子里。", "{me}'s story stayed untold.", "Cerita {me} tinggal tidak diceritakan."]}},
			{"id": "rest", "do": [],
				"t": ["今天累了", "Too tired today", "Penat hari ini"],
				"keep": {"tag": ["tired"], "say": ["孩子们跑去玩了。", "The children ran off to play.", "Kanak-kanak pun lari bermain."]}},
		]},
	{"id": "e_peace", "stage": ["elder"], "to": "friend", "need": ["heartsore|unreliable|cold|distant|absent|busy|aloof|proud"],
		"t": ["一件放不下的事", "Something left unsaid", "Sesuatu yang belum terluah"],
		"d": ["这么多年了，有句话一直没对{to}说。", "After all these years, there is a thing still not said to {to}.", "Sudah bertahun-tahun, ada satu perkara belum dikatakan kepada {to}."],
		"opts": [
			{"id": "say", "days": 3, "do": [["greet", "to", 2]],
				"t": ["去把话说了", "Go and say it", "Pergi luahkan"],
				"keep": {"tag": ["at_peace"], "drop": ["sore", "regret"], "bond": 3, "say": ["{me}和{to}坐了很久。心里轻了。", "{me} and {to} sat a long time. The heart is lighter.", "{me} dan {to} duduk lama. Hati terasa ringan."]},
				"fail": {"tag": ["regret"], "say": ["{me}走到门口，又转身回来了。", "{me} got as far as the door, and turned back.", "{me} sampai di muka pintu, lalu berpatah balik."]}},
			{"id": "leave", "do": [],
				"t": ["算了，都过去了", "Let it lie", "Biarlah, sudah berlalu"],
				"keep": {"tag": ["regret"], "say": ["有些话，{me}就带着走了。", "Some words {me} will carry to the end.", "Ada kata-kata yang {me} bawa hingga ke hujung."]}},
		]},
	{"id": "e_gift", "stage": ["elder"], "to": "young",
		"t": ["一件旧东西", "An old keepsake", "Sebuah barang pusaka"],
		"d": ["用了一辈子的东西，该交给谁？", "The thing used for a lifetime: whose shall it be now?", "Barang yang dipakai seumur hidup: kepada siapa hendak diserahkan?"],
		"opts": [
			{"id": "give", "days": 3, "do": [["greet", "to", 2]],
				"t": ["交给{to}", "Give it to {to}", "Serahkan kepada {to}"],
				"keep": {"tag": ["giver"], "fx": "to:heir", "bond": 2, "say": ["{to}双手接了过去。", "{to} took it in both hands.", "{to} menyambutnya dengan dua belah tangan."]},
				"fail": {"tag": ["keeper"], "say": ["{me}还是把它放回了箱底。", "{me} put it back at the bottom of the chest.", "{me} menyimpannya semula di dasar peti."]}},
			{"id": "keep", "do": [],
				"t": ["再留些日子", "Keep it a while yet", "Simpan dahulu"],
				"keep": {"tag": ["keeper"], "say": ["{me}还舍不得。", "{me} is not ready to part with it.", "{me} masih sayang hendak melepaskannya."]}},
		]},
]

var g: Game
var lives := {}              # a person's number (as text, as a save keeps it) -> their life, see life()
var _cool := {}              # "who:what" -> the clock time before which it does not count again
var _watch := 0.0
var _told := -9              # the day a crossroads was last pointed out

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	lives = {}
	_cool = {}
	_told = -9

func save() -> Dictionary:
	return {"lives": lives}

func load_from(d: Dictionary) -> void:
	clear()
	var l = d.get("lives", {})
	if typeof(l) != TYPE_DICTIONARY:
		return
	for k: String in l:
		var e = l[k]
		if typeof(e) != TYPE_DICTIONARY or not k.is_valid_int():
			continue
		var x: Dictionary = _blank(0)
		for t: String in (e.get("tags", {}) as Dictionary):
			x["tags"][t] = int(e["tags"][t])
		for p: String in (e.get("bonds", {}) as Dictionary):
			x["bonds"][p] = int(e["bonds"][p])
		for s: String in (e.get("seen", {}) as Dictionary):
			x["seen"][s] = int(e["seen"][s])
		for p in e.get("path", []):
			if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 5 and not choice(str(p[1])).is_empty():
				(x["path"] as Array).append([int(p[0]), str(p[1]), str(p[2]), int(p[3]), str(p[4])])
		x["rest"] = int(e.get("rest", 0))
		x["vow"] = int(e.get("vow", 0))
		x["me"] = bool(e.get("me", false))
		var last = e.get("last", [])
		if typeof(last) == TYPE_ARRAY and (last as Array).size() >= 2:
			x["last"] = [int(last[0]), int(last[1])]
		var n = e.get("now", {})
		if typeof(n) == TYPE_DICTIONARY and not (n as Dictionary).is_empty():
			var c := choice(str(n.get("id", "")))
			var o := option(c, str(n.get("opt", "")))
			if not c.is_empty() and (str(n.get("opt", "")) == "" or not o.is_empty()):
				var nw := {"id": str(n["id"]), "opt": str(n.get("opt", "")), "day": int(n.get("day", 0)), "to": int(n.get("to", 0)), "tok": str(n.get("tok", "")),
					"from": int(n.get("from", 0)), "till": int(n.get("till", 0)), "fate": bool(n.get("fate", false)), "n": [], "need": []}
				var have: Array = n.get("n", []) if typeof(n.get("n")) == TYPE_ARRAY else []
				var need: Array = n.get("need", []) if typeof(n.get("need")) == TYPE_ARRAY else []
				var tasks: Array = o.get("do", [])
				for k2 in tasks.size():
					(nw["need"] as Array).append(int(need[k2]) if k2 < need.size() else int(tasks[k2][2]))
					(nw["n"] as Array).append(float(have[k2]) if k2 < have.size() else 0.0)
				x["now"] = nw
		lives[k] = x

# ---------- a life ----------

func _blank(day: int) -> Dictionary:
	return {"tags": {}, "bonds": {}, "path": [], "seen": {}, "now": {}, "rest": day, "vow": 0, "me": false, "last": []}

func knows(u: Agents.Unit) -> bool:
	return u != null and u.pid > 0 and (u.role == "villager" or u.role == "kin")

## Somebody's life so far: {"tags": mark -> the day it came, "bonds": person -> warmth, "path": [[day, crossroads, way,
## kept, the other], ...], "seen": crossroads -> day, "now": what is in hand, "rest": no new crossroads before that day,
## "vow": whom they are promised to, "me": the player has walked as them, "last": [day, kept] of the last thing settled}.
func life(u: Agents.Unit) -> Dictionary:
	var k := str(u.pid)
	if not lives.has(k):
		var l := _blank(g.day + 1 + u.pid % 3)
		if u.age == 2 and u.pid % 3 != 0:   # the old have a past: most carry something they never put right
			l["tags"][SORE[u.pid % SORE.size()]] = 0
		lives[k] = l
	return lives[k]

## What is in hand: {} nothing; "opt" == "": at a crossroads; else a promise being kept.
func now(u: Agents.Unit) -> Dictionary:
	if not knows(u) or not lives.has(str(u.pid)):
		return {}
	return lives[str(u.pid)]["now"]

## Whom the thing they have in hand is about, if they are still here.
func other(u: Agents.Unit) -> Agents.Unit:
	return g.agents.by_pid(int(now(u).get("to", 0)))

func at_cross(u: Agents.Unit) -> bool:
	var nw := now(u)
	return not nw.is_empty() and str(nw["opt"]) == ""

func stage(u: Agents.Unit) -> String:
	if u.age == 0:
		return "child"
	if u.age == 2:
		return "elder"
	if u.wed <= 0:
		return "youth"
	return "parent" if _target(u, "child") != null else "wed"

static func choice(id: String) -> Dictionary:
	for c: Dictionary in CHOICES:
		if c["id"] == id:
			return c
	return {}

static func option(c: Dictionary, id: String) -> Dictionary:
	for o: Dictionary in c.get("opts", []):
		if o["id"] == id:
			return o
	return {}

static func _has(tags: Dictionary, pat: String) -> bool:
	if pat.ends_with("*"):
		var head := pat.trim_suffix("*")
		for t: String in tags:
			if t.begins_with(head):
				return true
		return false
	return tags.has(pat)

## Do their marks answer a list of needs ("a|b" either, "!a" not, "a*" beginning so)?
static func _needs(tags: Dictionary, need: Array) -> bool:
	for e: String in need:
		var no := e.begins_with("!")
		var any := false
		for p: String in e.trim_prefix("!").split("|"):
			if _has(tags, p):
				any = true
		if any == no:
			return false
	return true

func _if(u: Agents.Unit, what: String) -> bool:
	if what == "":
		return true
	var arg := what.substr(2)
	match what.substr(0, 2):
		"b:":
			for id: String in GROUPS[arg]:
				if g.find(id) != null:
					return true
			return false
		"t:":
			return _has(life(u)["tags"], arg)
		"u:":
			if arg == "cat":
				for p in g.agents.kith.pets:
					if p.cat:
						return true
				return false
			for m in g.agents.kin:
				if m != u and not m.gone and m.age == (0 if arg == "kid" else 2):
					return true
			return false
	return true

## Whom a crossroads is about, for this person; null when there is nobody.
func _target(u: Agents.Unit, kind: String) -> Agents.Unit:
	var a := g.agents
	match kind:
		"spouse":
			return a.by_pid(u.wed)
		"child":
			if u.home != null:
				for m in a.kin:
					if m.age == 0 and m.home == u.home and not m.gone:
						return m
			for m in a.folk:
				if m.kid == u.pid and u.pid > 0 and not m.gone:
					return m
			return null
		"old":
			var best: Agents.Unit = null
			for m in a.kin:
				if m.age != 2 or m.gone or m == u:
					continue
				if u.home != null and m.home == u.home:
					return m
				if best == null and m.comm == u.comm:
					best = m
			return best
	# somebody among the villagers: the one they are warmest with, else whoever their number points at
	var bonds: Dictionary = life(u)["bonds"]
	var pick: Agents.Unit = null
	var most := -1e9
	for m in a.folk:
		if m == u or m.gone or m.pid <= 0 or m.pid == u.wed:
			continue
		match kind:
			"sweet":
				if m.comm != u.comm or m.fem == u.fem or m.wed > 0 or (lives.has(str(m.pid)) and int(lives[str(m.pid)]["vow"]) != 0):
					continue
			"young":
				if m.comm != u.comm or m.wed > 0:
					continue
		var sc := float(int(bonds.get(str(m.pid), 0))) * 10.0 + (3.0 if m.comm == u.comm else 0.0) + (2.0 if u.home != null and m.home == u.home else 0.0) \
			+ fposmod((m.pid * 37 + u.pid * 11) * 0.61803, 1.0)
		if sc > most:
			most = sc
			pick = m
	return pick

## The ways open to somebody at their crossroads.
func options(u: Agents.Unit) -> Array:
	var nw := now(u)
	if nw.is_empty():
		return []
	return _open(u, choice(str(nw["id"])))

func _open(u: Agents.Unit, c: Dictionary) -> Array:
	var out: Array = []
	for o: Dictionary in c.get("opts", []):
		if _if(u, str(o.get("if", ""))):
			out.append(o)
	return out

## Somebody comes to a crossroads: a given one (checks, and the story of a day), or whichever suits them now.
func offer(u: Agents.Unit, id := "") -> bool:
	if not knows(u):
		return false
	var l := life(u)
	if not (l["now"] as Dictionary).is_empty():
		return false
	var st := stage(u)
	var pool: Array = []
	for c: Dictionary in CHOICES:
		if id != "":
			if c["id"] != id:
				continue
		else:
			if not (c["stage"] as Array).has(st) or not _needs(l["tags"], c.get("need", [])) or not _if(u, str(c.get("if", ""))):
				continue
			if (l["seen"] as Dictionary).has(c["id"]) and (not c.has("again") or g.day - int(l["seen"][c["id"]]) < int(c["again"])):
				continue
		var to: Agents.Unit = null
		if str(c.get("to", "")) != "":
			to = _target(u, c["to"])
			if to == null:
				continue
		if _open(u, c).is_empty():
			continue
		pool.append([c, to])
	if pool.is_empty():
		return false
	var e: Array = pool[randi() % pool.size()]
	var c: Dictionary = e[0]
	var to: Agents.Unit = e[1]
	l["now"] = {"id": c["id"], "opt": "", "day": g.day, "to": to.pid if to != null else 0, "tok": Story.who(to) if to != null else "",
		"from": 0, "till": 0, "fate": false, "n": [], "need": []}
	l["seen"][c["id"]] = g.day
	return true

## How much of a thing is asked of this person: what they have been through makes some things easier, some harder.
func _amount(tags: Dictionary, task: Array) -> int:
	var n := float(task[2])
	match str(task[0]):
		"work", "watch":
			if tags.has("handy") or tags.has("apprentice") or tags.has("heir"):
				n *= 0.7
		"greet":
			if str(task[1]) == "to":
				if tags.has("shy") or tags.has("heartsore"):
					n += 1.0
				elif tags.has("friendly"):
					n = maxf(1.0, n - 1.0)
	return int(ceil(n))

## They take one of the ways. `mine`: the player chose, walking as them.
func choose(u: Agents.Unit, opt: String, mine := true) -> bool:
	var nw := now(u)
	if nw.is_empty() or str(nw["opt"]) != "":
		return false
	var c := choice(str(nw["id"]))
	var o := option(c, opt)
	if o.is_empty() or not _if(u, str(o.get("if", ""))):
		return false
	var l := life(u)
	nw["opt"] = opt
	nw["from"] = g.day
	nw["till"] = g.day + int(o.get("days", 2))
	var p := KEEPS + float(KEEPS_BY.get(Talk.trait_of(u), 0.0))
	nw["fate"] = randf() < p
	nw["n"] = []
	nw["need"] = []
	for t: Array in o.get("do", []):
		(nw["n"] as Array).append(0.0)
		(nw["need"] as Array).append(_amount(l["tags"], t))
	if mine:
		l["me"] = true
	if (nw["need"] as Array).is_empty():
		_settle(u, true)
	return true

func _done(nw: Dictionary) -> bool:
	for k in (nw["need"] as Array).size():
		if float(nw["n"][k]) < float(nw["need"][k]) - 0.001:
			return false
	return true

## Which trade's workplaces a task means: "own" is the trade they follow, or any work when they follow none.
func _group(tags: Dictionary, where: String) -> String:
	if where != "own":
		return where
	for grp: String in GROUPS:
		if tags.has("trade:" + grp):
			return grp
	return "any"

func _counts(u: Agents.Unit, key: String, secs: float) -> bool:
	var k := "%d:%s" % [u.pid, key]
	var t: float = g.agents.clock
	if t < float(_cool.get(k, -1.0)):
		return false
	_cool[k] = t + secs
	return true

## Something the player's villager has just done (Walk): a greeting, sitting down, a meal, a cat stroked, joining in,
## seconds of work lent at a place or spent watching it. It warms them to whoever it was done with, and counts toward
## the promise they are keeping.
func did(u: Agents.Unit, what: String, other = null, amount := 1.0) -> void:
	if not knows(u):
		return
	var l := life(u)
	var m: Agents.Unit = other as Agents.Unit if other is Agents.Unit else null
	if what == "greet" and m != null and knows(m) and _counts(u, "warm:%d" % m.pid, GREET_AGAIN * 2.0):
		_bond(u, m, 1)
	var nw: Dictionary = l["now"]
	if nw.is_empty() or str(nw["opt"]) == "":
		return
	var tasks: Array = option(choice(str(nw["id"])), str(nw["opt"])).get("do", [])
	var hit := false
	for k in tasks.size():
		var t: Array = tasks[k]
		if str(t[0]) != what or float(nw["n"][k]) >= float(nw["need"][k]):
			continue
		match what:
			"greet":
				if m == null:
					continue
				var whom := str(t[1])
				if (whom == "to" and m.pid != int(nw["to"])) or (whom == "kid" and m.age != 0) or (whom == "old" and m.age != 2) \
						or (whom == "other" and (m.pid == int(nw["to"]) or not knows(m))):
					continue
				if not _counts(u, "g%d:%d" % [k, m.pid], GREET_AGAIN):
					continue
			"work", "watch":
				var grp := _group(l["tags"], str(t[1]))
				if grp != "any" and (not (other is Game.Bld) or not (GROUPS[grp] as Array).has((other as Game.Bld).id)):
					continue
			_:
				if not _counts(u, what, 12.0):
					continue
		nw["n"][k] = minf(float(nw["need"][k]), float(nw["n"][k]) + amount)
		hit = true
	if hit:
		l["me"] = true
		if _done(nw):
			_settle(u, true)

## Every step while the player walks as somebody: a child standing by where people are at work is watching them.
func near(u: Agents.Unit, dt: float) -> void:
	_watch += dt
	if _watch < 0.5:
		return
	var secs := _watch
	_watch = 0.0
	var nw := now(u)
	if nw.is_empty() or str(nw["opt"]) == "":
		return
	var tasks: Array = option(choice(str(nw["id"])), str(nw["opt"])).get("do", [])
	for k in tasks.size():
		if str(tasks[k][0]) != "watch" or float(nw["n"][k]) >= float(nw["need"][k]):
			continue
		for b in g.blds:
			if b.active > 0 and Life.WORK.has(b.id) and D.B[b.id].has("out") and g.door(b).distance_to(u.pos) < WATCH_NEAR:
				did(u, "watch", b, secs)
				return

## They put down what they had taken on (the player says so, walking as them).
func drop(u: Agents.Unit) -> void:
	var nw := now(u)
	if nw.is_empty() or str(nw["opt"]) == "":
		return
	life(u)["me"] = true
	_settle(u, false)

## How warm somebody is with another (-5..20); whom they are promised to (0: nobody); and a step warmer. For Bonds.
func warmth(u: Agents.Unit, m: Agents.Unit) -> int:
	return int(lives[str(u.pid)]["bonds"].get(str(m.pid), 0)) if lives.has(str(u.pid)) else 0

func vow_of(u: Agents.Unit) -> int:
	return int(lives[str(u.pid)]["vow"]) if lives.has(str(u.pid)) else 0

func warm(u: Agents.Unit, m: Agents.Unit, n: int) -> void:
	if knows(u):
		_bond(u, m, n)

func _bond(u: Agents.Unit, m: Agents.Unit, n: int) -> void:
	if m == null or not knows(m) or m == u:
		return
	for e: Array in [[u, m], [m, u]]:
		var b: Dictionary = life(e[0])["bonds"]
		var k := str((e[1] as Agents.Unit).pid)
		b[k] = clampi(int(b.get(k, 0)) + n, -5, 20)

## What they took on has come to its end, kept or not: it marks them, and the other.
func _settle(u: Agents.Unit, kept: bool) -> void:
	var l := life(u)
	var nw: Dictionary = l["now"]
	var c := choice(str(nw["id"]))
	var o := option(c, str(nw["opt"]))
	var to: Agents.Unit = g.agents.by_pid(int(nw["to"]))
	if kept and str((o["keep"] as Dictionary).get("fx", "")) == "vow" and not _free(u, to):
		kept = false   # the other is spoken for meanwhile
	var out: Dictionary = o["keep"] if kept or not o.has("fail") else o["fail"]
	var tags: Dictionary = l["tags"]
	for t: String in out.get("drop", []):
		for s: String in (SORE if t == "sore" else [t]):
			tags.erase(s)
	for t: String in out.get("tag", []):
		tags[t] = g.day
	if out.has("bond"):
		_bond(u, to, int(out["bond"]))
		g.bonds.felt(u, to, int(out["bond"]))
	var fx := str(out.get("fx", ""))
	if fx == "vow":
		l["vow"] = to.pid
		var tl := life(to)
		tl["vow"] = u.pid
		tl["tags"]["vow"] = g.day
		if not g.story.quiet:
			g.story.note("hy_vow", [Story.who(u), Story.who(to)])
	elif fx == "card":
		var id := g.story._tale()
		if id != "":
			g.story.find(id, "tale_new")
	elif fx.begins_with("job:"):
		_to_trade(u, fx.substr(4))
	elif fx.begins_with("to:") and to != null and knows(to):
		var tt: Dictionary = life(to)["tags"]
		for s: String in {"loved": ["left"], "left": ["loved"], "cherished": ["lonely"], "lonely": ["cherished"]}.get(fx.substr(3), []):
			tt.erase(s)
		tt[fx.substr(3)] = g.day
	(l["path"] as Array).append([g.day, c["id"], o["id"], 1 if kept else 0, str(nw["tok"])])
	while (l["path"] as Array).size() > PATH_MAX:
		(l["path"] as Array).pop_front()
	l["now"] = {}
	l["rest"] = g.day + 2 + randi() % 3
	l["last"] = [g.day, 1 if kept else 0]
	var key := "kept" if kept else "broken"
	g.stats[key] = int(g.stats.get(key, 0)) + 1
	if (bool(l["me"]) or u.pin or u.led) and not g.story.quiet and not g.loading:   # the lives the player has a hand in are told
		var line := fill(tx(out["say"]), Story.who(u), str(nw["tok"]))
		if not tx(out["say"]).contains("{me}"):
			line = "%s · %s" % [g.agents.name_of(u), line]
		g.toast.emit(line, 2 if kept else 0)
		if is_instance_valid(u.node):
			g.floater.emit(u.node.position + Vector3(0, 0.8, 0), "", "heart" if kept else "sad")
			g.sound.emit("good" if kept else "error", u.node.position)

func _free(u: Agents.Unit, to: Agents.Unit) -> bool:
	return to != null and not to.gone and to.wed <= 0 and u.wed <= 0 and int(life(to)["vow"]) == 0 and int(life(u)["vow"]) == 0

# ---------- what comes of it ----------

func trade_of(u: Agents.Unit) -> String:
	if not knows(u) or not lives.has(str(u.pid)):
		return ""
	for grp: String in GROUPS:
		if (lives[str(u.pid)]["tags"] as Dictionary).has("trade:" + grp):
			return grp
	return ""

## Is that a workplace of the trade they chose? (Agents: an open place there goes to them first.)
func trade_fits(u: Agents.Unit, id: String) -> bool:
	var grp := trade_of(u)
	return grp != "" and (GROUPS[grp] as Array).has(id)

## Somebody who has made a trade their own goes to work at it: they change places with a worker there who has not.
func _to_trade(u: Agents.Unit, grp: String) -> void:
	var a := g.agents
	if u.role != "villager" or (u.work != null and (GROUPS[grp] as Array).has(u.work.id)):
		return
	for v in a.folk:
		if v == u or v.gone or v.work == null or v.ill > 0.0 or v.led or v.director != null or not (GROUPS[grp] as Array).has(v.work.id) or trade_fits(v, v.work.id):
			continue
		var vb := v.work
		var ub := u.work
		var own: String = D.B[vb.id].get("comm", "")
		if not D.may_work(u.comm, vb.id) or (own != "" and u.comm != own) or (not vb.pref.is_empty() and not vb.pref.has(u.comm)):
			continue
		if ub != null:
			var theirs: String = D.B[ub.id].get("comm", "")
			if not D.may_work(v.comm, ub.id) or (theirs != "" and v.comm != theirs) or (not ub.pref.is_empty() and not ub.pref.has(v.comm)):
				continue
		var led := u.led
		a._quit(v)
		if ub != null:
			a._quit(u)
		a._hire(u, vb)
		if ub != null:
			a._hire(v, ub)
		if led:   # the player still has them by the hand
			u.state = "led"
		g.recompute(false)
		return

## Two of a community who are promised to each other and both still free: [man, woman], or [].
func promised(c: String) -> Array:
	for u in g.agents.folk:
		if u.comm != c or u.gone or u.wed > 0 or not lives.has(str(u.pid)):
			continue
		var m: Agents.Unit = g.agents.by_pid(int(lives[str(u.pid)]["vow"]))
		if m != null and m.wed <= 0 and m.fem != u.fem and m.comm == c and lives.has(str(m.pid)) and int(lives[str(m.pid)]["vow"]) == u.pid:
			return [m, u] if u.fem else [u, m]
	return []

func vowed(u: Agents.Unit) -> bool:
	return knows(u) and lives.has(str(u.pid)) and int(lives[str(u.pid)]["vow"]) != 0

## Two people have married (Story): a promise between them is kept for good.
func wed(man: Agents.Unit, woman: Agents.Unit) -> void:
	for e: Array in [[man, woman], [woman, man]]:
		var u: Agents.Unit = e[0]
		if not knows(u):
			continue
		var l := life(u)
		if int(l["vow"]) == (e[1] as Agents.Unit).pid:
			l["tags"]["lovematch"] = g.day
		l["vow"] = 0
		(l["tags"] as Dictionary).erase("vow")
		_bond(u, e[1], 2)

# ---------- every dawn ----------

func new_day() -> void:
	var a := g.agents
	if a == null:
		return
	var alive := {}
	var fresh: Array = []
	for list: Array in [a.folk, a.kin]:
		for u: Agents.Unit in list:
			if u.gone or u.pid <= 0:
				continue
			alive[str(u.pid)] = true
			var l := life(u)
			if int(l["vow"]) != 0:   # a promise of marriage holds only while both are here and free
				var m := a.by_pid(int(l["vow"]))
				if m == null or u.wed > 0 or m.wed > 0:
					l["vow"] = 0
					(l["tags"] as Dictionary).erase("vow")
					if m == null and u.wed <= 0:
						l["tags"]["heartsore"] = g.day
			if not (l["now"] as Dictionary).is_empty():
				_advance(u, l)
			elif g.day >= int(l["rest"]) and u.ill <= 0.0 and randf() < OFTEN and offer(u):
				fresh.append(u)
	for k: String in lives.keys():
		if not alive.has(k):
			lives.erase(k)
	for k: String in _cool.keys():
		if float(_cool[k]) < a.clock:
			_cool.erase(k)
	_tell(fresh)

## A day has gone by for somebody with something in hand. Left to themselves, people choose on the day after they
## came to the crossroads, and those who will keep their word get on with it a little every day.
func _advance(u: Agents.Unit, l: Dictionary) -> void:
	var nw: Dictionary = l["now"]
	if int(nw["to"]) > 0 and g.agents.by_pid(int(nw["to"])) == null:   # the other has gone: the matter rests
		l["now"] = {}
		return
	if str(nw["opt"]) == "":
		if u.led:
			return
		var os := options(u)
		if os.is_empty():
			l["now"] = {}
			return
		choose(u, str((os[(u.pid * 31 + g.day * 7) % os.size()] as Dictionary)["id"]), false)
		return
	var span := maxi(1, int(nw["till"]) - int(nw["from"]))
	var share := clampf(float(g.day - int(nw["from"])) / span, 0.0, 1.0) * (1.0 if bool(nw["fate"]) else 0.5)
	for k in (nw["need"] as Array).size():
		nw["n"][k] = maxf(float(nw["n"][k]), floorf(float(nw["need"][k]) * share + 0.001))
	if _done(nw):
		_settle(u, true)
	elif g.day >= int(nw["till"]):
		_settle(u, false)

## One crossroads a day is pointed out: somebody the player has walked as or keeps as a favourite, before anybody else.
func _tell(fresh: Array) -> void:
	if fresh.is_empty() or g.story.quiet or g.loading or _told == g.day:
		return
	var pick: Agents.Unit = null
	for u: Agents.Unit in fresh:
		if u.pin or bool(life(u)["me"]):
			pick = u
			break
	if pick == null:
		if g.day - _told < 2:
			return
		pick = fresh[randi() % fresh.size()]
	_told = g.day
	g.spot.emit(L.t("hy_spot", [g.agents.name_of(pick), title(pick)]), 2, func() -> Vector3:
		return pick.node.position if not pick.gone and is_instance_valid(pick.node) and at_cross(pick) else Vector3.INF)

# ---------- in words ----------

static func tx(a) -> String:
	return str((a as Array)[L.lang])

func fill(s: String, me: String, to: String) -> String:
	return s.replace("{me}", g.story.word(me)).replace("{to}", g.story.word(to) if to != "" else "…")

func _fill(u: Agents.Unit, a) -> String:
	return fill(tx(a), Story.who(u), str(now(u).get("tok", "")))

## The crossroads they stand at, or the promise they are keeping: its name, what it is about, a way, and what a way asks.
func title(u: Agents.Unit) -> String:
	var nw := now(u)
	return _fill(u, choice(str(nw["id"]))["t"]) if not nw.is_empty() else ""

func about(u: Agents.Unit) -> String:
	var nw := now(u)
	return _fill(u, choice(str(nw["id"]))["d"]) if not nw.is_empty() else ""

func way(u: Agents.Unit, o: Dictionary = {}) -> String:
	var nw := now(u)
	if nw.is_empty():
		return ""
	if o.is_empty():
		o = option(choice(str(nw["id"])), str(nw["opt"]))
	return _fill(u, o["t"]) if not o.is_empty() else ""

func _task(u: Agents.Unit, t: Array) -> String:
	match str(t[0]):
		"work", "watch":
			return L.t("hy_do_" + str(t[0]), [L.t("hy_g_" + _group(life(u)["tags"], str(t[1])))])
		"greet":
			if str(t[1]) == "to":
				return L.t("hy_do_greet_to", [g.story.word(str(now(u).get("tok", "")))])
			return L.t("hy_do_greet_" + str(t[1]))
	return L.t("hy_do_" + str(t[0]))

## What a way asks, in a line: "Greet Aminah ×3 · Sit down somewhere · within 3 days" ("" when it asks nothing).
func asks(u: Agents.Unit, o: Dictionary) -> String:
	var parts: PackedStringArray = []
	var tags: Dictionary = life(u)["tags"]
	for t: Array in o.get("do", []):
		var n := _amount(tags, t)
		var s := _task(u, t)
		if str(t[0]) in ["work", "watch"]:
			s += " " + L.t("hy_secs", [n])
		elif n > 1:
			s += " ×%d" % n
		parts.append(s)
	if parts.is_empty():
		return ""
	parts.append(L.t("hy_within", [int(o.get("days", 2))]))
	return " · ".join(parts)

## The things still to do for the promise in hand: [[words, done so far, asked], ...].
func tasks(u: Agents.Unit) -> Array:
	var nw := now(u)
	var out: Array = []
	if nw.is_empty() or str(nw["opt"]) == "":
		return out
	var l: Array = option(choice(str(nw["id"])), str(nw["opt"])).get("do", [])
	for k in l.size():
		out.append([_task(u, l[k]), int(float(nw["n"][k])), int(nw["need"][k])])
	return out

func left(u: Agents.Unit) -> String:
	var d := int(now(u).get("till", 0)) - g.day
	return L.t("hy_today") if d <= 1 else L.t("hy_days", [d])

## For the card of somebody tapped: [picture, line] of what they have in hand, or [].
func thread(u: Agents.Unit) -> Array:
	var nw := now(u)
	if nw.is_empty():
		return []
	if str(nw["opt"]) == "":
		return ["quest", L.t("hy_cross_of", [title(u)])]
	return ["clock", "%s · %s" % [L.t("hy_vowed", [way(u)]), left(u)]]

## Changes whenever what the card shows of their life does.
func key(u: Agents.Unit) -> String:
	var nw := now(u)
	if nw.is_empty():
		return "-"
	var s := "%s/%s/%d" % [nw["id"], nw["opt"], int(nw["till"]) - g.day]
	for n in nw["n"]:
		s += ":%d" % int(float(n))
	return s

## The marks life has left on them, newest first, in words.
func marks(u: Agents.Unit, most := 5) -> PackedStringArray:
	var out: PackedStringArray = []
	if not knows(u) or not lives.has(str(u.pid)):
		return out
	var tags: Dictionary = lives[str(u.pid)]["tags"]
	var l: Array = tags.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return int(tags[x]) > int(tags[y]) or (int(tags[x]) == int(tags[y]) and x < y))
	for t: String in l:
		if out.size() < most:
			out.append(L.t("hy_t_" + t.replace(":", "_")))
	return out

## The road so far, newest first: [[kept, day, the way taken, what came of it], ...].
func road(u: Agents.Unit, most := 8) -> Array:
	var out: Array = []
	if not knows(u) or not lives.has(str(u.pid)):
		return out
	var p: Array = lives[str(u.pid)]["path"]
	var me := Story.who(u)
	for k in range(p.size() - 1, -1, -1):
		var e: Array = p[k]
		var o := option(choice(str(e[1])), str(e[2]))
		if o.is_empty() or out.size() >= most:
			continue
		var res: Dictionary = o["keep"] if int(e[3]) == 1 or not o.has("fail") else o["fail"]
		out.append([int(e[3]) == 1, int(e[0]), fill(tx(o["t"]), me, str(e[4])), fill(tx(res["say"]), me, str(e[4]))])
	return out

## The people they are warmest with, who are still here.
func close_to(u: Agents.Unit, most := 2) -> Array:
	var out: Array = []
	if not knows(u) or not lives.has(str(u.pid)):
		return out
	var b: Dictionary = lives[str(u.pid)]["bonds"]
	var l: Array = b.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return int(b[x]) > int(b[y]) or (int(b[x]) == int(b[y]) and x < y))
	for k: String in l:
		var m := g.agents.by_pid(int(k))
		if m != null and int(b[k]) >= 2 and out.size() < most:
			out.append(m)
	return out

## How the last thing settled sits with them, for a couple of days: [picture, language key, tone], or [].
func mood(u: Agents.Unit) -> Array:
	if not knows(u) or not lives.has(str(u.pid)):
		return []
	var last: Array = lives[str(u.pid)]["last"]
	if last.size() < 2 or g.day - int(last[0]) > 2:
		return []
	return ["smile", "mood_proud", "good"] if int(last[1]) == 1 else ["sad", "mood_weighed", ""]

## What is on their mind, as kinds of line for Talk to choose among.
func says(u: Agents.Unit) -> Array:
	if not knows(u) or not lives.has(str(u.pid)):
		return []
	var nw: Dictionary = lives[str(u.pid)]["now"]
	if not nw.is_empty():
		return ["hy_cross", "hy_cross"] if str(nw["opt"]) == "" else ["hy_vow", "hy_vow"]
	var m := mood(u)
	if m.is_empty():
		return []
	return ["hy_kept"] if str(m[1]) == "mood_proud" else ["hy_broken", "hy_broken"]
