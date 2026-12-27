class_name Parley
extends RefCounted
## A conversation between the player's villager and somebody else: what one can say, what they answer, how they speak of
## themselves, and how an errand is asked and thanked for. Words only: Meet shows them, Bonds counts. Each line is
## [中文, English, Bahasa Melayu], like the lines of talk.gd (which still supplies the small talk).

const TONES := ["kind", "joke", "ask"]
const TONE_ICON := {"kind": "smile", "joke": "fun", "ask": "chat"}

## The way somebody likes to be spoken to, by the kind of person they are.
const LIKED := {"cheerful": "joke", "quiet": "kind", "diligent": "ask", "chatty": "ask", "dreamy": "ask", "foodie": "joke", "devout": "kind", "playful": "joke"}

const LINES := {
	# ---- what the player's villager says ----
	"me_kind": [
		["今天辛苦了，记得歇一歇。", "You have been working hard. Do rest a little.", "Penat bekerja hari ini. Rehatlah sekejap."],
		["看到你真高兴。", "It is good to see you.", "Gembira berjumpa denganmu."],
		["有你在，甘榜就更好。", "The kampung is better for having you.", "Kampung ini lebih baik kerana ada kamu."],
	],
	"me_joke": [
		["我家的鸡比我还早起，还嫌我懒。", "My hen gets up before I do, and tells me I am lazy.", "Ayam saya bangun lebih awal, siap kata saya pemalas."],
		["水牛今天对我笑，我看是饿了。", "The buffalo smiled at me today. I think it was hungry.", "Kerbau senyum pada saya tadi. Lapar agaknya."],
		["我昨天钓到一条鱼，这么——大！好吧，这么小。", "I caught a fish yesterday, this big! All right, this small.", "Semalam saya dapat ikan, besar ni! Yalah, kecil ni."],
	],
	"me_ask": [
		["最近有什么新鲜事？", "What is new with you?", "Apa khabar baru sekarang?"],
		["你今天在想什么？", "What is on your mind today?", "Apa yang difikirkan hari ini?"],
		["说来听听，我有空。", "Tell me all about it. I have time.", "Ceritalah, saya ada masa."],
	],
	# ---- what they answer ----
	"kind_liked": [
		["听你这么说，心里暖暖的。", "That warms my heart.", "Sejuk hati saya mendengarnya."],
		["谢谢你。你总是记得别人。", "Thank you. You always think of others.", "Terima kasih. Kamu selalu ingat orang lain."],
	],
	"kind_plain": [
		["哎呀，别客气。", "Oh, don't mention it.", "Alah, tak usah segan-segan."],
		["你也是，保重啊。", "And you, take care of yourself.", "Kamu pun sama, jaga diri."],
	],
	"joke_liked": [
		["哈哈哈！肚子都笑痛了！", "Ha ha ha! My sides hurt!", "Hahaha! Sakit perut saya ketawa!"],
		["你真会说笑！我要讲给家里人听。", "You are a funny one! I must tell them that at home.", "Pandai betul berjenaka! Nanti saya ceritakan di rumah."],
	],
	"joke_plain": [
		["……哦，是笑话啊。", "…Oh. That was a joke.", "…Oh. Berjenaka rupanya."],
		["呵呵，你呀。", "Heh. You and your jokes.", "Hehe, kamu ni."],
	],
	"ask_liked": [
		["你肯听，真好！", "How nice that you want to know!", "Seronoknya ada yang sudi dengar!"],
		["正想找人说说呢。", "I was just hoping somebody would ask.", "Memang saya nak cari orang berbual."],
	],
	"ask_plain": [
		["也没什么特别的。", "Nothing much, really.", "Tak ada apa-apa sangat."],
		["还是老样子。", "Same as ever.", "Macam biasa sahaja."],
	],
	# ---- how they say hello, by how well one knows them (%s: the name of the player's villager) ----
	"hello0": [
		["我们好像还没好好说过话。", "I don't think we have ever really talked.", "Rasanya kita belum pernah berbual betul-betul."],
		["你好。你住在这附近吗？", "Hello. Do you live nearby?", "Helo. Tinggal dekat-dekat sini?"],
	],
	"hello1": [
		["啊，是%s！", "Ah, it's %s!", "Oh, %s rupanya!"],
		["%s，又见面了。", "%s, we meet again.", "%s, jumpa lagi kita."],
	],
	"hello2": [
		["%s！来，陪我聊聊。", "%s! Come, talk with me.", "%s! Mari, berbual dengan saya."],
		["正想着你呢，%s。", "I was just thinking of you, %s.", "Baru teringat akan kamu, %s."],
	],
	"hello3": [
		["%s，我的好朋友！", "%s, my good friend!", "%s, sahabat baik saya!"],
		["看到你，一天都开心，%s。", "Seeing you makes my day, %s.", "Jumpa kamu, gembira saya sehari, %s."],
	],
	"hello4": [
		["%s！我们就像一家人。", "%s! You are like family to me.", "%s! Kita dah macam keluarga."],
		["家里的门永远为你开着，%s。", "Our door is always open to you, %s.", "Pintu rumah kami sentiasa terbuka untukmu, %s."],
	],
	"shy": [
		["我们才刚认识呢，下次再说吧。", "We have only just met. Another time, perhaps.", "Kita baru kenal. Lain kali sahajalah."],
	],
	"work": [   # for a building nobody has written lines for (%s: its name)
		["在%s做事，每天都有新鲜事。", "There is something new every day at the %s.", "Bekerja di %s, setiap hari ada sahaja hal baru."],
		["%s离不开人，不过我喜欢。", "The %s keeps me busy, but I like it.", "%s sentiasa sibuk, tetapi saya suka."],
	],
	"no_errand": [
		["今天没什么事，谢谢你问。", "Nothing today, but thank you for asking.", "Hari ini tak ada apa-apa, terima kasih bertanya."],
	],
	"busy_errand": [
		["你手上不是还有别人的事吗？先忙完吧。", "Haven't you an errand in hand already? See to that first.", "Bukankah kamu sedang menolong orang lain? Selesaikan dulu."],
	],
	"gift_liked": [
		["哇，我最喜欢这个！你怎么知道的？", "Oh, my favourite! How did you know?", "Wah, ini kegemaran saya! Macam mana kamu tahu?"],
	],
	"gift_plain": [
		["给我的？你太客气了。", "For me? You shouldn't have.", "Untuk saya? Susah-susah sahaja."],
		["谢谢，今晚就用得上。", "Thank you, I can use it this very evening.", "Terima kasih, malam ini juga boleh guna."],
	],
	"favour": [
		["对了，这个给你带回去，大家分着用。", "And here, take this with you, to share with everyone.", "Oh ya, bawalah ini balik, kongsi dengan semua."],
	],
	"no_tale": [
		["今天的故事讲完啦，明天再来。", "That is all the stories for today. Come again tomorrow.", "Habis dah cerita hari ini. Datang lagi esok."],
	],
	"thanks": [
		["太好了，帮了我大忙！", "Wonderful, you have been a great help!", "Bagusnya, besar sungguh pertolonganmu!"],
		["麻烦你跑一趟，真谢谢你。", "Thank you for going all that way.", "Terima kasih, bersusah payah ke sana ke mari."],
	],
	"thanks_look": [   # %s: the building
		["%s一切都好？那我就放心了。", "All is well at the %s? Then my mind is at rest.", "%s semuanya baik? Lega hati saya."],
	],
	"thanks_carry": [   # %s: who sent it
		["是%s叫你送来的？真有心。", "From %s? How thoughtful.", "Daripada %s? Baik sungguh hatinya."],
	],
	"yes": [
		["太谢谢你了！不用急。", "Thank you so much! There is no hurry.", "Terima kasih banyak! Tak perlu tergesa-gesa."],
	],
	"bye": [
		["慢走，有空再来。", "Go well. Come again.", "Jalan elok-elok. Datang lagi."],
	],
	# ---- errands: how they are asked ----
	"ask_carry": [   # what, whom
		["可以帮我把%s带给%s吗？", "Could you take %s to %s for me?", "Boleh tolong hantar %s kepada %s?"],
	],
	"ask_look": [   # building
		["可以帮我去%s看看吗？回来告诉我那边怎样。", "Could you look in at the %s for me, and tell me how things are?", "Boleh tolong jenguk %s? Nanti beritahu saya keadaan di sana."],
	],
	"ask_fetch": [   # n, good, building
		["可以帮我拿点东西吗？%d 份%s，%s那边有。", "Could you fetch something for me? %d × %s, from the %s.", "Boleh tolong ambilkan barang? %d × %s, dari %s."],
	],
	# ---- about themselves ----
	"self_founder": [["我是第一批来到这里的人。那时候只有一座王宫和几间屋子。", "I came with the very first families. There was only the palace then, and a few houses.", "Saya datang bersama keluarga pertama. Masa itu ada istana dan beberapa rumah sahaja."]],
	"self_born": [["我就是在这个甘榜出生的。", "I was born right here in this kampung.", "Saya memang lahir di kampung ini."]],
	"self_since": [["我是第%d天搬来的，住下来就不想走了。", "I came on day %d, and have never wanted to leave.", "Saya sampai pada hari ke-%d, dan tak mahu pergi lagi."]],
	"self_old": [["我在这里住了好久，都记不清是哪一天来的了。", "I have lived here so long that I forget when I came.", "Dah lama saya di sini, lupa bila sampai."]],
	"self_child": [["我住在这里！我长大要做很多很多事。", "I live here! I am going to do ever so many things when I grow up.", "Saya tinggal di sini! Dah besar nanti saya nak buat macam-macam."]],
	"self_elder": [["我老了，看着你们年轻人忙，我就高兴。", "I am old now. It makes me glad to watch you young ones at work.", "Saya dah tua. Seronok tengok orang muda bekerja."]],
	"self_wed": [["家里有%s，日子就有滋味。", "With %s at home, life is good.", "Ada %s di rumah, hidup pun bermakna."]],
	"self_likes": [["老实说，我最喜欢人家送我%s。", "If I am honest, nothing pleases me like a present of %s.", "Terus terang, saya paling suka kalau dihadiahkan %s."]],
}

static func tone_of(u: Agents.Unit) -> String:
	if u.age == 0:
		return "joke"
	if u.age == 2:
		return "ask"
	return LIKED[Talk.trait_of(u)]

static func pick(tag: String, args: Array = [], salt := -1) -> String:
	var l: Array = LINES[tag]
	var s: String = (l[randi() % l.size() if salt < 0 else salt % l.size()] as Array)[L.lang]
	return s if args.is_empty() else s % args

static func hello(g: Game, u: Agents.Unit) -> String:
	var b := g.bonds
	var m := b.my_unit()
	if m == null or not b.can_know(u):
		return Talk.line(g, u, randi() % 1000)
	var l := b.level(u)
	return Talk.hail(u) + " " + pick("hello%d" % l, [] if l == 0 else [g.agents.name_of(m)])

static func answer(g: Game, u: Agents.Unit, tone: String, liked: bool) -> String:
	var s := pick("%s_%s" % [tone, "liked" if liked else "plain"])
	return s if tone != "ask" else s + " " + Talk.line(g, u, randi() % 1000)

## About their work: in the words written for the place, or, where nobody has written any yet, in general ones.
static func work(u: Agents.Unit) -> String:
	var k := "job_" + u.work.id
	if Talk.LINES.has(k):
		var l: Array = Talk.LINES[k]
		return (l[randi() % l.size()] as Array)[L.lang]
	return pick("work", [L.t("b_" + u.work.id)])

static func self_(g: Game, u: Agents.Unit) -> String:
	var out: PackedStringArray = []
	if u.role == "kin":
		out.append(pick("self_child" if u.age == 0 else "self_elder"))
	elif u.kid != 0:
		out.append(pick("self_born"))
	elif u.since == 0:
		out.append(pick("self_founder"))
	elif u.since > 0:
		out.append(pick("self_since", [u.since]))
	else:
		out.append(pick("self_old"))
	var mate := g.agents.by_pid(u.wed)
	if mate != null:
		out.append(pick("self_wed", [g.agents.name_of(mate)]))
	if g.bonds.level(u) >= 2:
		out.append(pick("self_likes", [L.t(Bonds.likes(u))]))
	return " ".join(out)

static func thing(k: int) -> String:
	return L.t("thing%d" % k)

## An errand as it is asked for.
static func request(g: Game, e: Dictionary) -> String:
	match e["kind"]:
		"carry":
			return pick("ask_carry", [thing(int(e["gift"])), g.agents.name_of(g.agents.by_pid(int(e["to"])))])
		"look":
			return pick("ask_look", [L.t("b_" + str(e["b"]))])
	return pick("ask_fetch", [int(e["n"]), L.t(str(e["r"])), L.t("b_" + str(e["b"]))])

## What to do next about the errand in hand, in a few words.
static func todo(g: Game) -> String:
	var e := g.bonds.errand
	if e.is_empty():
		return ""
	var u := g.bonds.goal_person()
	if e["kind"] == "carry":
		return L.t("err_carry", [thing(int(e["gift"])), g.agents.name_of(u) if u != null else "…"])
	if int(e["step"]) == 1:
		return L.t("err_back" if e["kind"] == "look" else "err_bring", ([] if e["kind"] == "look" else [L.t(str(e["r"]))]) + [g.agents.name_of(u) if u != null else "…"])
	var who := g.agents.by_pid(int(e["from"]))
	if e["kind"] == "look":
		return L.t("err_look", [L.t("b_" + str(e["b"])), g.agents.name_of(who) if who != null else "…"])
	return L.t("err_fetch", [int(e["n"]), L.t(str(e["r"])), L.t("b_" + str(e["b"]))])

static func thanks(g: Game, e: Dictionary) -> String:
	match e["kind"]:
		"carry":
			var from := g.agents.by_pid(int(e["from"]))
			if from != null:
				return pick("thanks_carry", [g.agents.name_of(from)])
		"look":
			return pick("thanks_look", [L.t("b_" + str(e["b"]))]) + " " + pick("thanks")
	return pick("thanks")
