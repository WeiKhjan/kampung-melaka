class_name Kisah
extends RefCounted
## The kampung's own story: six short chapters about a handful of its people, with a beginning and an end.
## A boat a father left half built, a child who has never seen the ships, two houses that do not speak and an old
## song with its ending lost; in the last chapter they come together in one evening by the water.
##
## Its people are the player's own villagers (cast), known by their number as in Hayat. A chapter opens by itself
## when the kampung has grown a little and a morning or two have gone by since the last one. Then:
##   * a scene is SEEN in the village, with those people in it (Festival's stage, as Threads uses it). The camera goes
##     there the first time, if the player lets it (Moments, Prefs.auto_cam);
##   * a page tells it in a few lines and asks one thing, with two good answers (KisahUI);
##   * what was chosen is seen happening, is written in the chronicle, and comes back in the last evening.
## There is no clock on any of it: a chapter that is not answered is staged again each day and waits. Nothing here
## changes what the kampung makes, eats or owns. Should one of its people die or leave, somebody takes their part
## (hand-over) and the pages already told keep the old name. Not in a short run (Cabaran).
##
## Every text is [中文, English, Bahasa Melayu]. {t} the boatbuilder, {k} the child, {e} the elder, {a} and {b} the
## two neighbours; {t:he} {t:him} {t:his} {t:He} and {t:ta} (他/她) follow whoever has the part. Everyday matters
## only: nothing here speaks for a faith. For a native reader of each language to go over.
## A save without it loads as before: the story then simply has not begun.

const N := 6
const ROLES := ["t", "k", "e", "a", "b"]
## Who must be there for a chapter to open.
const NEED := [["t"], ["t", "k", "e"], ["a", "b", "e"], ["e", "b", "k"], ["t", "a", "b", "k", "e"], ["t", "a", "b", "k", "e"]]
const POP := [4, 6, 8, 10, 12, 14]   # villagers the kampung should have for each chapter...
const PATIENCE := 6                  # ...or so many days since the last one: it comes all the same
const FIRST_DAY := 2
const GAP := 2                       # days from one chapter to the next
const LED_DAYS := 2                  # so long an answer waits for one of its people whom the player is walking as
const OWE_DAYS := 1                  # an answer that found no free hour for so many days takes its hours first, as the last evening does
const WINDOWS := [[0.1, 0.2], [0.3, 0.42], [0.505, 0.6]]   # the hours a chapter that waits is staged in, each day
const EVENING := [0.5, 0.62]
const KEY := "kisah"
const BOAT := [["海鸟号", "the Seabird", "Burung Laut"], ["晨光号", "the Morning Light", "Seri Pagi"]]
const VOICE := [["laugh", 0.4], ["children_laugh", 0.45], ["clap", 0.35]]

const BACK := PI
const RIGHT := PI * 0.5
const LEFT := -PI * 0.5

## The chapters. "open": what is told when it begins; "ask" and the two "ways" [label, what comes of it].
const CH := [
	{"t": ["半条船", "The Half-Built Boat", "Perahu Separuh Siap"],
		"open": [
			"河岸上搁着半条船。龙骨是{t}的父亲安下的，船板还没钉上，人就走了。每天傍晚，{t}都到岸边来，拿起斧子，看看父亲留下的墨线，又把斧子放下。「这么瘦的船，母鸡打个喷嚏都要翻，」{t:ta}说，「可这是阿爸画的线。」",
			"On the bank stands half a boat. {t}'s father laid its keel, and did not live to see the planks go on. Every evening {t} comes down, picks up the adze, looks at the old chalk lines, and puts the adze down again. “A boat that slender would tip over if a hen sneezed,” {t:he} says. “But they are Father's lines.”",
			"Di tebing itu terletak separuh perahu. Lunasnya dipasang oleh ayah {t}, yang pergi dahulu sebelum papannya sempat dipaku. Setiap petang {t} turun ke tebing, mengangkat beliung, merenung garis kapur peninggalan ayahnya, lalu meletakkan beliung itu semula. “Perahu selangsing ini, ayam bersin pun boleh terbalik,” katanya. “Tapi ini garis Ayah.”"],
		"ask": ["你想对{t}说什么？", "What would you tell {t}?", "Apa yang hendak dikatakan kepada {t}?"],
		"ways": [
			[["照你父亲画的造", "Build it as your father drew it", "Buatlah seperti lukisan ayahmu"],
				["{t}照着墨线，一分不差。船身瘦得像一条针鱼。「那我只好不让母鸡上船了，」{t:ta}说。刨子唱了一下午的歌。",
				"{t} follows the chalk, line for line. The hull comes out as lean as a needlefish. “Then I shall just have to keep hens off it,” {t:he} says, and the plane sings all afternoon.",
				"{t} mengikut garis kapur itu satu demi satu. Badan perahu menjadi selangsing ikan todak. “Nampaknya ayam memang tak boleh naik,” katanya, dan ketamnya berlagu sepanjang petang."]],
			[["造宽一点，给大家坐", "Build it a little wider, for all of us", "Lebarkan sedikit, untuk kita semua"],
				["{t}擦掉一条线，只擦一条，往外挪了一掌宽。「阿爸老说，甘榜的人越来越胖，」{t:ta}说。天黑以前，第一块船板钉上了。",
				"{t} rubs out one line, only one, and draws it a hand wider. “Father always said this kampung was getting fatter,” {t:he} says. The first plank goes on before dusk.",
				"{t} memadam satu garis, satu sahaja, lalu melukisnya semula selebar tapak tangan ke luar. “Ayah selalu kata orang kampung ini makin gemuk,” katanya. Sebelum senja, papan pertama sudah terpasang."]]]},
	{"t": ["没见过大船的孩子", "The Child Who Had Never Seen a Ship", "Budak yang Belum Pernah Melihat Kapal"],
		"open": [
			"{k}在刨花堆上坐了三天，问了三天。中国帆船有多大？比议事厅还大吗？船上有没有厨房？{t}的答案用完了，耐心也快用完了。{k}还从没见过那些大船：河口太远，腿太短，大人又都没空。",
			"{k} has sat on the wood shavings for three days, asking questions. How big is a junk? Bigger than the hall? Does a ship have a kitchen? {t} has run out of answers and nearly out of patience. {k} has never once seen the great ships: the river mouth is a long way for short legs, and the grown-ups are all busy.",
			"Sudah tiga hari {k} duduk di atas tatal kayu sambil bertanya. Besar mana jong itu? Lebih besar daripada balai? Kapal ada dapur atau tidak? Jawapan {t} sudah habis, sabarnya pun hampir habis. {k} belum pernah sekali pun melihat kapal besar: kuala itu jauh bagi kaki yang pendek, dan orang dewasa semuanya sibuk."],
		"ask": ["谁带{k}去看海？", "Who should show {k} the sea?", "Siapa yang patut membawa {k} melihat laut?"],
		"ways": [
			[["{t}：扛在肩上，走到河口", "{t}: shoulder-high, to the river mouth", "{t}: dijulang di bahu ke kuala"],
				["{t}嘴上抱怨了几句，还是把{k}举上了肩头。两人天黑才回来，孩子数帆数得嗓子都哑了，{t}的脖子也硬了。「十一艘，」{k}说，「有一艘真的有厨房。」",
				"{t} grumbles, then lifts {k} up. They come back at dusk, the child hoarse from counting sails and {t} with a stiff neck. “Eleven,” says {k}. “And one did have a kitchen.”",
				"{t} merungut dahulu, kemudian menjulang {k} ke bahu. Senja baru mereka pulang: si kecil serak kerana mengira layar, {t} pula lenguh tengkuk. “Sebelas,” kata {k}. “Dan satu memang ada dapur.”"]],
			[["{e}：坐在水边，讲船的故事", "{e}: stories of the ships, by the water", "{e}: cerita kapal di tepi air"],
				["{e}让{k}在岸边坐好，讲起{e:ta}年轻时见过的船：船头画着眼睛的中国帆船，船板用绳子缝起来的阿拉伯船。{k}听得张大了嘴，飞进去一只苍蝇，谁也没发现。",
				"{e} sits {k} down on the bank and tells of the ships of {e:his} young days: the junk with eyes painted on its bow, the dhow with planks sewn together with rope. {k} listens with an open mouth. A fly goes in; nobody notices.",
				"{e} mendudukkan {k} di tebing lalu bercerita tentang kapal zaman mudanya: jong yang bermata di haluan, kapal dari Tanah Arab yang papannya dijahit dengan tali. {k} mendengar dengan mulut ternganga. Seekor lalat masuk; tiada siapa perasan."]]]},
	{"t": ["两家人，一个菠萝蜜", "Two Houses and One Jackfruit", "Dua Rumah, Sebiji Nangka"],
		"open": [
			"{a}和{b}是隔壁邻居，从旱季起就没说过话。菠萝蜜树长在{a}这边，最好的那个果子却挂到{b}那边去了。谁也不肯摘，谁也不让对方摘。今天它自己掉了下来，不偏不倚，正落在两家中间。现在两个人都在使劲扫院子，谁也不看它一眼。",
			"{a} and {b} live a fence apart and have not spoken since the dry season. The jackfruit tree grows on {a}'s side; its best fruit hangs over {b}'s. Neither will pick it, and neither will let the other. Today it fell by itself, exactly on the line, and now two people are sweeping their yards very hard and not looking at it.",
			"{a} dan {b} berjiran selang sepagar, dan sudah tidak bertegur sapa sejak musim kemarau. Pokok nangka itu tumbuh di sebelah {a}; buahnya yang paling elok tergantung di sebelah {b}. Seorang tak mahu memetik, seorang lagi tak mahu membiarkan. Hari ini buah itu gugur sendiri, betul-betul di atas sempadan, dan kini dua orang sedang menyapu halaman bersungguh-sungguh tanpa menoleh ke arahnya."],
		"ask": ["这个菠萝蜜怎么办？", "What is to be done with the jackfruit?", "Hendak diapakan nangka itu?"],
		"ways": [
			[["铺一张席，两家一起剥", "Open it on one mat, for both houses", "Belah di atas satu tikar, untuk dua rumah"],
				["一张草席铺在篱笆边上，菠萝蜜在席子中间剖开。{a}坐一头，{b}坐另一头，各剥各的，金黄的果肉在叶子上堆成两座小山。两个人还是一句话没说。可是满手都粘糊糊的，谁还板得起脸呢。",
				"A mat is spread right on the line and the fruit is opened in the middle of it. {a} sits at one end, {b} at the other, each pulling out the golden pieces and piling them on a leaf. They still have not said a word. But it is hard to stay cross with sticky fingers.",
				"Sehelai tikar dibentang betul-betul di atas sempadan, dan nangka itu dibelah di tengah-tengahnya. {a} duduk di satu hujung, {b} di hujung yang lain, masing-masing mengopek ulas yang kuning keemasan dan melonggokkannya di atas daun. Sepatah kata pun belum terucap. Tetapi dengan jari yang melekit-lekit, payah juga hendak terus bermasam muka."]],
			[["请{e}来说句话", "Let {e} have a word with them", "Minta {e} menegur mereka"],
				["{e}看看菠萝蜜，又看看这两个人。「我小时候，」{e:ta}说，「家里也这样吵过一回。谁赢了我忘了，只记得那天大家都饿着。」{a}先笑了出来。{b}说自己那是咳嗽。",
				"{e} looks at the fruit, then at the two of them. “When I was small,” {e:he} says, “we had a quarrel just like this. I forget who won. I remember we were all hungry.” {a} laughs first. {b} says it was a cough.",
				"{e} memandang nangka itu, kemudian memandang mereka berdua. “Masa aku kecil dulu,” katanya, “kami pun pernah bergaduh begini. Siapa menang, aku sudah lupa. Yang aku ingat, hari itu semua orang lapar.” {a} yang ketawa dahulu. Kata {b}, dia cuma terbatuk."]]]},
	{"t": ["没有结尾的歌", "The Song With No Ending", "Lagu yang Tiada Hujungnya"],
		"open": [
			"{e}一边拣米一边哼歌，是{e:ta}母亲唱过的调子，唱的是一条船在天亮时回家。每次都哼到同一个地方就停了。「后面还有一整段呢，」{e:ta}说，「跟我的牙一起，不知掉到哪里去了。」孩子们已经把前半首背熟了，{e}停在哪里，他们也停在哪里。",
			"{e} hums while sorting the rice: a tune {e:his} mother sang, about a boat coming home at first light. It always stops at the same place. “There was more,” {e:he} says. “A whole verse. It went off somewhere with my teeth.” The children know the first half by heart now, and stop where {e} stops.",
			"{e} bersenandung sambil memilih beras: lagu yang selalu dinyanyikan ibunya dahulu, tentang perahu yang pulang ketika fajar. Lagu itu selalu terhenti di tempat yang sama. “Ada lagi sambungannya,” katanya. “Serangkap penuh. Entah ke mana perginya, sama-sama hilang dengan gigi aku.” Kanak-kanak sudah hafal separuh yang pertama, dan berhenti di tempat {e} berhenti."],
		"ask": ["剩下的半首歌，会在哪里？", "Where might the rest of the song be?", "Di mana agaknya sambungan lagu itu?"],
		"ways": [
			[["到码头问问船上的人", "Ask the sailors at the landing", "Tanya anak kapal di pangkalan"],
				["商船上的一位老水手歪着头听完，接着就把它哼到了底。在他的家乡，这是一首划船歌，词不一样，调子却连最后一个转弯都相同。{e}让他唱了三遍，付给他一串香蕉。",
				"An old sailor off a trading boat tilts his head, then hums it straight through. Where he comes from it is a rowing song, with other words, but the tune is the same down to the last turn. {e} makes him sing it three times, and pays him in bananas.",
				"Seorang kelasi tua dari kapal dagang memasang telinga, lalu menyenandungkannya sampai habis. Di negerinya itu lagu berdayung, seni katanya lain, tetapi iramanya sama hingga ke lenggok yang terakhir. {e} menyuruhnya menyanyi tiga kali, dan membayarnya dengan sesikat pisang."]],
			[["在甘榜里挨家挨户问", "Ask from door to door in the kampung", "Tanya dari rumah ke rumah"],
				["谁也不会，直到有人听见{b}晾衣服的时候在哼它。那是{b}的外婆从海那边带来的摇篮曲，词不一样，调子却连最后一个转弯都相同。说不清是谁先有的。两个人合唱了两遍，各唱各的词。",
				"Nobody knows it, until {b} is heard humming it over the washing: a lullaby from {b}'s grandmother, who came from across the sea, with other words but the same tune down to the last turn. Neither can say whose it was first. They sing it through together, twice, each in their own words.",
				"Tiada siapa yang tahu, sehinggalah {b} terdengar menyenandungkannya sambil menyidai kain: lagu dodoi daripada nenek {b}, yang datang dari seberang laut, seni katanya lain tetapi iramanya sama hingga ke lenggok yang terakhir. Entah siapa yang empunya dahulu. Mereka menyanyikannya berdua, dua kali, masing-masing dengan seni kata sendiri."]]]},
	{"t": ["众人的手", "Many Hands", "Ramai Tangan"],
		"open": [
			"船身造好了，一个人却怎么也推不动。{t}使劲推，船一动不动。这时{a}扛着一根滚木走下河岸，{b}拿着一捆绳子也来了，两人都装作没看见对方。{k}提着一罐漆，还带来一个问题：船下水以前，船头得先写上名字。这谁都知道。",
			"The hull is finished, and far too heavy for one. {t} pushes; the boat does not care. Then {a} comes down the bank with a roller log, and {b} with a rope, each pretending not to have seen the other. {k} has a pot of paint and a question: a boat needs a name on her bow before she touches water. Everybody knows that.",
			"Badan perahu sudah siap, dan terlalu berat untuk seorang. {t} menolak; perahu itu buat tak tahu. Kemudian {a} turun ke tebing memikul kayu galang, dan {b} membawa segulung tali, masing-masing berpura-pura tidak nampak yang seorang lagi. {k} pula datang dengan setempurung cat dan satu soalan: sebelum mencecah air, perahu mesti bernama di haluannya. Semua orang tahu itu."],
		"ask": ["让谁给船起名字？", "Who shall name the boat?", "Siapa yang menamakan perahu ini?"],
		"ways": [
			[["{k}：等得最久的人", "{k}, who waited longest", "{k}, yang paling lama menunggu"],
				["「海鸟号，」{k}脱口而出，这名字已经准备了好多天。字写得很大，还有点往下歪。{a}和{b}一左一右扶着船，异口同声地说，这孩子写得比他们俩都好。",
				"“Burung Laut,” says {k} at once, having had it ready for many days: the Seabird. The letters come out large and slightly downhill. {a} and {b} hold the boat steady from either side, and agree, out loud, that the child paints better than either of them.",
				"“Burung Laut,” kata {k} serta-merta, kerana nama itu sudah lama tersimpan. Hurufnya besar-besar dan senget sedikit ke bawah. {a} dan {b} memegang perahu dari kiri dan kanan, dan bersetuju, dengan suara yang jelas, bahawa tulisan budak itu lebih elok daripada tulisan mereka berdua."]],
			[["{e}：用那首歌的名字", "{e}, after the song", "{e}, sempena lagu itu"],
				["{e}想都不用想。「晨光号，」{e:ta}说，就是歌里那条天亮回家的船。{e}一笔一笔地教，{k}一笔一笔地写。{a}和{b}一左一右扶着船，高高兴兴地争论那字到底正不正。",
				"{e} does not need to think. “Seri Pagi,” {e:he} says: Morning Light, for the boat in the song that comes home at dawn. {e} spells, {k} paints. {a} and {b} hold the boat steady from either side and argue, quite happily, about whether it is straight.",
				"{e} tidak perlu berfikir. “Seri Pagi,” katanya: perahu dalam lagu itu, yang pulang ketika fajar. {e} mengeja, {k} menulis. {a} dan {b} memegang perahu dari kiri dan kanan sambil bertengkar, dengan senang hati, sama ada tulisannya lurus atau tidak."]]]},
	{"t": ["那一个傍晚", "One Evening", "Pada Suatu Petang"],
		"open": [
			"船架在滚木上，船头写着名字，万事齐备。没有人去通知，消息却传遍了：今晚下水。有人在抖草席，有人在数碗。同一条船缝，{t}已经检查了四遍；{k}从早上到现在还没坐下来过。",
			"The boat stands ready on her rollers, her name on the bow. Word has gone round without anybody sending it: tonight she goes into the water. Mats are being shaken out. Somebody is counting bowls. {t} has checked the same seam four times, and {k} has not sat down since morning.",
			"Perahu sudah di atas galang, namanya di haluan. Khabar tersebar tanpa sesiapa menyampaikannya: malam ini perahu turun ke air. Tikar dikibas. Ada yang mengira mangkuk. {t} sudah empat kali memeriksa sambungan papan yang sama, dan {k} belum duduk sejak pagi."],
		"ask": ["这个傍晚怎么开始？", "How shall the evening begin?", "Bagaimana petang ini hendak dimulakan?"],
		"ways": [
			[["先沿岸点灯，再下水", "Lamps along the bank, then the launch", "Pelita di sepanjang tebing dahulu"],
				["一盏灯亮了，又一盏，直到整条河岸都亮起来，水里又映出一条。",
				"One lamp is lit, then another, until the whole bank glows and the water doubles it.",
				"Sebuah pelita dinyalakan, kemudian sebuah lagi, hingga seluruh tebing bercahaya dan air menggandakannya."]],
			[["先一起吃饭，再下水", "Supper together first, then the launch", "Makan bersama dahulu"],
				["草席一张接一张铺开，各家带着自己的饭菜来，坐在一起吃：谁也不会饿着肚子去河边。",
				"The mats are laid end to end and every house brings its own supper to eat side by side: nobody goes down to the water hungry.",
				"Tikar dibentang sambung-menyambung dan setiap rumah membawa bekal sendiri untuk dimakan bersebelahan: tiada siapa turun ke air dengan perut kosong."]]]},
]

## The last page: one line for each of the first four choices, as it was seen that evening. {n} is the boat.
const LAST := [
	[["{n}瘦得像一条针鱼，滑进水里，稳稳当当，没有翻。母鸡也没来。", "Into the water went {n}, lean as a needlefish, and did not tip. No hen came near.", "{n} meluncur ke air, selangsing ikan todak, dan tidak terbalik. Ayam pun tidak datang."],
		["{n}又宽又稳地滑进水里，想上船的孩子都坐得下。孩子们全都想上船。", "Into the water went {n}, broad and steady, with room for every child who asked. They all asked.", "{n} meluncur ke air, lebar dan tenang, muat untuk semua budak yang mahu naik. Semuanya mahu naik."]],
	[["{k}站在船头数灯，就像数帆一样。", "{k} stood in the bow and counted the lamps as if they were sails.", "{k} berdiri di haluan mengira pelita, seperti mengira layar."],
		["{k}坐在{e}身边，给更小的孩子讲船头画着眼睛的船。", "{k} sat by {e} and told the smaller ones about ships with eyes.", "{k} duduk di sisi {e}, bercerita kepada budak yang lebih kecil tentang kapal yang bermata."]],
	[["{a}和{b}同坐一张席，中间又是一个菠萝蜜，剥到最后，总算说上了几句话。", "{a} and {b} shared one mat with a jackfruit between them again and, by the end of it, a few words.", "{a} dan {b} duduk setikar, sebiji nangka sekali lagi di tengah-tengah, dan pada penghujungnya, bertukar sepatah dua kata."],
		["{a}和{b}肩并肩拉着绳子，什么事都意见不合，松手的时候却分秒不差。", "{a} and {b} stood shoulder to shoulder on the rope, disagreeing about everything, and let go at the same moment.", "{a} dan {b} menarik tali bahu-membahu, berselisih tentang segala-galanya, tetapi melepaskan tali serentak."]],
	[["{e}把歌唱到了底，连老水手的那一段也唱了，全甘榜当场就学会了。", "{e} sang the song to its end, the old sailor's verse and all, and the kampung learnt it on the spot.", "{e} menyanyikan lagu itu sampai habis, termasuk rangkap kelasi tua itu, dan seluruh kampung menghafalnya di situ juga."],
		["{e}和{b}把歌唱到了底，各唱各的词，听起来却是同一首歌。", "{e} and {b} sang the song to its end, each in their own words, and it came out one song.", "{e} dan {b} menyanyikan lagu itu sampai habis, masing-masing dengan seni kata sendiri, namun yang terdengar hanya satu lagu."]],
]
## (where there is no water by her: the first line of the evening)
const LAST_DRY := [
	["{n}瘦得像一条针鱼，稳稳地架在滚木上，灯火里看着已经像在水上了。母鸡也没来。", "There stood {n} on her rollers, lean as a needlefish, looking afloat already in the lamplight. No hen came near.", "{n} tegak di atas galangnya, selangsing ikan todak, dan dalam cahaya pelita kelihatan seperti sudah terapung. Ayam pun tidak datang."],
	["{n}又宽又稳地架在滚木上，想上船的孩子都坐得下。孩子们全都想上船。", "There stood {n} on her rollers, broad and steady, with room for every child who asked. They all asked.", "{n} tegak di atas galangnya, lebar dan tenang, muat untuk semua budak yang mahu naik. Semuanya mahu naik."]]
const LAST_END := ["后来灯油烧尽了，大家各自回家。第二天早上，船还在那里。甘榜也在。", "Then the lamps burned low and everybody went home. In the morning the boat was still there. So was the kampung.", "Kemudian pelita pun malap dan semua orang pulang. Pagi esoknya perahu itu masih di situ. Kampung pun begitu."]
const LAST_GONE := ["有一盏灯是为{x}留着的。", "One lamp was left burning for {x}.", "Sebuah pelita dibiarkan menyala untuk {x}."]

## Somebody's part passes to another: {x} who had it, {y} who takes it up.
const PASS := {
	"t": ["{x}不在了，船停了一阵子。后来{y}拿起了搁在原地的斧子。", "{x} is no longer with us, and the boat stood still a while. Then {y} picked up the adze where it lay.", "{x} sudah tiada, dan perahu itu terbiar seketika. Kemudian {y} mengangkat beliung yang ditinggalkan."],
	"a": ["{x}不在甘榜了。院子那一头的位置，如今由{y}接了下来。", "{x} is no longer in the kampung. {y} has stepped into the place by the fence.", "{x} sudah tiada di kampung ini. Tempatnya di tepi pagar kini diambil oleh {y}."],
	"k": ["{x}不在甘榜了。现在轮到{y}来问问题，问得更多。", "{x} is no longer in the kampung. Now {y} asks the questions, and has more of them.", "{x} sudah tiada di kampung ini. Kini {y} pula yang bertanya, dan soalannya lebih banyak."],
	"e": ["{x}不在了。{y}记得{x}怎么唱那首歌，接着唱下去。", "{x} is no longer with us. {y} remembers the song as {x} sang it, and sings it on.", "{x} sudah tiada. {y} masih ingat cara {x} menyanyikan lagu itu, lalu menyambungnya."],
}
const GROWN := ["{k}已经长大了，可是一看见帆影，还是会跑到岸边去。", "{k} has grown up since, but still runs to the bank whenever a sail shows.", "{k} kini sudah dewasa, tetapi masih berlari ke tebing setiap kali ternampak layar."]

## The few words of the interface that are the story's own.
const UIT := {
	"story": ["甘榜的故事", "The kampung's story", "Kisah kampung"],
	"chapter": ["第%d章 · %s", "Chapter %d · %s", "Bab %d · %s"],
	"new": ["故事 · %s", "A story · %s", "Kisah · %s"],
	"see": ["去看看", "Go and see", "Pergi lihat"],
	"chose": ["你选了：%s", "You chose: %s", "Pilihan anda: %s"],
	"next_day": ["下一章，过一两个早晨就来。", "The next chapter comes in a morning or two.", "Bab seterusnya tiba selepas satu dua pagi."],
	"next_grow": ["下一章，等甘榜再热闹一点就来。", "The next chapter comes when the kampung has grown a little.", "Bab seterusnya tiba apabila kampung bertambah ramai sedikit."],
	"waits": ["有一章在等你，不着急。", "A chapter is waiting for you. No hurry.", "Satu bab sedang menunggu. Tidak perlu tergesa-gesa."],
	"tonight": ["下一个天晴的傍晚，到水边去。", "On the next fine evening, down by the water.", "Pada petang cerah yang berikut, di tepi air."],
	"evening": ["那个傍晚到了：到水边去看看。", "The evening has come: down by the water.", "Petang itu sudah tiba: mari ke tepi air."],
	"led": ["等%s回来再接着讲：你正带着这个人散步呢。", "It goes on when %s is back: you are out walking as them.", "Kisah bersambung apabila %s pulang: anda sedang berjalan sebagainya."],
	"soon": ["这里的故事还没开始，快了。", "The story here has not begun yet. Soon.", "Kisah di sini belum bermula. Tidak lama lagi."],
	"end": ["讲完了", "The end", "Tamat"],
	"kept": ["故事讲完了，是第%d天的事。这本书会一直留着它。", "The story is told; it ended on day %d. The book keeps it.", "Kisah ini sudah tamat pada hari ke-%d. Buku ini menyimpannya."],
}

var g: Game
var ch := 0                 # the chapter that is open, or the next to come (N: all told)
var ph := "wait"            # "wait" for the next chapter, "open" one is waiting for an answer, "end" it is over
var day := -99              # the day of the last step
var picks: Array = []       # the way chosen in each chapter told (0 or 1)
var cast := {}              # part -> [the person's number, their name as the chronicle writes it (Story.who)]
var names: Array = []       # for each chapter told: {part: name} as it was then
var passes: Array = []      # [chapter, part, who had it, who has it now]
var grown := false          # the child of the story has come of age since
var owe := -1               # the chapter whose answer has still to be seen happening (-1: none)
var owe_day := -99
var dock: Array = []        # where the boat stands: [x, z, towards the water x, z]
var shown := false          # the open chapter has been staged once (and pointed out)
var read := true            # the page that waits has been opened
var end_day := -1
var forced := ""            # --kisah=<chapter 1-6>[+]: that chapter is open from the first moment (+: its second scene)
var played := 0             # how many answers have been seen happening (review)
var told := 0               # how often a chapter has been pointed out (review)
var _boat: MeshInstance3D
var _boat_key := ""
var _dock_day := -1
var _rider: Agents.Unit    # whoever stands in the boat just now
var _go_t := -1.0           # the launch: the scene's time at which she begins to move (-1: not yet)
var _retry := false         # a scene could not begin just now: its hours are tried again (tick)
var _early := false        # the evening was planned before the day's shows
var _slide := 1.0           # the launch: 0 on the rollers, 1 afloat
var _on: Array = []         # our scenes that are on: [act, the act's time at which it is next heard]
var _t := 0.0
var _v: Festival.Venue      # the frame the scene being built stands in
var _spot := Vector2.ZERO
var _dir := Vector2(0, 1)
var _side := Vector2(1, 0)
var _face := 0.0
static var _meshes := {}

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	ch = 0
	ph = "wait"
	day = -99
	picks = []
	cast = {}
	names = []
	passes = []
	grown = false
	owe = -1
	owe_day = -99
	dock = []
	shown = false
	read = true
	end_day = -1
	_slide = 1.0
	_go_t = -1.0
	_early = false
	_on = []
	_unplan()
	_boat_refresh()

func save() -> Dictionary:
	return {"v": 1, "ch": ch, "ph": ph, "day": day, "picks": picks, "cast": cast, "names": names, "passes": passes, "grown": grown,
		"owe": owe, "owe_day": owe_day, "dock": dock, "shown": shown, "read": read, "end": end_day}

func load_from(d: Dictionary) -> void:
	clear()
	ch = clampi(_num(d.get("ch")), 0, N)
	ph = str(d.get("ph", "wait"))
	var pk: Variant = d.get("picks")
	if typeof(pk) == TYPE_ARRAY:
		for e: Variant in pk:
			picks.append(clampi(_num(e), 0, 1))
	var ca: Variant = d.get("cast")
	if typeof(ca) == TYPE_DICTIONARY:
		for r: Variant in ca:
			var e: Variant = ca[r]
			if ROLES.has(r) and typeof(e) == TYPE_ARRAY and (e as Array).size() >= 2 and _name(str(e[1])) != "":
				cast[r] = [_num(e[0]), str(e[1])]
				if (e as Array).size() >= 4:
					(cast[r] as Array).append_array([_num(e[2]), _num(e[3])])
	var nm: Variant = d.get("names")
	if typeof(nm) == TYPE_ARRAY:
		for e: Variant in nm:
			var o := {}
			if typeof(e) == TYPE_DICTIONARY:
				for r: Variant in e:
					if ROLES.has(r) and _name(str(e[r])) != "":
						o[r] = str(e[r])
			names.append(o)
	var pa: Variant = d.get("passes")
	if typeof(pa) == TYPE_ARRAY:
		for e: Variant in pa:
			if typeof(e) == TYPE_ARRAY and (e as Array).size() == 4 and PASS.has(_pass_key(str(e[1]))) and _name(str(e[2])) != "" and _name(str(e[3])) != "":
				passes.append([_num(e[0]), str(e[1]), str(e[2]), str(e[3])])
	# (a save that was cut short: only as many chapters as were both chosen and written down are told)
	var done := mini(picks.size(), names.size())
	if ph == "end" and done < N:
		ph = "wait"
	if ph != "end":
		ch = mini(ch, done)
	if ph != "wait" and ph != "open" and ph != "end":
		ph = "wait"
	picks.resize(mini(done, ch if ph != "end" else N))
	names.resize(picks.size())
	if ph == "open" and not _cast_ok(ch):
		ph = "wait"
	day = _num(d.get("day")) if d.has("day") else -99
	grown = bool(d.get("grown", false))
	owe = _num(d.get("owe")) if d.has("owe") else -1
	if owe < 0 or owe >= picks.size():
		owe = -1
	if ch >= N and ph != "end":
		owe = N - 1   # (all answered: the evening is still to come)
	owe_day = _num(d.get("owe_day"))
	var dk: Variant = d.get("dock")
	if typeof(dk) == TYPE_ARRAY and (dk as Array).size() == 4:
		dock = [float(dk[0]), float(dk[1]), float(dk[2]), float(dk[3])]
	shown = bool(d.get("shown", false))
	read = bool(d.get("read", true))
	end_day = _num(d.get("end")) if d.has("end") else -1

static func _num(v: Variant) -> int:
	return int(v) if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT else 0

static func _pass_key(r: String) -> String:
	return "a" if r == "b" else r

# ---------- names and words ----------

static func tx(a: Array) -> String:
	return a[L.lang]

static func ui(key: String, args: Array = []) -> String:
	var s: String = UIT[key][L.lang]
	return s % args if not args.is_empty() else s

## A name as the chronicle keeps it ("n:<community>:<woman>:<which name>"), in words: "" if it is none.
static func _name(tok: String) -> String:
	var p := tok.split(":")
	if p.size() == 4 and p[0] == "n" and Life.NAMES.has(p[1]):
		return Life.name_of(p[1], int(p[2]) == 1, int(p[3]))
	return ""

static func _fem(tok: String) -> bool:
	return tok.get_slice(":", 2) == "1"

## Who has each part now, by name.
func toks() -> Dictionary:
	var o := {}
	for r: String in cast:
		o[r] = str(cast[r][1])
	return o

## The names a chapter is told with: those of its day if it has been told, otherwise today's.
func names_of(c: int) -> Dictionary:
	return names[c] if c < names.size() else toks()

## A text with the names and the little words that follow them put in.
static func fill(s: String, who: Dictionary) -> String:
	for r: String in who:
		var tok := str(who[r])
		var nm := _name(tok)
		if nm == "":
			nm = tok   # (the boat's name, as it is)
		s = s.replace("{%s}" % r, nm)
		if s.contains("{%s:" % r):
			var f := _fem(tok)
			for e: Array in [["he", "she"], ["He", "She"], ["him", "her"], ["his", "her"], ["His", "Her"], ["ta", "ta"]]:
				s = s.replace("{%s:%s}" % [r, e[0]], ("她" if f else "他") if e[0] == "ta" else str(e[1] if f else e[0]))
	return s

func title(c: int) -> String:
	return tx(CH[c]["t"])

func head(c: int) -> String:
	return ui("chapter", [c + 1, title(c)])

func boat_name() -> String:
	return tx(BOAT[int(picks[4])]) if picks.size() > 4 else ""

func way_label(c: int, w: int) -> String:
	return fill(tx(CH[c]["ways"][w][0]), names_of(c))

## What was handed over, and to whom, as the chapter `c` began (or later, with c = -1: all of it).
func pass_lines(c: int) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Array in passes:
		if c < 0 or int(e[0]) == c:
			out.append(fill(tx(PASS[_pass_key(str(e[1]))]), {"x": e[2], "y": e[3]}))
	return out

## The page of a chapter: what is told as it opens and, once answered, what came of it.
func page(c: int) -> String:
	var who := names_of(c)
	var parts := pass_lines(c)
	if c == ch and ph == "open" and grown and NEED[c].has("k") and c > 0:
		parts.append(fill(tx(GROWN), who))
	parts.append(fill(tx(CH[c]["open"]), who))
	if c < picks.size():
		parts.append(after(c))
	return "\n\n".join(parts)

func ask(c: int) -> String:
	return fill(tx(CH[c]["ask"]), names_of(c))

func after(c: int) -> String:
	return fill(tx(CH[c]["ways"][int(picks[c])][1]), names_of(c))

## The last page: the evening as the choices made it.
func last_page() -> String:
	if picks.size() < N:
		return ""
	var who := names_of(N - 1).duplicate()
	who["n"] = boat_name()
	var parts := PackedStringArray([after(N - 1)])
	var mid := PackedStringArray()
	for k in 4:
		var s := fill(tx(LAST[k][int(picks[k])] if k > 0 or _afloat() else LAST_DRY[int(picks[0])]), who)
		mid.append(s.substr(0, 1).to_upper() + s.substr(1))
	parts.append(" ".join(mid) if L.lang != 0 else "".join(mid))
	var gone := {}
	for e: Array in passes:
		gone[str(e[2])] = true
	for x: String in gone:
		parts.append(fill(tx(LAST_GONE), {"x": x}))
	parts.append(tx(LAST_END))
	return "\n\n".join(parts)

## A word of the chronicle (Story.word, "y:..."): c<chapter> its title and what was chosen, n the boat's name,
## p<k> the k-th hand-over.
func word(k: String) -> String:
	if k == "n":
		return boat_name()
	var n := int(k.substr(1))
	if k.begins_with("c") and n >= 0 and n < picks.size():
		return "%s — %s" % [title(n), way_label(n, int(picks[n]))]
	if k.begins_with("p") and n >= 0 and n < passes.size():
		return fill(tx(PASS[_pass_key(str(passes[n][1]))]), {"x": passes[n][2], "y": passes[n][3]})
	return "…"

## The story now, in a line, and what comes next: [title, line].
func status() -> Array:
	if ph == "end":
		return [ui("story"), ui("kept", [end_day])]
	if ph == "open":
		return [head(ch), ui("waits")]
	if owe >= 0 and led_one(owe) != null:
		return [head(owe), ui("led", [_name(str(cast[_role_of(led_one(owe))][1]))])]
	if owe == N - 1:
		return [head(N - 1), ui("tonight")]
	if ch == 0:
		return [ui("story"), ui("soon")]
	return [head(ch - 1), ui("next_grow" if g.pop < int(POP[ch]) and g.day - day >= GAP else "next_day")]

## Is there a page that waits for the player (the chip)?
func waiting() -> bool:
	return g.run == null and (ph == "open" or (ph == "end" and not read))

# ---------- its people ----------

func unit(r: String) -> Agents.Unit:
	return g.agents.by_pid(int(cast[r][0])) if cast.has(r) else null

## A part's holder as the save keeps them: [number, name, house, years (0 child, 1 grown, 2 old)]. The house and the
## years find a child or an elder again whose number a load did not keep.
func _entry(u: Agents.Unit) -> Array:
	return [u.pid, Story.who(u), g.blds.find(u.home) if u.home != null else -1, u.age]

func _role_of(u: Agents.Unit) -> String:
	for r: String in cast:
		if int(cast[r][0]) == u.pid:
			return r
	return ""

func _taken(u: Agents.Unit) -> bool:
	for r: String in cast:
		if int(cast[r][0]) == u.pid:
			return true
	return false

## Somebody for a part: null if nobody suits.
func _find(r: String, strict := false) -> Agents.Unit:
	var a := g.agents
	var hy := g.hayat
	var best: Agents.Unit = null
	var top := -1e9
	var pool: Array = a.kin if r == "k" else (a.kin + a.folk if r == "e" else a.folk)
	var ua := unit("a")
	var ue := unit("e")
	for u: Agents.Unit in pool:
		if u.gone or u.pid <= 0 or u.hero != "" or _taken(u) or (u.role != "villager" and u.role != "kin"):
			continue
		var s := -u.pid * 0.001   # (the same choice every time, all else being equal)
		match r:
			"k":
				if u.age != 0:
					continue
				s -= hy.years(u)   # the youngest: the longest a child
			"e":
				if u.age != 2:
					continue
				s += 5.0 if u.role == "kin" else 0.0
				s -= hy.years(u) * 0.05   # (not the one nearest their end)
			_:
				if u.age != 1:
					continue
				if r == "t" and u.work != null and u.work.id in ["jeti", "tukang", "balak", "pelabuhan"]:
					s += 3.0
				if r == "b" and ua != null:
					if u.home == ua.home:
						continue
					s += 3.0 if u.comm != ua.comm else 0.0
					s += 1.0 if ue != null and u.comm != ue.comm else 0.0
					if u.home != null and ua.home != null:
						s -= g.door(u.home).distance_to(g.door(ua.home)) * 0.2
				if (r == "a" or r == "b") and u.home == null:
					s -= 5.0
		if s > top:
			top = s
			best = u
	if best != null:
		return best
	# nobody of the right years: the oldest for the elder; for the child, after a wait, the youngest of the grown
	if r == "e" or (r == "k" and not strict and g.day - day >= PATIENCE):
		for u: Agents.Unit in a.folk:
			if u.gone or u.pid <= 0 or u.hero != "" or u.role != "villager" or _taken(u):
				continue
			var s := float(hy.years(u)) * (1.0 if r == "e" else -1.0)
			if s > top:
				top = s
				best = u
	return best

## Fills the parts a chapter needs. Whoever has gone is followed by another, and that is written down. True when
## every part has somebody, here or remembered.
func _casting(c: int) -> bool:
	_refill()
	for r: String in NEED[c] + (["k"] if c == 0 else []):   # (the child is there from the first day, if there is one)
		if cast.has(r):
			continue
		var u := _find(r, c == 0)
		if u != null:
			cast[r] = _entry(u)
	return _cast_ok(c)

## The person of a part who cannot be found by their number, though nobody of that number has died: the child or
## elder of the same house and the same years (a load may give them a new number).
func _same(r: String) -> Agents.Unit:
	var e: Array = cast[r]
	for rec: Dictionary in g.hayat.gone:
		if int(rec.get("pid", 0)) == int(e[0]):
			return null
	if e.size() < 4 or int(e[2]) < 0:
		return null
	var best: Agents.Unit = null
	for u: Agents.Unit in g.agents.kin:
		if not u.gone and not _taken(u) and g.blds.find(u.home) == int(e[2]) and u.age == int(e[3]):
			if best == null or Story.who(u) == str(e[1]):
				best = u
	return best

## Somebody new for each part whose holder has died or left: true if anything changed.
func _refill() -> bool:
	var any := false
	for r: String in ROLES:
		if not cast.has(r) or unit(r) != null:
			continue
		var same := _same(r)
		if same != null:   # (still here, under another number: no part is handed on while its person lives here)
			cast[r] = _entry(same)
			continue
		var u := _find(r)
		if u == null:
			continue
		var tok := Story.who(u)
		passes.append([mini(ch, N - 1), r, str(cast[r][1]), tok])
		g.story.note("kisah_pass", ["y:p%d" % (passes.size() - 1)])
		cast[r] = _entry(u)
		if r == "k":   # (it was the one before who had come of age)
			grown = u.age != 0
		any = true
	return any

func _cast_ok(c: int) -> bool:
	for r: String in NEED[c]:
		if not cast.has(r):
			return false
	return true

## Are enough of a chapter's people free to be seen in its scene (at least half of them)? Somebody the player is
## walking as is waited for, for LED_DAYS; after that the scene is played by the others (nobody is taken out of the
## player's hand).
func _cast_free(c: int, second := false) -> bool:
	var n := 0
	var patient := not second or g.day - owe_day < LED_DAYS
	for r: String in NEED[c]:
		var u := unit(r)
		if u != null and u.director == null and u.ill <= 0.0 and not (u.led and patient):
			n += 1
	return n * 2 >= (NEED[c] as Array).size()

## The one of a chapter's people whom the player is walking as just now (null: none of them).
func led_one(c: int) -> Agents.Unit:
	for r: String in NEED[clampi(c, 0, N - 1)]:
		var u := unit(r)
		if u != null and u.led:
			return u
	return null

## Once a second: has one of them gone, or the child grown up?
func _people() -> void:
	if ph == "end" or cast.is_empty():
		return
	var lost := false
	for r: String in cast:
		if unit(r) == null:
			lost = true
	var k := unit("k")
	if k != null and k.age != 0 and not grown and picks.size() > 0:
		grown = true
	if lost and _refill() and (ph == "open" or owe >= 0):
		plan()   # the scene is set again, with whoever has the part now
		g.changed.emit()

# ---------- the days ----------

func _fest() -> Festival:
	return g.fest

func _can_open() -> bool:
	if ch >= N or ph != "wait" or g.day < FIRST_DAY or g.day - day < GAP or owe >= 0:
		return false
	if g.pop < int(POP[ch]) and g.day - day < PATIENCE:
		return false
	return _casting(ch)

## At dawn, before the day's stories and shows are chosen (Festival._new_day): the last evening, once it is owed,
## takes its hours first. Everything else of ours waits until the others have theirs (plan_day).
func plan_evening() -> void:
	_early = false
	if owe >= 0 and (owe == N - 1 or g.day - owe_day >= OWE_DAYS) and forced == "":
		plan()
		for p: Array in _fest()._plan:
			if str(p[3]) == KEY:
				_early = true

func plan_day() -> void:
	if not _early:
		plan()
	_early = false

## Opens the next chapter if its time has come, and puts today's scenes into the day's plan: at dawn, after an
## answer and after a hand-over.
func plan() -> void:
	var f := _fest()
	if f == null or g.run != null:
		return
	_unplan()
	if forced != "":
		_force()
		return
	if ph == "end":
		return
	if _can_open():
		ph = "open"
		day = g.day
		shown = false
		read = false
		g.story.fresh += 1
	_boat_refresh()
	var th := f.threads
	if not th.quiet_day():
		return
	var h := f.hour()
	if owe >= 0:
		var c := owe
		for w: Array in _after_hours(c, h):   # (the first of them in which its people are free)
			# (what was chosen is always seen: the last evening, and an answer that has waited a day, do not wait for
			# an empty hour: a small thing elsewhere may go on beside them, but not a wedding, nor the eve of a great feast)
			if th.open_hours(w) or ((c == N - 1 or g.day - owe_day >= OWE_DAYS) and not f.tomorrow.get("major", false) and str(f.events.now.get("kind", "")) != "wedding"):
				f._plan.append([w[0], w[1], func() -> Festival.Act: return _begin(c, true), KEY, null, false])
	elif ph == "open":
		var c := ch
		for w: Array in WINDOWS:
			if float(w[1]) > h + 0.02 and th.open_hours(w):
				f._plan.append([w[0], w[1], func() -> Festival.Act: return _begin(c, false), KEY, null, false])

## The hours in which what was chosen may be seen today, the soonest first.
func _after_hours(c: int, h: float) -> Array:
	if c == N - 1:   # the evening is an evening
		return [[maxf(h, float(EVENING[0])), EVENING[1]]] if h < 0.56 else []
	var out: Array = []
	if h >= 0.08 and h < 0.56:
		out.append([h, minf(h + 0.1, 0.62)])
	for w: Array in WINDOWS:
		if float(w[0]) > h + (0.1 if h >= 0.08 else 0.0):
			out.append(w)
	return out

func _unplan() -> void:
	var f := _fest()
	if f == null:
		return
	f.end(KEY)
	_ashore()
	for k in range(f._plan.size() - 1, -1, -1):
		if str(f._plan[k][3]) == KEY:
			f._plan.remove_at(k)
	f._venue.erase("kisah_yard")
	_on = []

## The scene of a chapter, when its hour has come.
func _begin(c: int, second: bool) -> Festival.Act:
	var f := _fest()
	if c >= N:
		return null
	if g.sky.raining and forced == "" and c == N - 1 and second:
		_retry = true
		return null   # (the evening waits for a fine hour)
	if not second and (ph != "open" or c != ch):
		return null
	if second and c != owe and forced == "":
		return null
	if not _cast_free(c, second) and forced == "":
		_retry = true
		return null   # (they are at a feast or a wedding, or out walking with the player: a little later, or tomorrow)
	var a: Festival.Act = call("_s%d" % c, second)
	if a == null:
		if second and c < N - 1 and led_one(c) != null and g.day - owe_day >= LED_DAYS:
			owe = -1   # (the player is the only one in it, and has not let go for days: the story does not stand still for that)
		else:
			_retry = true
		return null
	_on.append([a, 3.0])
	var where := func() -> Vector3: return a.where() if f.acts.has(a) and a.where() != Vector3.ZERO else Vector3.INF
	if second:
		owe = -1
		played += 1
		if c == N - 1:
			_finish(where)
	elif not shown:
		shown = true
		told += 1
		g.spot.emit(ui("new", [title(c)]), 2, where)
		_camera(where)
	return a

## The camera goes there, as it does for the other special moments, if the player lets it.
func _camera(where: Callable) -> void:
	var m: Node = _fest().main
	if m != null and m.get("moments") != null:
		(m.moments as Moments)._want(where, Moments.EVENT_ZOOM)

## The answer. Either way is a good one.
func pick(way: int) -> void:
	if ph != "open" or ch >= N:
		return
	_casting(ch)
	picks.append(clampi(way, 0, 1))
	names.append(toks())
	g.story.note("kisah", ["y:c%d" % ch])
	owe = ch
	owe_day = g.day
	ch += 1
	ph = "wait"
	day = g.day
	shown = false
	read = true
	plan()
	g.changed.emit()

## The evening has begun: the story is told.
func _finish(where: Callable) -> void:
	ph = "end"
	ch = N
	end_day = g.day
	read = false
	_slide = 0.0
	_go_t = -1.0
	g.story.note("kisah_end" if _afloat() else "kisah_end_dry", ["y:n"])
	g.spot.emit(ui("evening"), 2, where)
	_camera(where)
	g.changed.emit()

func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.0
	if g.run != null or g.loading:
		return
	_people()
	_boat_refresh()
	var f := _fest()
	if f == null:
		return
	if _retry:   # (Festival._direct tries each of the day's hours once: ours are tried until they are over)
		_retry = false
		for p: Array in f._plan:
			if str(p[3]) == KEY and p[4] == null and p[5] and f.hour() < float(p[1]) - 0.005:
				p[5] = false
	for k in range(_on.size() - 1, -1, -1):
		var e: Array = _on[k]
		var a: Festival.Act = e[0]
		if not f.acts.has(a):
			_on.remove_at(k)
		elif a.t >= float(e[1]) and not a.parts.is_empty():
			var s: Array = VOICE[randi() % VOICE.size()]
			f.sound(s[0], a.where() + Vector3(0, 0.3, 0), s[1])
			e[1] = a.t + randf_range(6.0, 11.0)
	if _rider != null and (_rider.director != f or _on.is_empty()):
		_ashore()
	if ph == "end" and _slide < 1.0 and _on.is_empty():
		_slide = 1.0   # (the evening was cut short: she is in the water all the same)
		_boat_refresh()

## Where a scene of ours is on just now (Vector3.INF: none is).
func scene_at() -> Vector3:
	var f := _fest()
	for e: Array in _on:
		var a: Festival.Act = e[0]
		if f != null and f.acts.has(a) and a.where() != Vector3.ZERO:
			return a.where()
	return Vector3.INF

## --kisah=<n>[+] and the pictures: as if the chapters before had been answered `way`, with chapter c open.
func jump(c: int, way := 0, second := false) -> void:
	clear()
	c = clampi(c, 0, N - 1)
	day = g.day - PATIENCE - 1
	for k in c:
		_casting(k)
		picks.append(way)
		names.append(toks())
	ch = c
	_casting(c)
	ph = "open"
	read = false
	if second:
		pick(way)
	day = g.day

func _force() -> void:
	var c := clampi(int(forced) - 1, 0, N - 1)
	var second := forced.ends_with("+")
	if (second and owe != c and not (ph == "end" and c == N - 1)) or (not second and (ph != "open" or ch != c)):
		var keep := forced
		forced = ""
		jump(c, 1 if keep.contains("b") else 0, second)
		forced = keep
		if keep.contains("n"):
			dock = []
		_unplan()
	_boat_refresh()
	_fest()._plan.append([-0.03, 0.97, func() -> Festival.Act: return _begin(c, second), "main", null, false])   # ("main": --look=1 follows it)

# ---------- the boat on the bank ----------

static func mesh(id: String) -> ArrayMesh:
	if not _meshes.has(id):
		var b := MB.new()
		var p := id.split(":")
		var wood := MB.C("b08a58")
		match p[0]:
			"ribs":   # the keel on its blocks, stem and stern post, and the ribs standing up from it; planks waiting beside
				_blocks(b)
				b.box(0.06, 0.06, 1.7, 0, 0.09, 0, wood.darkened(0.25), MB.WOOD)
				for k in 8:
					var z := -0.7 + k * 0.2
					var w := 0.2 * (1.0 - pow(absf(z) / 0.95, 2.0))
					for s: float in [-1.0, 1.0]:
						b.box(0.035, 0.3, 0.035, s * (w * 0.55 + 0.03), 0.13, z, wood, MB.WOOD, Vector3(0, 0, -s * 0.5))
				for s: float in [-1.0, 1.0]:
					b.box(0.045, 0.42, 0.045, 0, 0.1, s * 0.84, wood.darkened(0.15), MB.WOOD, Vector3(s * 0.4, 0, 0))
				for k in 3:
					b.box(0.07, 0.016, 1.1, -0.42 - k * 0.03, 0.004 + k * 0.017, 0.1 - k * 0.06, wood.lightened(0.08 + 0.05 * k), MB.WOOD, Vector3(0, 0.06 * k, 0))
			"hull", "named", "afloat":
				var wide := p.size() > 1 and p[1] == "1"
				var done := p[0] != "hull"
				var col := MB.C("7a4a2a") if done else wood
				var rail := (MB.C("2f6f9a") if p.size() > 2 and p[2] == "0" else MB.C("d0a52a")) if done else wood.lightened(0.15)
				if p[0] != "afloat":
					_blocks(b)
				b.at(0, 0.0 if p[0] == "afloat" else 0.13, 0, 0, 1.3)
				Models._w_boat(b, col, rail, 1.0, 0.46 if wide else 0.3)
				if done:   # her name on the bow, and a pennant
					for s: float in [-1.0, 1.0]:
						b.box(0.006, 0.05, 0.16, s * (0.085 if wide else 0.06), 0.15, 0.5, MB.C("f2e6c4"), MB.WOOD, Vector3(0, s * 0.33, 0))
					b.cyl(0.008, 0.01, 0.5, 0, 0.1, -0.5, wood.darkened(0.3), MB.WOOD, 5)
					b.box(0.004, 0.07, 0.17, 0, 0.53, -0.41, rail, MB.SILK)
			"nangka":
				b.sph(0.075, 0, 0.07, 0, MB.C("9aa24a"), MB.PEEL, Vector3(1.0, 0.95, 1.65), 9, 6, 0.012, 3)
				b.cyl(0.008, 0.01, 0.05, 0, 0.08, 0.13, MB.C("5a4a2a"), MB.WOOD, 5, Vector3(1.2, 0, 0))
			"open":   # the jackfruit opened, its golden pieces heaped on two leaves
				b.sph(0.075, 0, 0.045, 0, MB.C("9aa24a"), MB.PEEL, Vector3(1.0, 0.6, 1.65), 9, 6, 0.012, 3)
				b.cyl(0.05, 0.06, 0.012, 0, 0.078, 0, MB.C("e8b93a"), MB.PEEL, 9, Vector3.ZERO, 0.1)
				for s: float in [-1.0, 1.0]:
					b.cyl(0.085, 0.085, 0.006, s * 0.24, 0.0, 0.02, MB.C("4f8a3a"), MB.PEEL, 8)
					for k in 5:
						b.sph(0.022, s * 0.24 + 0.035 * cos(k * 1.3), 0.02 + 0.012 * (k % 2), 0.02 + 0.035 * sin(k * 1.3), MB.C("f0c040"), MB.PEEL, Vector3(1.0, 0.8, 1.3), 6, 4)
			"pot":
				b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.1, 0.04), Vector2(0.105, 0.09), Vector2(0.08, 0.12), Vector2(0.09, 0.135)]), 0, 0, 0, MB.C("8a4f32"), MB.GLAZE, 10)
				b.cyl(0.078, 0.078, 0.004, 0, 0.118, 0, MB.C("e8d38a"), MB.COL, 10)
				for k in 3:
					b.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.045, 0.025), Vector2(0.048, 0.03)]), 0.2 * cos(k * 2.1 + 0.4), 0, 0.2 * sin(k * 2.1 + 0.4), MB.C("e9e2cf"), MB.GLAZE, 8)
		_meshes[id] = b.build()
	return _meshes[id]

static func _blocks(b: MB) -> void:
	for z: float in [-0.48, 0.48]:
		b.cyl(0.045, 0.045, 0.56, 0.28, 0.045, z, MB.C("6b4a2c"), MB.WOOD, 7, Vector3(0, 0, PI * 0.5))

## What the boat looks like at this point of the story ("" = there is none yet).
func boat_key() -> String:
	if g.run != null or (ch == 0 and ph == "wait"):
		return ""
	if picks.is_empty():
		return "ribs"
	if picks.size() < 5:
		return "hull:%d" % int(picks[0])
	return "%s:%d:%d" % ["afloat" if ph == "end" and _afloat() else "named", int(picks[0]), int(picks[4])]

func _afloat() -> bool:
	if dock.size() != 4:
		return false
	var w := Vector2(dock[0], dock[1]) + Vector2(dock[2], dock[3]) * 0.95
	return g.terrain.tile(floori(w.x), floori(w.y)) == Terrain.WATER

## The place on the bank: the one it has, while nothing has been built there; otherwise a new one.
func _dock_ok() -> bool:
	var f := _fest()
	if f == null:
		return false
	if dock.size() == 4:
		var p := Vector2(dock[0], dock[1])
		if (f.free_at(p) and not g.occ.has(Vector2i(p.floor()))) or _dock_day == g.day:
			return true
	_dock_day = g.day   # (looked for once a day at most)
	var sh: Array = [] if forced.contains("n") else _bank_place()   # (--kisah=<n>n: as on a map with no bank for her)
	if sh.is_empty() and not forced.contains("n"):
		sh = f.bank(f._heart())
	if sh.is_empty():
		# no bank to stand her on: she is built on open ground in the kampung, and waits there on her rollers for the
		# day she is carried down to the water (the story is told all the same)
		var v := f.threads._field(3, 3, f._heart(), "kisah_dock", 9.0)
		dock = [v.o.x + 1.5, v.o.y + 1.2, 0.0, -1.0]
		return true
	var d := (sh[1] as Vector2).normalized()
	dock = [(sh[0] as Vector2).x, (sh[0] as Vector2).y, d.x, d.y]
	return true

## A stretch of open bank for a boat on its blocks and a few people about it, [where, which way the water is]: in
## view, clear of buildings, bridges and landings, with room along the water and behind; the nearer the heart of
## the kampung the better. [] if there is none.
func _bank_place() -> Array:
	var f := _fest()
	var th := f.threads
	var heart := f._heart()
	var best: Array = []
	var most := -1e9
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			var c := Vector2(i + 0.5, j + 0.5)
			if not f.free_at(c) or g.occ.has(Vector2i(i, j)) or th._solemn(i, j) or not th._open(i, j):
				continue
			for q: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if g.terrain.tile(i + q.x, j + q.y) != Terrain.WATER or g.terrain.tile(i + q.x * 2, j + q.y * 2) != Terrain.WATER:
					continue
				var s := Vector2i(-q.y, q.x)
				var ok := true
				var built := 0
				for al in range(-2, 3):
					for bk in range(-1, 3):   # (from the water's edge to two tiles inland)
						var t := Vector2i(i, j) + s * al - q * bk
						if g.terrain.bridge.has(t) or g.terrain.ferry.has(t):
							ok = false
						elif bk >= 0 and absi(al) <= 1 and bk <= 1 and (not f.free_at(Vector2(t) + Vector2(0.5, 0.5)) or g.occ.has(t)):
							ok = false
						elif g.occ.has(t) or th._tall(t.x, t.y) > 0:
							built += 1
				if not ok:
					continue
				var score := -c.distance_to(heart) * 0.6 - built * 4.0 + (100.0 if not th._screened(c) and not th._screened(c - Vector2(q)) else 0.0)
				if score > most:
					most = score
					best = [c + Vector2(q) * 0.2, Vector2(q)]
				break
	return best

func _boat_refresh() -> void:
	var f := _fest()
	var key := boat_key()
	if key == "" or f == null or not _dock_ok():
		if _boat != null and is_instance_valid(_boat):
			_boat.queue_free()
		_boat = null
		_boat_key = ""
		return
	if _boat == null or not is_instance_valid(_boat):
		_boat = MeshInstance3D.new()
		f.add_child(_boat)
		_boat_key = ""
	if key != _boat_key:
		_boat_key = key
		_boat.mesh = mesh(key)
		_boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Prefs.low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var p := Vector2(dock[0], dock[1])
	var d := Vector2(dock[2], dock[3])
	var land := Vector3(p.x, g.terrain.walk_y(p.x, p.y), p.y)
	var k := _slide if key.begins_with("afloat") else 0.0
	var w := p + d * 0.95
	var sea := Vector3(w.x, Terrain.WATER_Y - 0.02, w.y)
	_boat.position = land.lerp(sea, k)
	_boat.position.y += 0.13 * (1.0 - k) * (1.0 if key.begins_with("afloat") else 0.0)   # (off the rollers by and by)
	_boat.rotation.y = atan2(-d.y, d.x)   # along the bank

## The child who chose the bow stands in it, and goes out with her (as somebody in the player's boat does: Agents).
func _ride(a: Festival.Act) -> void:
	if picks.size() < 2 or int(picks[1]) != 0 or _boat == null or not is_instance_valid(_boat):
		return
	var u := unit("k")
	if u == null:
		return
	for q: Festival.Part in a.parts:
		if q.u == u and q.mode == Festival.AT:
			_rider = u
			u.aboard = true
			u.deck_y = _boat.position.y + (0.11 if _boat_key.begins_with("afloat") else 0.24)
			u.pos = Vector2(_boat.position.x, _boat.position.z) + Vector2(-float(dock[3]), float(dock[2])) * 0.5

## ...and is set ashore again when the evening is over.
func _ashore() -> void:
	var u := _rider
	_rider = null
	if u == null:
		return
	u.aboard = false
	if not u.gone and dock.size() == 4:
		u.pos = Vector2(dock[0], dock[1]) - Vector2(dock[2], dock[3]) * 0.7
		if is_instance_valid(u.node):
			g.agents._place(u)

# ---------- helpers for the scenes ----------

## The frame of the bank where the boat stands: `_bp(along, back)` is a place so far along it and so far inland.
func _at_boat() -> bool:
	if not _dock_ok():
		return false
	_spot = Vector2(dock[0], dock[1])
	_dir = Vector2(dock[2], dock[3])
	_side = Vector2(-_dir.y, _dir.x)
	_face = atan2(_dir.x, _dir.y)
	_v = Festival.Venue.new()
	_v.o = _spot - Vector2(1.5, 1.5)
	_v.w = 3.0
	_v.d = 3.0
	return true

## The frame of a yard: 3 x 3 of clear ground in view near a point; `_bp(x - 1.5, 1.5 - z)` then.
func _at_yard(near: Vector2) -> void:
	_v = _fest().threads._field(3, 3, near, "kisah_yard", 7.0)
	_spot = _v.o + Vector2(1.5, 1.5)
	_dir = Vector2(0, -1)
	_side = Vector2(1, 0)
	_face = BACK

func _bp(al: float, back: float) -> Vector2:
	return _spot + _side * al - _dir * back - _v.o

## Somebody on their mark: one of the story's people ("t", "k", ...) or anybody the stage can find ("kid", "any",
## "@nelayan"). `turn`: 0 looks at the water (in a yard: up the yard), or [al, back] the place they look at.
func _put(l: Array, who: String, al: float, back: float, turn: Variant, anim: String, more := {}) -> void:
	var o := more.duplicate()
	o["own"] = true
	if ROLES.has(who):
		var u := unit(who)
		if u == null or u.led:   # (gone and nobody after them; or the player has them by the hand)
			return
		o["u"] = u
	else:
		o["who"] = who
		if not o.has("comm"):
			o["comm"] = Festival.ALL
		if not _fest().free_at(_bp(al, back) + _v.o):
			return
	var p := _bp(al, back)
	var a := _face + float(turn) if typeof(turn) != TYPE_ARRAY else Threads.look(p.x, p.y, _bp(turn[0], turn[1]).x, _bp(turn[0], turn[1]).y)
	l.append(FestActs.m(p.x, p.y, a, anim, o))

func _thing(things: Array, m: Mesh, al: float, back: float, ry := 0.0, y := 0.0) -> void:
	var p := _bp(al, back)
	if _fest().free_at(p + _v.o):
		things.append([m, p.x, p.y, ry, y])

func _scene(l: Array, things: Array = []) -> FestActs.Scene:
	if l.is_empty():
		return null
	var s := FestActs.scene(_fest(), _v, Festival.ALL, l, things)
	s.mid = Vector3(_spot.x, 0, _spot.y)
	return s

func _lamp(s: Festival.Act, al: float, back: float, energy := 1.2, reach := 3.0) -> void:
	_fest().threads._lamp(s, _bp(al, back) + _v.o, 0.45, Color(1.0, 0.74, 0.42), energy, reach)

func _home_of(r: String) -> Vector2:
	var u := unit(r)
	var f := _fest()
	return g.door(u.home) + Vector2(0.5, 1.5) if u != null and u.home != null and g.blds.has(u.home) else f.hall_gate() + Vector2(-2.0, 2.0)

static func _kids(n: int) -> Array:
	var l := [["watch", 6.0], ["clap", 3.0], ["point", 3.0], ["laugh", 2.0], ["cheer", 2.0]]
	for q in n % l.size():
		l.append(l.pop_front())
	return l

# ---------- the scenes: _s<chapter>(second) ----------

## The half-built boat: the builder who cannot begin; then at work.
func _s0(second: bool) -> Festival.Act:
	if not _at_boat():
		return null
	var l: Array = []
	if not second:
		_put(l, "t", -0.5, 0.7, [0.0, 0.0], "watch", {"next": [["watch", 6.0], ["wipe_brow", 3.0], ["carve", 4.0], ["watch", 5.0], ["yawn_stretch", 3.0]]})
		_put(l, "k", 0.85, 0.85, [0.0, 0.0], "watch", {"seat": "squat", "next": [["watch", 7.0], ["point", 3.0], ["watch", 5.0]]})
	else:
		var hard := [["carve", 7.0], ["wipe_brow", 2.5], ["polish", 6.0], ["carve", 6.0]] if int(picks[0]) == 0 else [["saw_log", 7.0], ["wipe_brow", 2.5], ["build_post", 6.0], ["saw_log", 6.0]]
		_put(l, "t", -0.3, 0.7, 0.0, hard[0][0], {"next": hard})
		_put(l, "k", 0.75, 0.9, [0.0, 0.0], "cheer", {"next": [["cheer", 3.0], ["watch", 6.0], ["clap", 3.0], ["point", 3.0]]})
		_put(l, "kid", 1.15, 1.1, [0.0, 0.0], "watch", {"seat": "floor", "next": _kids(1)})
		_put(l, "kin", -1.0, 1.1, [0.0, 0.0], "watch", {"next": [["watch", 7.0], ["talk", 4.0], ["laugh", 3.0]]})
	return _scene(l)

## The child and the ships.
func _s1(second: bool) -> Festival.Act:
	if not _at_boat():
		return null
	var l: Array = []
	if not second:
		_put(l, "t", -0.3, 0.7, 0.0, "carve", {"next": [["carve", 6.0], ["wipe_brow", 3.0], ["listen", 4.0], ["carve", 5.0], ["yawn_stretch", 3.0]]})
		_put(l, "k", 0.3, 0.85, [-0.3, 0.7], "talk", {"next": [["talk", 4.0], ["point", 3.0], ["talk", 4.0], ["look_far", 4.0], ["wave", 2.5]]})
		_put(l, "e", -1.0, 1.05, [0.0, 0.5], "watch", {"seat": "floor", "next": [["watch", 7.0], ["laugh", 3.0], ["listen", 5.0]]})
	elif int(picks[1]) == 0:   # two at the water's edge, looking out
		_put(l, "t", 1.2, 0.2, 0.0, "look_far", {"next": [["look_far", 6.0], ["point", 3.0], ["talk", 4.0], ["wipe_brow", 3.0]]})
		_put(l, "k", 1.55, 0.22, 0.0, "point", {"next": [["point", 3.0], ["cheer", 3.0], ["look_far", 5.0], ["clap", 3.0], ["wave", 3.0]]})
		_put(l, "e", -1.0, 1.05, [1.2, 0.2], "watch", {"seat": "floor", "next": [["watch", 7.0], ["laugh", 3.0]]})
	else:   # the elder tells of the ships; the child, and soon others, at her feet
		_put(l, "e", 1.1, 0.75, [1.1, 0.2], "talk", {"seat": "floor", "next": [["talk", 6.0], ["point", 3.0], ["look_far", 4.0], ["talk", 5.0], ["laugh", 3.0]]})
		_put(l, "k", 1.45, 0.4, [1.1, 0.75], "listen", {"seat": "floor", "next": [["listen", 8.0], ["clap", 2.5], ["listen", 6.0]]})
		_put(l, "kid", 0.75, 0.38, [1.1, 0.75], "listen", {"seat": "floor", "next": _kids(2)})
		_put(l, "kid", 1.6, 0.85, [1.1, 0.75], "listen", {"seat": "squat", "next": _kids(4)})
		_put(l, "t", -0.3, 0.7, 0.0, "carve", {"next": [["carve", 7.0], ["listen", 4.0], ["polish", 5.0]]})
	return _scene(l)

## Two houses and one jackfruit.
func _s2(second: bool) -> Festival.Act:
	_at_yard(_home_of("a"))
	var l: Array = []
	var things: Array = []
	if not second:   # sweeping hard, back to back, the fruit between them
		_put(l, "a", -0.8, 0.05, [-3.0, 0.5], "sweep", {"next": [["sweep", 8.0], ["wipe_brow", 3.0], ["sweep", 6.0]]})
		_put(l, "b", 0.8, 0.1, [3.0, 0.6], "sweep", {"next": [["sweep", 7.0], ["sweep", 6.0], ["wipe_brow", 3.0]]})
		_put(l, "kid", 0.15, -0.75, [0.0, 0.0], "point", {"next": [["point", 3.0], ["watch", 5.0], ["laugh", 2.5], ["watch", 4.0]]})
		_thing(things, mesh("nangka"), 0.0, 0.0, 0.5)
	elif int(picks[2]) == 0:   # the fruit opened on one mat
		_put(l, "a", -0.55, 0.0, [0.0, 0.0], "eat", {"seat": "floor", "next": [["eat", 6.0], ["serve", 3.0], ["eat", 5.0], ["listen", 4.0]]})
		_put(l, "b", 0.55, 0.0, [0.0, 0.0], "eat", {"seat": "side", "next": [["eat", 5.0], ["eat", 6.0], ["laugh", 2.5], ["eat", 4.0]]})
		_put(l, "kid", 0.05, -0.62, [0.0, 0.0], "eat", {"seat": "floor", "next": [["eat", 6.0], ["laugh", 3.0], ["clap", 2.0]]})
		_put(l, "e", -0.9, -0.95, [0.0, 0.0], "watch", {"next": [["watch", 7.0], ["laugh", 3.0], ["clap", 3.0]]})
		_thing(things, ModelsTale.mesh("tikar:1.5:1.1"), 0.0, 0.0)
		_thing(things, mesh("open"), 0.0, 0.0, RIGHT, 0.012)
	else:   # the elder has a word
		_put(l, "e", 0.0, -0.6, [0.0, 0.4], "talk", {"seat": "stool", "next": [["talk", 6.0], ["point", 3.0], ["laugh", 3.0], ["talk", 5.0]]})
		_put(l, "a", -0.65, 0.3, [0.0, -0.6], "listen", {"next": [["listen", 5.0], ["laugh", 3.5], ["talk", 4.0], ["listen", 4.0]]})
		_put(l, "b", 0.65, 0.35, [0.0, -0.6], "listen", {"next": [["listen", 7.0], ["wipe_brow", 2.5], ["laugh", 3.0], ["talk", 4.0]]})
		_put(l, "kid", 1.05, -0.5, [0.0, 0.0], "laugh", {"seat": "squat", "next": _kids(3)})
		_thing(things, FestActs.stool(), 0.0, -0.6, 0.0)
		_thing(things, mesh("nangka"), 0.0, 0.0, 0.5)
	return _scene(l, things)

## The song with no ending.
func _s3(second: bool) -> Festival.Act:
	_at_yard(_home_of("e"))
	var l: Array = []
	var things: Array = []
	_thing(things, FestActs.stool(), 0.0, -0.5, 0.0)
	var w := int(picks[3]) if second else -1
	_put(l, "e", 0.0, -0.5, [0.0, 0.5], "sing", {"seat": "stool", "next": [["sing", 7.0], ["talk", 3.0], ["sing", 6.0], ["listen", 3.0]] if w < 0 else [["sing", 8.0], ["listen", 4.0], ["clap", 3.0], ["sing", 7.0]]})
	_put(l, "k", -0.4, 0.35, [0.0, -0.5], "listen", {"seat": "floor", "next": [["listen", 7.0], ["sing", 4.0], ["clap", 2.5]]})
	for q in 2:
		_put(l, "kid", 0.1 + q * 0.45, 0.4 + 0.1 * q, [0.0, -0.5], "listen", {"seat": "floor", "next": [["listen", 6.0], ["sing", 4.0], ["laugh", 2.5], ["listen", 5.0]]})
	if w == 0:   # the old sailor knows the rest
		_put(l, "@nelayan", 0.75, -0.45, [0.0, 0.4], "sing", {"comm": ["india"], "from": _fest().threads._quay(), "next": [["sing", 8.0], ["laugh", 3.0], ["sing", 7.0], ["bow_low", 3.0]]})
	elif w == 1:   # a neighbour knows it, in other words
		_put(l, "b", 0.75, -0.45, [0.0, 0.4], "sing", {"next": [["sing", 8.0], ["laugh", 3.0], ["sing", 7.0], ["talk", 3.0]]})
		_put(l, "a", -1.05, -0.2, [0.0, 0.0], "clap", {"next": [["clap", 4.0], ["watch", 6.0], ["laugh", 3.0]]})
	return _scene(l, things)

## Many hands; and a name on the bow.
func _s4(second: bool) -> Festival.Act:
	if not _at_boat():
		return null
	var l: Array = []
	var things: Array = []
	if not second:
		_put(l, "t", -0.1, 0.68, 0.0, "lift_up", {"next": [["lift_up", 2.0], ["set_down", 2.0], ["wipe_brow", 3.0], ["lift_up", 2.0], ["set_down", 2.0], ["talk", 3.0]]})
		_put(l, "a", -0.8, 0.68, 0.2, "lift_up", {"walk": "carry_log", "next": [["set_down", 2.0], ["lift_up", 2.0], ["watch", 4.0], ["wipe_brow", 3.0]]})
		_put(l, "b", 0.7, 0.68, -0.2, "hook_pull", {"next": [["hook_pull", 5.0], ["watch", 3.0], ["wipe_brow", 3.0], ["hook_pull", 4.0]]})
		_put(l, "k", 0.4, 1.2, [0.0, 0.0], "talk", {"next": [["talk", 4.0], ["point", 3.0], ["cheer", 3.0], ["watch", 4.0]]})
		_put(l, "e", -0.6, 1.4, [0.0, 0.0], "watch", {"seat": "floor", "next": [["watch", 7.0], ["laugh", 3.0], ["talk", 4.0]]})
	else:   # the child paints the name; the rest hold her steady and have opinions
		_put(l, "k", 0.66, 0.62, 0.0, "sketch", {"next": [["sketch", 8.0], ["watch", 3.0], ["sketch", 7.0], ["cheer", 2.5]]})
		_put(l, "e", 1.1, 0.9, [0.62, 0.3], "point" if int(picks[4]) == 1 else "watch", {"next": [["point", 3.0], ["talk", 5.0], ["watch", 4.0]] if int(picks[4]) == 1 else [["watch", 6.0], ["laugh", 3.0], ["clap", 3.0]]})
		_put(l, "a", -0.8, 0.68, 0.2, "talk", {"next": [["talk", 4.0], ["point", 3.0], ["laugh", 3.0], ["watch", 4.0]]})
		_put(l, "b", -0.25, 0.7, 0.0, "watch", {"next": [["watch", 4.0], ["talk", 4.0], ["laugh", 3.0], ["point", 3.0]]})
		_put(l, "t", 0.15, 1.2, [0.3, 0.0], "clap", {"next": [["clap", 3.0], ["watch", 6.0], ["laugh", 3.0], ["wipe_brow", 3.0]]})
		_put(l, "kid", 1.4, 1.25, [0.62, 0.3], "watch", {"seat": "squat", "next": _kids(1)})
	return _scene(l, things)

## The evening: getting ready in the afternoon; then the whole kampung by the water.
func _s5(second: bool) -> Festival.Act:
	if not _at_boat():
		return null
	var l: Array = []
	var things: Array = []
	if not second:
		_put(l, "t", -0.1, 0.68, 0.0, "polish", {"next": [["polish", 6.0], ["watch", 3.0], ["polish", 5.0], ["wipe_brow", 3.0]]})
		_put(l, "k", 0.7, 0.9, [0.0, 0.0], "cheer", {"next": [["cheer", 2.5], ["point", 3.0], ["wave", 3.0], ["clap", 2.5]]})
		_put(l, "a", -1.0, 1.1, BACK, "sweep", {"next": [["sweep", 7.0], ["talk", 3.0], ["sweep", 5.0]]})
		_put(l, "b", -0.5, 1.45, BACK - 0.4, "set_down", {"walk": "carry", "next": [["set_down", 2.0], ["talk", 4.0], ["lift_up", 2.0], ["laugh", 3.0]]})
		_put(l, "e", 1.0, 1.2, [0.0, 0.0], "talk", {"seat": "floor", "next": [["talk", 5.0], ["sing", 5.0], ["watch", 5.0]]})
		_put(l, "kin", 0.35, 1.55, BACK, "serve", {"fem": 1, "next": [["serve", 5.0], ["talk", 4.0], ["call_in", 3.0]]})
		_thing(things, ModelsTale.mesh("tikar:1.3:0.9"), -0.75, 1.4)
		return _scene(l, things)
	var lamps := int(picks[5]) == 0
	var p := picks
	# the boatbuilder at her stern; the child in the bow, or by the elder
	_put(l, "t", -0.6, 0.68, 0.0, "cheer", {"next": [["watch", 6.0], ["wipe_brow", 3.0], ["cheer", 4.0], ["wave", 3.0], ["clap", 4.0]]})
	if int(p[1]) == 0:
		_put(l, "k", 0.5, 0.0, 0.0, "look_far", {"next": [["point", 3.0], ["look_far", 5.0], ["cheer", 3.0], ["wave", 3.0]]})
	else:
		_put(l, "k", 1.45, 0.82, [0.9, 1.3], "talk", {"seat": "floor", "next": [["talk", 5.0], ["point", 3.0], ["sing", 4.0], ["clap", 3.0]]})
		_put(l, "kid", 1.75, 1.2, [1.45, 0.82], "listen", {"seat": "floor", "next": _kids(2)})
	# the elder sings; the sailor with her, or the neighbour
	_put(l, "e", 1.05, 1.0, [0.0, 0.0], "sing", {"seat": "stool", "next": [["sing", 9.0], ["clap", 3.0], ["sing", 8.0], ["laugh", 3.0]]})
	_thing(things, FestActs.stool(), 1.05, 1.0, _face)
	if int(p[3]) == 0:
		_put(l, "@nelayan", 0.62, 1.2, [0.0, 0.0], "sing", {"comm": ["india"], "from": _fest().threads._quay(), "next": [["sing", 9.0], ["clap", 3.0], ["sing", 8.0]]})
	var bsing: Array = [["sing", 7.0]] if int(p[3]) == 1 else []
	# the two neighbours: on one mat, or shoulder to shoulder on the rope
	if int(p[2]) == 0:
		_put(l, "a", -1.5, 1.25, [-1.15, 1.3], "eat", {"seat": "floor", "next": [["eat", 6.0], ["talk", 4.0], ["laugh", 3.0], ["clap", 3.0]]})
		_put(l, "b", -0.8, 1.35, [-1.15, 1.3], "eat", {"seat": "side", "next": bsing + [["eat", 5.0], ["laugh", 3.0], ["talk", 4.0], ["eat", 5.0]]})
		_thing(things, ModelsTale.mesh("tikar:1.3:0.9"), -1.15, 1.3)
		_thing(things, mesh("open"), -1.15, 1.3, RIGHT, 0.012)
	else:
		_put(l, "a", -1.3, 0.62, 0.15, "hook_pull", {"next": [["hook_pull", 5.0], ["talk", 3.0], ["laugh", 3.0], ["cheer", 3.0]]})
		_put(l, "b", -1.7, 0.64, 0.15, "hook_pull", {"next": bsing + [["hook_pull", 5.0], ["point", 3.0], ["talk", 3.0], ["cheer", 3.0]]})
	# how the evening began: lamps along the bank, or supper on the mats
	if lamps:
		for q in 7:
			_thing(things, ModelsTale.mesh("pelita"), -1.8 + q * 0.6, 0.08 if q % 2 == 0 else 0.2)
		_put(l, "kin", 1.75, 0.35, 0.0, "lamp_up", {"next": [["lamp_up", 7.0], ["watch", 5.0], ["clap", 3.0]]})
		_put(l, "kid", -2.0, 0.4, 0.0, "lamp_up", {"next": [["lamp_up", 6.0], ["cheer", 3.0], ["watch", 5.0]]})
	else:
		_thing(things, ModelsTale.mesh("tikar:2.2:0.8"), 0.0, 1.75)
		_thing(things, mesh("pot"), -0.45, 1.75, 0.0, 0.012)
		_thing(things, mesh("pot"), 0.45, 1.75, 0.6, 0.012)
		for q in 6:
			var al := -0.85 + (q % 3) * 0.85
			var bk := 1.2 if q < 3 else 2.3
			_put(l, "any", al, bk, [al, 1.75], "eat", {"seat": "floor" if q % 2 == 0 else "side", "next": [["eat", 6.0], ["talk", 4.0], ["laugh", 3.0], ["eat", 5.0], ["clap", 3.0]]})
	# everybody else
	var rows := 2 if Prefs.low else 3
	for row in rows:
		for q in 7:
			var al := -1.95 + q * 0.62 + (0.25 if row % 2 == 1 else 0.0)
			var bk := (2.05 if lamps else 2.75) + row * 0.45
			_put(l, "kid" if row == 0 and q % 2 == 1 else "any", al, bk, 0.0, "watch", {"seat": "floor" if row == 0 and q % 2 == 1 else "", "next": [["watch", 6.0], ["clap", 3.5], ["cheer", 3.0], ["talk", 4.0], ["laugh", 3.0]].slice(q % 3) + [["watch", 5.0]]})
	var s := _scene(l, things)
	if s == null:
		return null
	_lamp(s, -1.0, 0.5, 1.5, 3.4)
	_lamp(s, 1.0, 0.6, 1.5, 3.4)
	if not lamps:
		_lamp(s, 0.0, 1.75, 1.1, 2.6)
	s.tick_cb = func(a: Festival.Act, _dt: float) -> void:
		_ride(a)
		if ph != "end" or _slide >= 1.0:
			return
		if _go_t < 0.0:   # she goes in once people have come down to the water: everybody's moment
			var there := 0
			for q: Festival.Part in a.parts:
				there += 1 if q.mode == Festival.AT else 0
			if (there * 10 >= a.parts.size() * 7 and a.t > 4.0) or a.t > 45.0 or forced != "":
				_go_t = a.t + (5.0 if forced == "" else 0.0)
				g.drama.emit(func() -> Vector3: return a.where() if _fest().acts.has(a) else Vector3.INF, 16.0)
			return
		var was := _slide
		_slide = smoothstep(_go_t, _go_t + 12.0, a.t)
		_boat_refresh()
		if was < 0.5 and _slide >= 0.5:
			_fest().sound("cheer", a.where(), 0.6)
	return s
