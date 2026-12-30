class_name SaysLife
extends RefCounted
## What people say to one another, and round what happens in the houses (Says chooses; this is only the words):
## greetings by who the two are, the words that go with a custom (Customs), a wedding, a new baby, a funeral and the
## graves, a child come of age, a building finished, a hero, a guard, a visitor, a hand lent.
##
## Every line is [中文, English, Bahasa Melayu] and short enough for two lines of the bubble. Everyday words only, as
## in talk.gd. The sets named in Says.RESPECT are all that is ever said at a funeral or among the graves: few words,
## gentle, no jokes, and nothing that is a prayer or part of a rite. For a native reader of each community to go over.

## How somebody hails an elder of their own people: the greeting of talk.gd with the word for grandfather or
## grandmother, in their own tongue whatever language the game is in. [to a man, to a woman], each [中文, English, Melayu].
const HAIL_ELDER := {
	"melayu": [["Tok, apa khabar?", "Tok, apa khabar?", "Tok, apa khabar?"], ["Nek, apa khabar?", "Nek, apa khabar?", "Nek, apa khabar?"]],
	"cina": [["阿公，食饱未？", "Ah Kong, chiak pa bue?", "Ah Kong, chiak pa bue?"], ["阿婆，食饱未？", "Ah Ma, chiak pa bue?", "Ah Ma, chiak pa bue?"]],
	"india": [["Vanakkam, Thatha!", "Vanakkam, Thatha!", "Vanakkam, Thatha!"], ["Vanakkam, Paati!", "Vanakkam, Paati!", "Vanakkam, Paati!"]],
	"kadazan": [["Kopivosian, Aki!", "Kopivosian, Aki!", "Kopivosian, Aki!"], ["Kopivosian, Odu!", "Kopivosian, Odu!", "Kopivosian, Odu!"]],
	"iban": [["Nama berita, Aki?", "Nama berita, Aki?", "Nama berita, Aki?"], ["Nama berita, Ini?", "Nama berita, Ini?", "Nama berita, Ini?"]],
}
## What is answered to a greeting, in one's own tongue.
const REPLY := {
	"melayu": ["Khabar baik!", "Khabar baik!", "Khabar baik!"],
	"cina": ["食饱了！", "Chiak pa liao!", "Chiak pa liao!"],
	"india": ["Vanakkam!", "Vanakkam!", "Vanakkam!"],
	"kadazan": ["Kopivosian!", "Kopivosian!", "Kopivosian!"],
	"iban": ["Berita manah!", "Berita manah!", "Berita manah!"],
}

const LINES := {
	# ---------- two people: who they are to one another ----------
	"kid_to_mother": [
		["阿妈，我饿了。", "Mother, I'm hungry.", "Mak, saya lapar."],
		["阿妈，今晚吃什么？", "Mother, what's for supper?", "Mak, malam ni makan apa?"],
		["阿妈，我帮你提。", "Mother, let me carry that.", "Mak, biar saya tolong bawa."],
	],
	"kid_to_father": [
		["阿爸，带我去钓鱼！", "Father, take me fishing!", "Ayah, bawa saya memancing!"],
		["阿爸，抱高高！", "Father, lift me up high!", "Ayah, dukung tinggi-tinggi!"],
		["阿爸，这个怎么做？", "Father, how is this done?", "Ayah, macam mana nak buat ni?"],
	],
	"kid_to_parent": [
		["我可以去玩吗？", "May I go and play?", "Boleh saya pergi main?"],
		["看我捡到什么！", "Look what I found!", "Tengok apa saya jumpa!"],
		["再讲一个故事嘛。", "One more story, please!", "Cerita satu lagi, boleh?"],
	],
	"parent_to_kid": [
		["天黑前要回家。", "Home before dark, mind.", "Balik sebelum gelap, ya."],
		["手洗了没有？", "Have you washed your hands?", "Dah basuh tangan?"],
		["别去水深的地方。", "Keep out of the deep water.", "Jangan pergi ke air yang dalam."],
		["乖，吃完再去玩。", "Eat first. Then you may play.", "Makan dulu. Lepas tu baru main."],
		["又长高了一点。", "You've grown again!", "Dah tinggi lagi kamu ni!"],
	],
	"kid_to_grandpa": [
		["阿公，讲鼠鹿的故事！", "Grandfather, tell the mousedeer story!", "Tok, ceritalah kisah Sang Kancil!"],
		["阿公，我帮你拿拐杖。", "Grandfather, I'll fetch your stick.", "Tok, saya ambilkan tongkat."],
	],
	"kid_to_grandma": [
		["阿婆，我帮你穿针。", "Grandmother, I'll thread the needle.", "Nek, biar saya masukkan benang."],
		["阿婆，糕点还有吗？", "Grandmother, is there any kuih left?", "Nek, kuih ada lagi?"],
	],
	"kid_to_elder": [
		["您小时候也放风筝吗？", "Did you fly kites when you were small?", "Masa kecil dulu, main wau juga?"],
		["我给您倒水。", "I'll bring you some water.", "Saya ambilkan air."],
	],
	"elder_to_kid": [
		["乖孩子，过来坐。", "Good child. Come and sit.", "Budak baik. Mari duduk sini."],
		["我像你这么大，就会撒网了。", "At your age I could cast a net.", "Sebaya kamu, saya dah pandai menjala."],
		["慢点跑，别摔着。", "Not so fast. You'll fall.", "Jangan lari laju. Nanti jatuh."],
		["来，这块糕给你。", "Here, a bit of kuih for you.", "Nah, kuih untuk kamu."],
	],
	"young_to_elder": [
		["您老身体可好？", "I hope you are keeping well.", "Tok sihat?"],
		["我来提，您歇着。", "Let me carry that. You rest.", "Biar saya bawa. Tok rehatlah."],
		["有空再听您讲从前。", "I'd like to hear of the old days again.", "Lain kali saya nak dengar cerita lama."],
		["路滑，您慢慢走。", "The path is slippery. Go slowly.", "Jalan licin. Perlahan-lahan ya."],
	],
	"elder_to_young": [
		["年轻人，手脚真快。", "Quick hands, you young ones.", "Orang muda, cepat tangan."],
		["做事别急，稳稳的。", "No need to hurry. Do it well.", "Tak usah gopoh. Buat elok-elok."],
		["你阿爸小时候，我抱过。", "I held your father when he was a baby.", "Ayah kamu dulu, saya pernah dukung."],
		["好好干，甘榜靠你们。", "Work well. The kampung leans on you.", "Kerja elok-elok. Kampung harap pada kamu."],
	],
	"spouse": [
		["今晚我来做饭。", "I'll cook tonight.", "Malam ni biar saya masak."],
		["早点回家，我等你。", "Come home early. I'll wait.", "Balik awal. Saya tunggu."],
		["屋顶漏的地方修好了。", "I've mended the leak in the roof.", "Atap bocor tu dah saya baiki."],
		["你今天笑得特别多。", "You're all smiles today.", "Banyak senyum awak hari ni."],
		["吃过饭，去水边走走？", "A walk by the water after supper?", "Lepas makan, jalan di tepi air?"],
	],
	"friend": [
		["好久没一起钓鱼了。", "We haven't fished together in an age.", "Lama kita tak memancing sama-sama."],
		["你听说了吗？", "Have you heard the news?", "Dah dengar cerita?"],
		["哈哈，你还是老样子。", "Ha! You never change.", "Haha! Tak berubah langsung kamu."],
		["改天来我家吃饭。", "Come and eat with us one day.", "Nanti datanglah makan di rumah."],
		["明天一起去井边？", "To the well together tomorrow?", "Esok ke perigi sama-sama?"],
	],
	"neighbour": [
		["你家的鸡又跑我院子了。", "Your hens are in my yard again.", "Ayam awak masuk laman saya lagi."],
		["借把锄头用用。", "May I borrow your hoe?", "Boleh pinjam cangkul?"],
		["煮多了，端一碗给你。", "I cooked too much. Here's a bowl.", "Termasak lebih. Nah, semangkuk."],
		["你家梯口的花开了。", "The flowers by your steps are out.", "Bunga di tangga awak dah kembang."],
	],
	# (people of two communities: curious, and careful of one another's ways)
	"cross": [
		["你们过节，我来道喜。", "When your feast comes, I'll call.", "Bila hari raya awak, saya datang."],
		["你们的糕点怎么做的？", "How do you make that kuih of yours?", "Macam mana buat kuih awak tu?"],
		["教我一句你们的话。", "Teach me a word of your tongue.", "Ajar saya sepatah bahasa awak."],
		["这个你能吃吗？我先问问。", "May you eat this? I thought I'd ask.", "Awak boleh makan ini? Saya tanya dulu."],
		["各有各的规矩，都好。", "Your ways and ours. Both are good.", "Adat awak, adat kami. Dua-dua elok."],
	],
	"kid_to_kid": [
		["来玩捉迷藏！", "Let's play hide and seek!", "Jom main sorok-sorok!"],
		["我的陀螺转得比你久。", "My top spins longer than yours.", "Gasing saya pusing lagi lama."],
		["不告诉你，这是秘密。", "Shan't tell. It's a secret.", "Tak nak beritahu. Rahsia."],
		["明天还来这儿玩！", "Same place tomorrow!", "Esok main sini lagi!"],
	],
	"elder_to_elder": [
		["我们那时候，哪有这么多屋子。", "Not half so many houses in our day.", "Zaman kita dulu, rumah tak sebanyak ni."],
		["膝盖一酸，就知道要下雨。", "My knees ache. Rain's coming.", "Lutut sengal. Nak hujan ni."],
		["来一盘播棋？", "A game of congkak?", "Main congkak sepusingan?"],
		["孙子都比我高了。", "My grandson is taller than I am now.", "Cucu dah lebih tinggi daripada saya."],
	],
	# (a worker to the player's villager, who is lending a hand)
	"help_thanks": [
		["多谢帮手！", "Thanks for the hand!", "Terima kasih tolong!"],
		["有你帮忙，快多了。", "It goes twice as fast with you.", "Ada awak, cepat siapnya."],
		["手脚真利落。", "You've a neat pair of hands.", "Cekap tangan awak."],
		["歇一下，喝口水。", "Take a breath. Have some water.", "Rehat sekejap. Minum air."],
	],

	# ---------- seller and buyer (sell_<building>, buy_<building>; these when the place has none of its own) ----------
	"sell": [
		["来看看，价钱公道！", "Come and look! Fair prices.", "Mari tengok! Harga berpatutan."],
		["要多少？我给你称。", "How much? I'll weigh it.", "Nak berapa? Saya timbangkan."],
		["老主顾，算你便宜点。", "For an old customer, a little less.", "Pelanggan lama, saya kurangkan sikit."],
	],
	"buy": [
		["这个怎么卖？", "How much for this?", "Yang ini berapa?"],
		["再便宜一点吧。", "Come down a little, do.", "Kurang sikit, boleh?"],
		["好，就要这个。", "Good. I'll take this one.", "Baik. Saya ambil yang ini."],
		["我先看看别家。", "I'll just look round first.", "Saya tengok-tengok dulu."],
	],
	"sell_warung": [
		["今天的菜，包你满意。", "You'll like what's in the pot today.", "Lauk hari ini mesti sedap."],
		["饭要趁热吃。", "Eat it while it's hot.", "Makan selagi panas."],
		["要辣一点，还是淡一点？", "Hot, or not so hot?", "Nak pedas atau kurang pedas?"],
	],
	"buy_warung": [
		["再来一碗饭！", "Another bowl of rice, please!", "Nasi semangkuk lagi!"],
		["这辣椒酱，够味！", "This sambal has a kick!", "Sambal ni memang berapi!"],
		["吃饱了，浑身有劲。", "Full at last. I feel alive again.", "Kenyang. Segar semula badan."],
	],
	"sell_kedai": [
		["娘惹糕刚蒸好。", "Fresh Nyonya kuih, just steamed.", "Kuih Nyonya baru dikukus."],
		["尝一块，不好吃不收钱。", "Taste one. No charge if you don't like it.", "Rasa dulu. Tak sedap, tak payah bayar."],
	],
	"buy_kedai": [
		["这种糕，包五块。", "Five of these kuih, please.", "Kuih ini, bungkus lima."],
		["闻着就流口水。", "The smell alone makes my mouth water.", "Bau saja dah kecur liur."],
	],
	"sell_pasar": [
		["新鲜的，今早才到！", "Fresh in this morning!", "Segar, baru sampai pagi tadi!"],
		["三个一起买，算你便宜。", "Take three and I'll make it less.", "Ambil tiga, saya kurangkan."],
	],
	"buy_pasar": [
		["夜市真热闹。", "The bazaar is lively tonight.", "Meriah pasar malam ni."],
		["这布的颜色真好。", "What a good colour this cloth is.", "Cantik warna kain ni."],
		["再便宜一点吧。", "Come down a little, do.", "Kurang sikit, boleh?"],
	],
	"sell_kedai_tuak": [
		["再来一杯？", "Another cup?", "Secawan lagi?"],
		["慢慢喝，夜还长。", "Drink slowly. The night is long.", "Minum perlahan. Malam masih panjang."],
	],
	"buy_kedai_tuak": [
		["这酒真顺口。", "This goes down smoothly.", "Tuak ni sedap diminum."],
		["喝完这杯就回家。", "This cup, then home.", "Habis cawan ni, saya balik."],
	],
	"sell_ikan_bakar": [
		["鱼刚烤好，趁热！", "Fish hot off the fire!", "Ikan baru dibakar, panas-panas!"],
		["皮脆肉嫩，火候正好。", "Crisp skin, soft flesh. Just right.", "Kulit rangup, isi lembut. Cukup masak."],
	],
	"buy_ikan_bakar": [
		["烤鱼蘸辣椒酱，绝了。", "Grilled fish and sambal. Perfect.", "Ikan bakar cicah sambal. Sempurna."],
		["给我一条大的。", "A big one for me, please.", "Bagi saya yang besar."],
	],
	"sell_tukar": [
		["锡换布，公道得很。", "Tin for cloth. A fair trade.", "Timah tukar kain. Adil."],
		["秤在这里，你自己看。", "There are the scales. See for yourself.", "Dacing di sini. Tengok sendiri."],
		["今早刚摘的，拿一个闻闻。", "Picked this morning. Smell one.", "Baru dipetik pagi tadi. Cuba bau."],
		["鱼也可以换米，坐下慢慢说。", "Fish for rice is fine too. No hurry.", "Ikan tukar beras pun boleh. Tak payah tergesa."],
	],
	"buy_tukar": [
		["这条鱼换你一包米，好不好？", "This fish for a bag of your rice?", "Ikan ini tukar beras sebeg, boleh?"],
		["这布的颜色真好。", "What a good colour this cloth is.", "Cantik warna kain ni."],
		["芒果香得很，给我几个。", "These mangoes smell lovely. A few, please.", "Wangi mangga ni. Bagi saya beberapa biji."],
		["再加一点，就成交。", "A little more, and it's a deal.", "Tambah sikit, jadilah."],
	],
	"market_kid": [
		["那只鸡在看我！", "That hen is looking at me!", "Ayam tu tengok saya!"],
		["可以买糕吗？", "Can we get some kuih?", "Boleh beli kuih?"],
	],
	"market_home": [
		["今天的市集东西真多。", "So much at the market today.", "Banyak barang di pasar hari ni."],
		["买到了，回家煮饭。", "Got it. Home to cook.", "Dah dapat. Balik memasak."],
		["换得好，家里一定高兴。", "A good swap. They'll be pleased at home.", "Tukaran yang baik. Orang rumah mesti suka."],
	],
	# (the cloth stall: each at its own moment, see ClothStall.words)
	"sell_gerai_kain": [
		["随便看看，摸一摸也行。", "Have a look. Feel it, too.", "Tengoklah dulu. Pegang pun boleh."],
		["这一块，今早才送来。", "This one came in this morning.", "Yang ini baru sampai pagi tadi."],
		["布要对着光看，才看得出好坏。", "Hold cloth to the light, and you know it.", "Tengok kain di tempat terang."],
	],
	"sell_stall_unroll": [
		["你看这颜色！", "Now look at that colour!", "Tengok warnanya!"],
		["整块打开给你看。", "Let me open it right out for you.", "Saya bentangkan semuanya."],
	],
	"sell_stall_measure": [
		["一尺，两尺，三尺……", "One forearm, two, three…", "Sehasta, dua hasta, tiga hasta…"],
		["手肘到指尖，一点不少。", "Elbow to fingertip, and not a thumb short.", "Siku ke hujung jari, tak kurang sikit pun."],
	],
	"sell_stall_offer": [
		["头巾给你，双手奉上。", "Your headcloth. With both hands.", "Ini kain kepala. Dengan dua tangan."],
		["穿起来一定好看。", "It will look well on you.", "Mesti cantik dipakai."],
	],
	"buy_gerai_kain": [
		["这块好，还是那块好？", "This one, or that one?", "Yang ini ke yang itu?"],
		["颜色真鲜。", "What bright colours.", "Terangnya warna."],
		["摸起来又软又滑。", "So soft to the hand.", "Lembut betul kainnya."],
	],
	"buy_stall_take": [
		["就要这一块。", "This is the one.", "Yang inilah."],
		["多谢，我去试试。", "Thank you. I'll put it on.", "Terima kasih. Saya pakai dulu."],
	],
	"buy_stall_show": [
		["怎么样，好看吗？", "Well? How do I look?", "Macam mana? Cantik tak?"],
		["刚刚合身！", "It fits just right!", "Padan betul!"],
	],
	"buy_stall_home": [
		["家里人见了，不知道会说什么。", "I wonder what they'll say at home.", "Entah apa kata orang rumah nanti."],
		["穿新的，走路都轻了。", "New clothes put a spring in your step.", "Pakai baju baharu, ringan saja langkah."],
	],
	"sell_praise": [
		["哇，新衣！真好看。", "Oh, that's new! It suits you.", "Wah, baju baharu! Sesuai betul."],
		["这颜色配你。", "That is your colour.", "Warna tu memang untuk awak."],
		["差点认不出你来！", "I hardly knew you!", "Hampir tak kenal saya!"],
	],
	"buy_praised": [
		["真的吗？多谢！", "Really? Thank you!", "Betul ke? Terima kasih!"],
		["布摊买的，你也去看看。", "From the Cloth Stall. Go and see!", "Dari Gerai Kain. Pergilah tengok!"],
	],
	"sell_sinseh": [
		["这帖药苦是苦，可是有效。", "Bitter, but it works.", "Pahit, tapi mujarab."],
		["一天三次，饭后喝。", "Three times a day, after food.", "Tiga kali sehari, lepas makan."],
	],

	# ---------- the words that go with a custom (Customs): rite_<id>_a from the one who begins, _b the answer ----------
	"rite_cium_a": [["给您请安。", "My respects to you.", "Salam, minta restu."]],
	"rite_cium_b": [["乖，愿你平安。", "Bless you, child.", "Semoga selamat, nak."]],
	"rite_salam_a": [["近来好吗？", "How are you keeping?", "Apa khabar?"]],
	"rite_salam_b": [["很好，你呢？", "Well, thank you. And you?", "Khabar baik. Awak?"]],
	"rite_yi_b": [["乖，乖。", "Good child.", "Budak baik."]],
	"rite_teh_a": [["请喝茶。", "Tea for you. Please drink.", "Jemput minum teh."]],
	"rite_teh_b": [["好，好，乖。", "Thank you, child.", "Terima kasih, nak."]],
	"rite_sirih_a": [["来，吃口槟榔。", "Come, take some betel.", "Mari, makan sirih."]],
	"rite_sirih_b": [["多谢，那我不客气了。", "Thank you. I will.", "Terima kasih. Saya ambil ya."]],
	"rite_tuak_a": [["到了就先喝一杯。", "A cup of welcome first.", "Minum dulu secawan."]],
	"rite_tuak_b": [["好酒！谢谢。", "Good wine! Thank you.", "Sedap! Terima kasih."]],
	"rite_minum_a": [["请喝水。", "Some water for you.", "Jemput minum air."]],
	"rite_minum_b": [["乖孩子，谢谢。", "Thank you, dear child.", "Terima kasih, cu."]],
	"rite_juadah_a": [["自家做的，尝尝。", "From our kitchen. Do try it.", "Buatan sendiri. Rasalah."]],
	"rite_juadah_b": [["哎呀，太客气了。", "Oh, you shouldn't have!", "Ala, susah-susah saja."]],
	"rite_beban_a": [["帮我提一提，好吗？", "Carry this for me, will you?", "Tolong bawakan ni, ya?"]],
	"rite_beban_b": [["我来，我来。", "Give it here. I have it.", "Mari, biar saya bawa."]],
	"rite_kaki_a": [["请您祝福。", "Your blessing, please.", "Mohon restu."]],
	"rite_kaki_b": [["好孩子，长命百岁。", "Live long, my child.", "Panjang umur, anakku."]],
	"rite_lalu_a": [["借过，借过。", "Excuse me as I pass.", "Tumpang lalu."]],
	"rite_lalu_b": [["好，好。", "Go on, go on.", "Ya, silakan."]],
	"rite_naik_a": [["有人在家吗？", "Anybody home?", "Ada orang di rumah?"]],
	"rite_naik_b": [["在，在！快上来。", "We are! Come up, come up.", "Ada! Naiklah, naik."]],
	"rite_kolam_a": [["线要一笔画到底。", "The line must never break.", "Garisnya jangan putus."]],
	# (the same customs at the door in the morning, on coming home, before going out on the water)
	"rite_pagi_a": [["我出门干活去了。", "I'm off to work.", "Saya pergi kerja dulu."]],
	"rite_pagi_b": [["路上小心。", "Mind how you go.", "Hati-hati di jalan."]],
	"rite_pulang_a": [["我回来了！", "I'm home!", "Saya dah balik!"]],
	"rite_pulang_b": [["回来啦，洗手吃饭。", "There you are. Wash and eat.", "Dah balik. Basuh tangan, makan."]],
	"rite_belayar_a": [["出海去了，等我回来。", "I'm off to sea. Wait for me.", "Saya turun ke laut. Tunggu ya."]],
	"rite_belayar_b": [["平安回来。", "Come back safe.", "Balik dengan selamat."]],

	# ---------- a wedding ----------
	"wed_family": [
		["今天我们家办喜事！", "Our house has a wedding today!", "Rumah kami ada kenduri kahwin!"],
		["忙了三天，值得。", "Three days of work, and worth it all.", "Tiga hari penat, tapi berbaloi."],
		["来的都是客，请坐请坐。", "Everyone's welcome. Sit, sit!", "Semua dijemput. Duduk, duduk!"],
		["我又想笑，又想哭。", "I'm laughing and crying at once.", "Saya ketawa sambil nak menangis."],
	],
	"wed_guest": [
		["这对新人真登对。", "Don't they make a fine pair?", "Sama cantik, sama padan."],
		["祝你们白头到老。", "May you grow old together.", "Semoga kekal ke anak cucu."],
		["新郎紧张得直冒汗。", "The groom is sweating like a fisherman.", "Pengantin lelaki berpeluh gemuruh."],
		["下一个办喜事的是谁呀？", "And whose wedding will be next, eh?", "Lepas ni giliran siapa pula?"],
		["喜宴的饭，我添了两回。", "Wedding rice! Two helpings for me.", "Nasi kenduri sedap. Dua kali tambah!"],
	],
	"wed_child": [
		["新娘子好漂亮！", "The bride is so pretty!", "Cantiknya pengantin perempuan!"],
		["有糕点吃吗？", "Is there kuih?", "Ada kuih tak?"],
	],
	"wed_news": [
		["今天有人办喜事！", "There's a wedding today!", "Ada kenduri kahwin hari ini!"],
		["收了工就去道喜。", "I'll go and wish them well after work.", "Habis kerja, saya pergi kenduri."],
		["听，迎亲的鼓乐！", "Listen! The wedding drums!", "Dengar tu! Paluan pengantin!"],
	],
	# ---------- a new baby ----------
	"birth_family": [
		["来看看我们家的娃娃。", "Come and see our little one.", "Mari tengok anak kecil kami."],
		["嘘，刚睡着。", "Hush, just gone to sleep.", "Syy, baru tidur."],
		["眼睛像阿爸。", "The baby has its father's eyes.", "Matanya ikut ayahnya."],
		["一夜哭三回，我也甘愿。", "Three cries a night, and I don't mind.", "Tiga kali menangis semalam pun tak apa."],
	],
	"birth_guest": [
		["小手这么一点点！", "Such tiny hands!", "Kecilnya tangan dia!"],
		["带了点东西给娃娃。", "A little something for the baby.", "Ada buah tangan sikit untuk bayi."],
		["长大了一定聪明。", "This one will grow up clever.", "Besar nanti mesti pandai."],
		["好好歇着，别累着了。", "Rest well, now. Don't tire yourself.", "Rehat elok-elok. Jangan penat sangat."],
	],
	"birth_news": [
		["听说添了个娃娃！", "Have you heard? A new baby!", "Dengar tak? Ada bayi baru!"],
		["甘榜又多了一张小嘴。", "One more little mouth in the kampung.", "Bertambah satu mulut kecil di kampung."],
	],
	# ---------- a funeral, and the graves: the respectful sets (Says.RESPECT) ----------
	"res_family": [
		["屋里静了好多。", "The house is so quiet now.", "Sunyi benar rumah sekarang."],
		["谢谢大家来送。", "Thank you all for coming.", "Terima kasih kerana datang."],
		["我们会想念的。", "We will miss them.", "Kami akan merindui dia."],
		["一路好走。", "Go gently.", "Pergilah dengan tenang."],
	],
	"res_near": [
		["走得很安详。", "A peaceful passing.", "Perginya tenang."],
		["一位好邻居。", "A good neighbour, always.", "Jiran yang baik."],
		["有什么要帮的，说一声。", "If there is anything you need, say so.", "Kalau perlu apa-apa, beritahu saja."],
		["我们陪着走一段。", "We will walk with you a while.", "Kami temankan sekejap."],
	],
	"res_grave": [
		["来看看您。", "We came to see you.", "Kami datang menjenguk."],
		["草拔干净了。", "The grass is cleared.", "Rumput sudah dibersihkan."],
		["家里都好，放心。", "All is well at home.", "Di rumah semua baik."],
		["孩子们都长高了。", "The children have grown.", "Anak-anak dah besar."],
	],
	# ---------- smaller things that happen ----------
	"grown": [
		["我现在是大人了。", "I'm one of the grown-ups now.", "Saya dah dewasa sekarang."],
		["头一天上工，有点紧张。", "My first day of work. A bit nervous.", "Hari pertama bekerja. Gemuruh sikit."],
		["阿妈说我长大了。", "Mother says I've grown up.", "Mak kata saya dah besar."],
	],
	"built": [
		["新屋子落成了！", "The new building is up!", "Bangunan baru dah siap!"],
		["木头还香着呢。", "You can still smell the fresh wood.", "Masih bau kayu baru."],
		["人多手快，一下就盖好。", "Many hands raised it quickly.", "Ramai menolong, cepat siapnya."],
	],
	"built_home": [
		["又有一家人有屋住了。", "One more family has a roof.", "Satu lagi keluarga dah berumah."],
		["搬新家，要请邻居吃饭。", "A new house wants a housewarming.", "Rumah baru, kena kenduri sikit."],
	],
	"ship": [
		["港口来船了，去看看！", "A ship's in! Let's go and look.", "Kapal dah sampai! Jom tengok."],
		["不知这回带来什么好货。", "I wonder what they've brought this time.", "Entah apa barang dibawa kali ini."],
		["船上的人说，外头浪大。", "The crew say it's rough out there.", "Kata anak kapal, laut bergelora."],
		["带了布和瓷器来吗？", "Any cloth or porcelain aboard?", "Ada bawa kain atau tembikar?"],
	],
	"harvest": [
		["稻子黄了，该割了。", "The paddy's gold. Time to cut.", "Padi dah kuning. Masa menuai."],
		["今年谷仓要装满了。", "The granary will be full this year.", "Jelapang penuh tahun ini."],
		["割稻累，可是心里甜。", "Hard work, harvest. But sweet.", "Menuai memang penat, tapi puas."],
	],
	"ears": [   # with the small knife in the palm (AnimsRice)
		["小刀藏在手心里，稻子看不见，就不怕。", "The knife hides in my palm. The rice doesn't see it, so it isn't afraid.", "Pisau kecil dalam genggaman. Padi tak nampak, jadi tak takut."],
		["一根一根割，每一根都见过面。", "One ear, then the next. That way I meet every one.", "Setangkai demi setangkai. Semuanya saya jumpa."],
		["慢是慢，可是米粒不会掉。", "It is slow, yes. But hardly a grain is lost.", "Memang lambat, tapi jarang ada yang tercicir."],
	],
	# ---------- heroes, guards, visitors ----------
	"to_hero": [
		["看，是谁来了！", "Look who's here!", "Tengok siapa datang!"],
		["有您在，我们安心。", "We sleep easier with you about.", "Ada tuan di sini, kami rasa selamat."],
		["给我们讲讲您的事吧。", "Tell us one of your stories!", "Ceritalah sedikit kisah tuan!"],
	],
	"hero": [
		["有我在，大家放心。", "Never fear while I'm here.", "Jangan risau, saya ada."],
		["这甘榜，会越来越兴旺。", "This kampung will go far.", "Kampung ini akan maju jauh."],
	],
	"hero_timah": [
		["哪里有锡米，我闻得出来。", "I can smell where the tin lies.", "Saya boleh hidu di mana bijih timah."],
		["矿工的腰，要多歇歇。", "A miner's back wants its rest.", "Pinggang pelombong kena rehat."],
	],
	"hero_jaafar": [
		["老虎的脚印，我一看就知道。", "I know a tiger's track at a glance.", "Jejak harimau, sekali pandang saya tahu."],
		["进了林子，要轻手轻脚。", "Walk softly in the forest.", "Di hutan, berjalan perlahan."],
	],
	"hero_awang": [
		["武术先学礼，再学招。", "In silat, manners first. Then the moves.", "Silat, adab dulu, baru langkah."],
		["站稳了，再出手。", "Find your footing, then strike.", "Kukuhkan kuda-kuda, baru menyerang."],
	],
	"hero_meilan": [
		["做买卖，秤要准，心要正。", "True scales and a straight heart.", "Dacing betul, hati pun lurus."],
		["新到的丝绸，要看看吗？", "New silk has come. Care to look?", "Sutera baru sampai. Nak tengok?"],
	],
	"hero_nakhoda": [
		["风向一转，我就开船。", "When the wind turns, I sail.", "Angin beralih, saya belayar."],
		["每个港口，都有一段故事。", "Every port has its story.", "Setiap pelabuhan ada ceritanya."],
	],
	"hero_laksamana": [
		["海上平安，甘榜才平安。", "Safe seas make a safe kampung.", "Laut aman, kampung pun aman."],
		["有我的船队在，放心。", "My ships keep watch. Rest easy.", "Armada saya berjaga. Usah bimbang."],
	],
	"hero_jaga": [
		["水缸要常满着。", "Keep the water jars full.", "Tempayan air biar sentiasa penuh."],
		["火苗小的时候最好灭。", "A small fire is the easiest to stop.", "Api kecil paling senang dipadam."],
	],
	"guard": [
		["有我守着，安心睡。", "Sleep easy. I'm on watch.", "Tidurlah lena. Saya berjaga."],
		["每天练功，一天也不能少。", "Drill every day. Never miss one.", "Berlatih setiap hari, jangan tinggal."],
		["海上有船影，我盯着呢。", "A sail out there. I'm watching it.", "Ada layar di laut. Saya perhatikan."],
	],
	"hurt_wait": [   # a wounded warrior on a mat at the arena, waiting for a bed
		["不碍事，歇几天就好。", "It's nothing. A few days' rest.", "Tak apa, rehat beberapa hari saja."],
		["我坐在这儿看他们练功。", "I'll sit here and watch them drill.", "Saya duduk sini tengok mereka berlatih."],
		["有空床了叫我一声。", "Call me when a bed is free.", "Panggil saya kalau ada katil kosong."],
		["这布条包得真结实。", "They tied this bandage well.", "Kemas sungguh balutan ini."],
	],
	"hurt_way": [   # ...on the way there
		["慢慢走，不着急。", "Slowly does it. No hurry.", "Perlahan-lahan. Tak perlu tergesa."],
		["有床了，去躺一躺。", "A bed at last. Time for a rest.", "Dah ada katil. Boleh berehat."],
	],
	"hurt_bed": [   # ...and in it
		["大夫说，很快就好。", "The healer says I'll soon be well.", "Kata tabib, tak lama lagi sembuh."],
		["再躺几天，又能练功了。", "A few more days and I can drill again.", "Beberapa hari lagi boleh berlatih semula."],
	],
	"to_guard": [
		["守夜辛苦了。", "Thank you for keeping watch.", "Terima kasih kerana berjaga."],
		["有你们在，夜里不怕。", "With you here, the night holds no fear.", "Ada kamu, malam pun tak takut."],
	],
	"visitor": [
		["这地方真美。", "What a lovely place.", "Cantik sungguh tempat ini."],
		["回去要讲给家里人听。", "I'll tell them all about it at home.", "Balik nanti saya cerita pada orang rumah."],
		["水这么清，看得见鱼。", "The water's so clear you can see the fish.", "Air jernih, nampak ikan."],
		["再多留一天就好了。", "I wish we could stay another day.", "Kalaulah boleh tinggal sehari lagi."],
	],
	"guide": [
		["请跟我来，小心脚下。", "This way, please. Mind your step.", "Ikut saya. Jaga langkah."],
		["这地方的故事，说来话长。", "There's a long story to this place.", "Tempat ini panjang ceritanya."],
		["看那边，最好看的在那儿。", "Look there. That's the best of it.", "Tengok sana. Itu yang paling cantik."],
		["人都到齐了吗？", "Is everybody here?", "Semua dah ada?"],
	],
	# (a family of the kampung out at the water)
	"outing": [
		["水不冷，下来吧！", "The water's fine. Come in!", "Air tak sejuk. Marilah!"],
		["别游太远！", "Not too far out!", "Jangan berenang jauh sangat!"],
		["今天不干活，只玩水。", "No work today. Only splashing.", "Hari ini tak kerja. Main air saja."],
	],
	"to_visitor": [
		["欢迎来我们甘榜！", "Welcome to our kampung!", "Selamat datang ke kampung kami!"],
		["从哪儿来的呀？", "Where have you come from?", "Datang dari mana?"],
		["渴了，井在那边。", "If you're thirsty, the well is that way.", "Kalau dahaga, perigi di sana."],
	],
}
