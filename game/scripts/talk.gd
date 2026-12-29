class_name Talk
extends RefCounted
## What villagers say, who they are and how they feel. Data and a chooser only: Walk shows the words on the card of whoever
## is being watched, Bubbles shows them over the heads of people chatting close to the camera.
##
## Every line is [中文, English, Bahasa Melayu]. Lines are everyday small talk: about the work in hand, the weather, the
## season of the winds, a feast, a wedding, a ship in port. Nothing here quotes scripture or speaks for a faith.
## For a native reader of each community to go over, like the names in life.gd.

const TRAITS := ["cheerful", "quiet", "diligent", "chatty", "dreamy", "foodie", "devout", "playful"]

## How people of each community hail one another in passing, in their own tongue whatever language the game is in.
const HAIL := {
	"melayu": ["Apa khabar?", "Apa khabar?", "Apa khabar?"],
	"cina": ["食饱未？", "Chiak pa bue?", "Chiak pa bue?"],
	"india": ["Vanakkam!", "Vanakkam!", "Vanakkam!"],
	"kadazan": ["Kopivosian!", "Kopivosian!", "Kopivosian!"],
	"iban": ["Nama berita?", "Nama berita?", "Nama berita?"],
}

const LINES := {
	"hy_cross": [
		["有件事，我还没拿定主意。", "There's a thing I haven't made up my mind about.", "Ada satu perkara, saya belum buat keputusan."],
		["走哪条路好呢……", "Which way to take, I wonder…", "Jalan mana satu, ya…"],
	],
	"hy_vow": [
		["答应过的事，得去做。", "I gave my word. I must see to it.", "Saya sudah berjanji. Mesti ditunaikan."],
		["心里记着一件事呢。", "I've a thing on my mind to do.", "Ada satu perkara yang perlu saya buat."],
	],
	"hy_kept": [
		["说到做到，心里踏实。", "I did what I said I would. It sits well.", "Janji ditepati, hati pun lapang."],
	],
	"hy_grief": [
		["屋里静了好多。", "The house is so quiet now.", "Sunyi benar rumah sekarang."],
		["我还是会不自觉地等那个人回来。", "I still catch myself waiting for them to come home.", "Saya masih ternanti-nanti dia pulang."],
	],
	"hy_broken": [
		["有件事没做成，心里总惦记着。", "There's a thing I left undone. It nags at me.", "Ada perkara tak tertunai. Terkilan rasanya."],
		["唉，当初要是……", "Ah, if only I had…", "Ah, kalaulah dulu saya…"],
	],
	"gen": [
		["今天天气真好。", "Lovely day today.", "Cantik cuaca hari ini."],
		["听说又有新人家搬来了。", "I hear another family has moved in.", "Dengarnya ada keluarga baru sampai."],
		["甘榜越来越热闹了。", "The kampung gets livelier every day.", "Kampung kita makin meriah."],
		["吃饱了没有？", "Have you eaten yet?", "Sudah makan?"],
		["等一下去井边坐坐。", "I'll sit by the well for a while later.", "Nanti saya duduk-duduk di tepi perigi."],
		["日子一天一天，过得真快。", "How the days fly by.", "Cepat betul masa berlalu."],
	],
	"rain": [
		["下雨了，稻子可高兴了。", "Rain! The paddy will be glad of it.", "Hujan! Padi pun suka."],
		["又下雨，衣服还没收呢！", "Raining again, and the washing's still out!", "Hujan lagi, kain belum diangkat!"],
		["听着雨声，最好睡。", "Nothing like rain for a good nap.", "Hujan begini sedap tidur."],
		["快，到屋檐下躲一躲！", "Quick, under the eaves!", "Cepat, berteduh di bawah cucur atap!"],
	],
	"morning": [
		["早啊！", "Good morning!", "Selamat pagi!"],
		["鸡一叫，我就起来了。", "The cockerel had me up at first light.", "Ayam berkokok, saya pun bangun."],
		["趁凉快，早点干活。", "Best get to work while it's cool.", "Elok mula kerja waktu masih sejuk."],
	],
	"evening": [
		["收工了，去吃点东西。", "Work's done. Time for a bite.", "Kerja dah habis. Jom makan."],
		["傍晚的风最舒服。", "The evening breeze is the best part of the day.", "Angin petang paling nyaman."],
		["今晚去哪儿坐坐？", "Where shall we sit this evening?", "Malam ni nak duduk di mana?"],
		["吃过饭，到水边走走吧。", "After we've eaten, let's walk by the water.", "Lepas makan, jom jalan di tepi air."],
		["今晚没有云，星星一定多。", "No cloud tonight. There'll be plenty of stars.", "Malam ni tak berawan. Mesti banyak bintang."],
	],
	"night": [
		["该回家睡了。", "Time I was home in bed.", "Dah masa balik tidur."],
		["萤火虫出来了。", "The fireflies are out.", "Kelip-kelip dah keluar."],
		["听，更夫敲梆子了，平安无事。", "Hear the watchman's clapper? All's well.", "Dengar kentung tu? Semuanya selamat."],
		["月亮这么好，再坐一会儿。", "The moon's too good to go in yet.", "Bulan cantik sangat, duduk sekejap lagi."],
		["火把一亮，鱼就游过来了。", "Light the torch and the fish come to you.", "Nyalakan suluh, ikan pun datang."],
	],
	"ill": [
		["头有点晕，歇一歇就好。", "A bit dizzy. I'll be fine after a rest.", "Pening sikit. Rehat sekejap, baiklah."],
		["希望快点好起来。", "I hope I'm back on my feet soon.", "Harap cepat sembuh."],
	],
	"hungry": [
		["肚子咕咕叫……", "My stomach's growling…", "Perut dah berkeroncong…"],
		["仓里的米快见底了。", "The rice store is nearly bare.", "Beras di gudang dah nak habis."],
	],
	"homeless": [
		["什么时候才有自己的屋子啊。", "When will I have a roof of my own?", "Bilalah nak ada rumah sendiri."],
		["今晚又要在王宫前过夜了。", "Sleeping out by the palace again tonight.", "Malam ni tidur depan istana lagi."],
	],
	"fest": [
		["今天是%s！", "It's %s today!", "Hari ini %s!"],
		["%s一年才一次呢。", "%s comes but once a year.", "%s setahun sekali sahaja."],
		["今晚会堂有热闹看。", "There'll be something to see at the hall tonight.", "Malam ni ada persembahan di balai."],
	],
	"eve": [
		["明天就是%s了。", "%s is tomorrow.", "Esok %s."],
		["得为%s准备准备。", "Must get things ready for %s.", "Kena buat persiapan untuk %s."],
	],
	# the day's story or show (Threads.topic)
	"th_durian": [
		["昨晚那场雨，榴梿掉了一地！", "That rain last night brought the durians down!", "Hujan malam tadi, durian gugur merata!"],
		["来，吃一瓣，别客气。", "Come, have a piece, don't be shy.", "Mari, rasa seulas, jangan segan."],
	],
	"th_syukur": [
		["幸好大家来得快，火才没烧大。", "Thank goodness everyone came so fast.", "Mujur semua cepat datang, api tak sempat marak."],
		["邻居有难，哪有不帮的。", "A neighbour in trouble, of course we came.", "Jiran susah, mestilah kita tolong."],
	],
	"th_nakhoda": [
		["船长亲自来贺喜呢！", "The captain himself came to the wedding!", "Nakhoda sendiri datang meraikan pengantin!"],
		["那箱子里装的是什么宝贝？", "What do you suppose is in that chest?", "Agaknya apa isi peti itu?"],
	],
	"th_pelaut": [
		["船上的人也来看舞狮了。", "The sailors have come to see the lions too.", "Anak kapal pun datang menonton tarian singa."],
		["离家那么远，一定很想家吧。", "So far from home; they must miss it.", "Jauh dari kampung halaman, tentu rindu."],
	],
	"th_lakon": [
		["孩子们把早上的故事演出来了。", "The children are acting out this morning's tale.", "Budak-budak melakonkan cerita pagi tadi."],
		["小时候我们也这样玩。", "We played just the same when we were small.", "Masa kecil dulu, kita pun main begini."],
	],
	"th_pikat": [
		["看见了吗？河边坐着的那两个。", "Did you see those two down by the river?", "Nampak tak dua orang di tepi sungai tu?"],
		["快办喜事了吧。", "There'll be a wedding soon, mark my words.", "Tak lama lagi makan nasi minyaklah kita."],
	],
	"th_wayang": [
		["今晚有皮影戏，早点去占位子。", "Shadow play tonight; come early for a good spot.", "Malam ni ada wayang kulit, datang awal cari tempat."],
		["师傅一个人，配得出十个人的声音。", "One dalang, and he does ten voices.", "Tok dalang seorang, sepuluh suara dibawanya."],
	],
	"th_lipur": [
		["船上来了个说书人。", "A teller of tales came in on the ship.", "Ada penglipur lara turun dari kapal."],
		["他的故事，三个晚上也讲不完。", "His story won't be done in three nights.", "Hikayatnya tiga malam pun belum habis."],
	],
	"th_silat": [
		["今晚武场有表演。", "There's silat at the ground tonight.", "Malam ni ada persembahan silat."],
		["看那步法，又稳又轻。", "Look at that footwork: so steady, so light.", "Tengok langkahnya, kemas dan ringan."],
	],
	"th_wau": [
		["风这么好，正好放风筝。", "A wind like this is made for kites.", "Angin elok begini, sesuai menaikkan wau."],
		["听，风筝在唱歌呢。", "Listen, the kite is humming.", "Dengar tu, wau berdengung."],
	],
	"wedding": [
		["今天有人办喜事！", "There's a wedding today!", "Ada kenduri kahwin hari ini!"],
		["这对新人真登对。", "Don't they make a fine pair?", "Sama cantik, sama padan."],
	],
	"birth": [
		["听说添了个娃娃！", "Have you heard? A new baby!", "Dengar tak? Ada bayi baru lahir!"],
	],
	"mourn": [
		["老人家走得很安详。", "The old one went peacefully.", "Orang tua itu pergi dengan tenang."],
	],
	"ship": [
		["港口来船了，去看看！", "A ship's in! Let's go and look.", "Kapal dah sampai! Jom tengok."],
		["不知这回带来什么好货。", "I wonder what they've brought this time.", "Entah apa barang dibawa kali ini."],
	],
	"sea_ne": [
		["东北风起了，中国的船快到了。", "The north-east wind is up. The junks from China will be here soon.", "Angin timur laut dah bertiup. Jong dari China akan tiba."],
		["这个季节雨水多。", "It's the rainy time of year.", "Musim ini banyak hujan."],
	],
	"sea_sw": [
		["西南风一到，西边的船就来了。", "South-west wind: the ships from the west are due.", "Angin barat daya: kapal dari barat akan sampai."],
		["天气热，风倒是不小。", "Hot days, but a good stiff breeze.", "Panas, tapi anginnya kuat."],
	],
	"sea_calm": [
		["风停了，海面像镜子。", "No wind. The sea's like glass.", "Angin teduh. Laut tenang macam cermin."],
		["风向要转了，船都在等风。", "The winds are turning; the ships must wait.", "Musim beralih; kapal menunggu angin."],
	],
	"durian": [
		["榴梿熟了！整个甘榜都闻得到。", "Durians are dropping! You can smell them all over the kampung.", "Durian dah gugur! Satu kampung berbau."],
		["昨晚在树下等到一个大的。", "I waited under the tree last night and got a big one.", "Malam tadi saya tunggu bawah pokok, dapat sebiji besar."],
		["榴梿配糯米饭，没得比。", "Durian with sticky rice. Nothing better.", "Durian dengan pulut. Memang sedap."],
	],
	# ---- the work in hand (job_<building id>) ----
	"job_sawah": [
		["今年的稻穗沉甸甸的。", "The ears are heavy this year.", "Padi tahun ini berisi."],
		["水田里的泥，踩着凉凉的。", "The mud feels cool between the toes.", "Lumpur sawah ni sejuk di kaki."],
	],
	"job_jeti": [
		["今早的网很沉。", "The net was heavy this morning.", "Jala berat pagi tadi."],
		["潮水好，鱼就多。", "Good tide, good catch.", "Air pasang elok, ikan pun banyak."],
	],
	"job_balak": [
		["这棵树，两个人才抱得住。", "It'd take two of us to hug that trunk.", "Batang ni dua orang baru boleh peluk."],
		["小心，树要倒了！", "Stand clear, it's coming down!", "Jaga-jaga, pokok nak tumbang!"],
	],
	"job_pemburu": [
		["林子里又有鹿的脚印。", "Deer tracks in the forest again.", "Ada jejak rusa di hutan lagi."],
		["打猎，多半是在等。", "Hunting is mostly waiting.", "Memburu ni kena banyak sabar."],
	],
	"job_kandang": [
		["水牛今天脾气不错。", "The buffalo's in a good mood today.", "Kerbau baik angin hari ini."],
		["母鸡又下蛋了。", "The hens are laying well.", "Ayam rajin bertelur."],
	],
	"job_kebun": [
		["胡椒快可以摘了。", "The pepper's nearly ready to pick.", "Lada dah hampir boleh dipetik."],
		["丁香要晒干了才香。", "Cloves smell best once they're dried.", "Cengkih lagi wangi bila kering."],
	],
	"job_lombong": [
		["今天淘出不少锡米。", "Plenty of tin in the pan today.", "Banyak bijih timah didulang hari ini."],
		["老弯着腰，腰都酸了。", "My back aches from all the bending.", "Sakit pinggang asyik membongkok."],
	],
	"job_ladang": [
		["这辣椒，够劲！", "These chillies have a real kick.", "Cili ni memang pedas!"],
		["再晒两天就红透了。", "Two more days of sun and they'll be red right through.", "Dua hari lagi kena panas, merah habis."],
	],
	"job_bangsal": [
		["顺着木纹劈，木头自己会开。", "Split with the grain and the log opens by itself.", "Belah ikut ira, balak terbuka sendiri."],
		["不用钉子：木钉加藤条，百年不松。", "No nails: a peg and rattan hold for a hundred years.", "Tak payah paku: pasak dan rotan tahan seratus tahun."],
	],
	"job_busut": [
		["火要闷着烧，见了风就成灰。", "The fire must smoulder. Give it air and you get ash.", "Api mesti membara saja. Kena angin, jadi abu."],
		["夜里也得有人守着炭堆。", "Somebody has to watch the mound all night.", "Busut ni mesti ditunggu sepanjang malam."],
	],
	"job_tukang": [
		["好的克里斯剑，急不得。", "A good keris can't be hurried.", "Keris yang elok tak boleh ditempa gopoh."],
		["炉火要旺，手要稳。", "Hot fire, steady hand.", "Api mesti marak, tangan mesti tetap."],
	],
	"job_lihing": [
		["这一缸酿得正好。", "This jar has turned out just right.", "Tempayan ni menjadi elok."],
	],
	"job_sinseh": [
		["这帖药苦是苦，可是有效。", "Bitter medicine, but it works.", "Ubat ni pahit, tapi mujarab."],
	],
	"job_warung": [
		["今天的菜，包你满意。", "You'll like what's in the pot today.", "Lauk hari ini mesti sedap."],
		["饭要趁热吃。", "Eat it while it's hot.", "Makan selagi panas."],
	],
	"job_kedai": [
		["娘惹糕刚蒸好。", "Fresh Nyonya kuih, just steamed.", "Kuih Nyonya baru dikukus."],
	],
	"job_tabib": [
		["多喝水，少操心。", "Drink more water and worry less.", "Minum air banyak, jangan banyak fikir."],
	],
	"job_hospital": [
		["好好躺着，很快就好。", "Lie still. You'll soon be well.", "Baring elok-elok, cepatlah sembuh."],
	],
	"job_sekolah": [
		["孩子们今天很用功。", "The children worked hard today.", "Budak-budak rajin belajar hari ini."],
	],
	"job_perigi": [
		["井水又清又凉。", "The well water is clear and cold.", "Air perigi jernih dan sejuk."],
	],
	"job_pasar": [
		["来看看，价钱公道！", "Come and look! Fair prices.", "Mari tengok! Harga berpatutan."],
	],
	"job_chetti": [
		["账要一笔一笔算清楚。", "Every account must balance.", "Kira-kira mesti betul satu-satu."],
	],
	"job_kedai_tuak": [
		["再来一杯？", "Another cup?", "Secawan lagi?"],
	],
	"job_menara": [
		["今晚风平浪静。", "All quiet tonight.", "Malam ni tenang sahaja."],
	],
	"idle": [
		["有什么活儿可以做吗？", "Is there any work going?", "Ada kerja untuk saya?"],
		["闲着也是闲着。", "I could do with something to do.", "Bosan juga tak ada kerja."],
	],
	# ---- the kind of person they are (tr_<trait>) ----
	"tr_cheerful": [
		["笑一笑，什么都轻松了。", "A smile makes everything lighter.", "Senyum, semua jadi ringan."],
		["今天又是好日子！", "Another good day!", "Hari yang baik lagi!"],
	],
	"tr_quiet": [
		["……嗯。", "…Mm.", "…Hmm."],
		["安安静静的，最好。", "I like it quiet.", "Saya suka suasana tenang."],
	],
	"tr_diligent": [
		["活儿可不等人。", "Work won't wait.", "Kerja tak menunggu orang."],
		["做完这点再休息。", "I'll rest when this is done.", "Siap ni dulu, baru rehat."],
	],
	"tr_chatty": [
		["你听说了吗？我跟你讲……", "Have you heard? Let me tell you…", "Dah dengar? Mari saya cerita…"],
		["昨天井边那件事呀……", "About what happened at the well yesterday…", "Pasal hal di perigi semalam tu…"],
	],
	"tr_dreamy": [
		["不知道海的那一边是什么样。", "I wonder what lies across the sea.", "Entah apa ada di seberang laut."],
		["看，那朵云像只鼠鹿。", "Look, that cloud is like a mousedeer.", "Tengok, awan tu macam kancil."],
	],
	"tr_foodie": [
		["今晚吃什么好呢？", "What's for supper, I wonder?", "Malam ni nak makan apa ya?"],
		["好香啊，谁家在煮东西？", "Something smells good. Who's cooking?", "Sedap baunya. Siapa memasak tu?"],
	],
	"tr_devout": [
		["凡事都要懂得感恩。", "Be thankful in all things.", "Bersyukurlah dalam semua perkara."],
		["平安就是福。", "Peace is blessing enough.", "Hidup aman pun sudah rezeki."],
	],
	"tr_playful": [
		["来比一比，看谁先到！", "Race you there!", "Jom lumba, siapa sampai dulu!"],
		["猜猜我藏了什么？", "Guess what I'm hiding?", "Cuba teka, apa saya sorok?"],
	],
	"child": [
		["我要放风筝！", "I want to fly my kite!", "Saya nak main wau!"],
		["再玩一会儿嘛。", "Just a bit longer, please.", "Main sekejap lagi, boleh?"],
		["长大了我要当水手。", "I'll be a sailor when I grow up.", "Dah besar nanti saya nak jadi kelasi."],
		["小猫，过来！", "Here, puss!", "Mari sini, kucing!"],
	],
	"elder": [
		["我年轻的时候，这里还是一片林子。", "When I was young this was all jungle.", "Masa muda saya dulu, sini semua hutan."],
		["慢慢来，不着急。", "Slowly does it.", "Perlahan-lahan, tak usah gopoh."],
		["看着孩子们长大，真好。", "It's good to watch the little ones grow.", "Seronok tengok budak-budak membesar."],
		["来，坐下，我讲个故事。", "Come and sit. I'll tell you a story.", "Mari duduk, saya nak bercerita."],
	],
	"new": [
		["我刚搬来，请多关照。", "I'm new here. Glad to meet you.", "Saya baru sampai. Salam perkenalan."],
		["这里的人真和气。", "People here are so kind.", "Orang sini baik-baik belaka."],
	],
	"wed": [
		["家里有人等我回去吃饭。", "Someone's waiting supper for me at home.", "Ada orang tunggu saya makan di rumah."],
	],
	"glad": [
		["住在这里，真是福气。", "We're lucky to live here.", "Bertuah kita tinggal di sini."],
		["什么都不缺，真好。", "We want for nothing.", "Semuanya cukup, syukurlah."],
	],
	"glum": [
		["这阵子日子有点难。", "Times are a bit hard.", "Hidup agak susah sekarang."],
		["要是有个地方散散心就好了。", "I wish there were somewhere to unwind.", "Kalau ada tempat berhibur, kan bagus."],
	],
	"tipsy": [
		["嘿……再唱一首！", "Heh… one more song!", "Hehe… satu lagu lagi!"],
	],
	"hero": [
		["有我在，大家放心。", "Never fear while I'm here.", "Jangan risau, saya ada."],
		["这甘榜，会越来越兴旺。", "This kampung will go far.", "Kampung ini akan maju jauh."],
	],
}

## The kind of person somebody is: always the same for one villager.
static func trait_of(u: Agents.Unit) -> String:
	return TRAITS[posmod(u.pid * 5 + u.nm * 3 + (1 if u.fem else 0), TRAITS.size())]

## How somebody feels just now: [picture, language key, tone].
static func mood(g: Game, u: Agents.Unit) -> Array:
	if u.ill > 0.0:
		return ["sad", "mood_ill", "bad"]
	if u.age == 1 and u.role == "villager":
		if g.hungry:
			return ["sad", "mood_hungry", "bad"]
		if u.home == null:
			return ["sad", "mood_homeless", "bad"]
	if g.fest != null and g.fest.events != null and g.fest.events.mourns(u):
		return ["sad", "mood_mourn", ""]
	if u.tipsy > 0:
		return ["smile", "mood_merry", "good"]
	var own: Array = g.hayat.mood(u)   # a word kept, or not, sits with them for a day or two
	if not own.is_empty():
		return own
	if g.fest != null and not g.fest.today.is_empty() and (g.fest.today["comm"] as Array).has(u.comm):
		return ["star", "mood_festive", "good"]
	if g.happy >= 75.0:
		return ["smile", "mood_happy", "good"]
	if g.happy >= 50.0:
		return ["smile", "mood_content", ""]
	if g.happy >= 30.0:
		return ["sad", "mood_uneasy", "warn"]
	return ["sad", "mood_unhappy", "bad"]

## The greeting of somebody's community.
static func hail(u: Agents.Unit) -> String:
	return (HAIL.get(u.comm, HAIL["melayu"]) as Array)[L.lang]

## Something this person might say right now. `salt` changes every few seconds; the same person with the same salt says the same thing.
static func line(g: Game, u: Agents.Unit, salt: int) -> String:
	var pool: Array = []      # tags, repeated for weight
	var arg := ""
	var f: Festival = g.fest
	if u.role == "hero":
		pool = ["hero", "hero", "gen"]
	elif u.ill > 0.0:
		pool = ["ill"]
	else:
		if u.tipsy > 0:
			pool.append_array(["tipsy", "tipsy", "tipsy"])
		pool.append_array(g.hayat.says(u))   # what they have taken on, or what came of it
		if u.age == 0:
			pool.append_array(["child", "child", "child", "child"])
		elif u.age == 2:
			pool.append_array(["elder", "elder", "elder", "elder"])
		else:
			if g.hungry:
				pool.append_array(["hungry", "hungry", "hungry"])
			if u.role == "villager" and u.home == null:
				pool.append_array(["homeless", "homeless"])
			if u.work != null and LINES.has("job_" + u.work.id):
				pool.append_array(["job_" + u.work.id, "job_" + u.work.id, "job_" + u.work.id])
			elif u.work == null and u.role == "villager":
				pool.append("idle")
			pool.append_array(["tr_" + trait_of(u), "tr_" + trait_of(u)])
			if u.since > 0 and g.day - u.since <= 3:
				pool.append_array(["new", "new"])
			if u.wed > 0:
				pool.append("wed")
		if g.sky.raining:
			pool.append_array(["rain", "rain", "rain"])
		if f != null:
			if not f.today.is_empty() and (f.today["comm"] as Array).has(u.comm):
				pool.append_array(["fest", "fest", "fest", "fest"])
				arg = L.t("fest_" + str(f.today["id"]))
			elif not f.eve_of().is_empty() and (f.eve_of()["comm"] as Array).has(u.comm):
				pool.append_array(["eve", "eve"])
				arg = L.t("fest_" + str(f.eve_of()["id"]))
			var ev: Dictionary = f.events.now if f.events != null else {}
			match str(ev.get("kind", "")):
				"wedding": pool.append_array(["wedding", "wedding"])
				"birth": pool.append_array(["birth", "birth"])
				"funeral":
					if f.events.mourns(u):
						pool.append_array(["mourn", "mourn", "mourn"])
			if f.threads != null and f.threads.topic() != "" and LINES.has(f.threads.topic()):
				pool.append_array([f.threads.topic(), f.threads.topic(), f.threads.topic()])
		if not g.ship.is_empty() and g.ship.get("docked", false):
			pool.append_array(["ship", "ship"])
		pool.append("sea_" + g.story.season())
		if g.story.fruit():
			pool.append_array(["durian", "durian", "durian"])
		var t: float = g.sky.t
		if t < 0.1 or t >= D.WAKE_AT:
			pool.append_array(["morning", "morning"])
		elif t >= D.WORK_END and t < D.SLEEP_AT:
			pool.append_array(["evening", "evening"])
		elif t >= D.SLEEP_AT:
			pool.append_array(["night", "night"])
		if g.happy >= 80.0:
			pool.append("glad")
		elif g.happy < 35.0:
			pool.append_array(["glum", "glum"])
		pool.append_array(["gen", "gen"])
	var h := absi((u.pid * 7919 + salt * 104729 + u.nm * 31) % 100003)
	var tag: String = pool[h % pool.size()]
	var l: Array = LINES[tag]
	var s: String = (l[(h / 7) % l.size()] as Array)[L.lang]
	return s % arg if s.contains("%s") else s
