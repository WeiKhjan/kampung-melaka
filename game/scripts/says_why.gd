class_name SaysWhy
extends RefCounted
## The small conversations that explain a feast: somebody asks why a thing is done, one of those whose feast it is
## answers, and now and then there is one more turn. FestTalk plays them near the thing they are about; this is only
## the words. docs/FEST_TALK.md tells where each custom was read up.
##
## Adding or changing one (this table is the only place):
##   A talk hangs on what is to be seen by the names in its "see". Whoever renames an animation or a mesh, splits a
##   mesh into stages or replaces a scene, puts the new names here (all the stages at which it may be spoken), and the
##   talk goes on as before; --check=talk says which name no longer exists. For a new scene, write a talk with
##   "see": ["the_animation"] or ["=the_mesh"] under the feast's id. The two who say it must be
##   doing something one can talk at: an animation new to the game goes into CALM, BUSY or WALKS in FestTalk as well,
##   or its people stay silent. Festival.about(act, ...) and Act.key work too: "see": ["#key"]. Explain only what is there to be seen or is known by everybody of that
##   feast. A talk about a scene still to be built may wait under a name listed in TO_COME: it is silent until
##   something of that name is there; then take the name off the list.
##   Besides the feasts of Festival.CAL there are "wedding" and "birth", for anybody's, and "wedding_<community>",
##   "birth_<community>", "wedding_eve" (the henna) and "birth_bangles".
##   The small everyday scenes of the Iban (Beginnings) go by their topics: "bath_iban", "padi_pun", "bird_day" (it called a
##   second time), "bird_home" (it did not), "sowing" and "yarn_tread".
##
## A talk is  {"id"    its name within the feast
##             "at"    "day" (left out) or "eve": the afternoon and evening before
##             "see"   what must be near, any one of these: what somebody is doing (an animation), "=mesh" for a
##                     thing set out in the scene, "#key" for a scene by its key or topic,
##                     "@id" for a building, "@decor" for a house dressed for the feast.
##                     Left out: it can be spoken anywhere on that day
##             "who"   the two who speak, the one who begins first: "k" a child, "g" a neighbour of another
##                     community, "h" somebody whose feast it is, "a" anybody. Left out: "ah"
##             "night" true: only once the lamps are lit
##             "soft"  true: quiet enough for a burial ground (no exclamation, no joke)
##             "say"   two to four lines [中文, English, Bahasa Melayu], the two speaking in turn}
##
## A line is at most three rows of the bubble. Each language says it in its own way, not word for word. They tell what
## people do and what it means to them; nothing here quotes scripture, imitates a prayer or judges anybody. What is a
## tale is called a tale, and what differs from house to house is said softly. For a native reader of each community
## to go over, like the rest of the talk.

## Names in "see" that nothing in the game bears yet:
##   (none: every custom that is explained is to be seen)
const TO_COME: Array[String] = []

const TALKS := {
	# ---------- Hungry Ghost month ----------
	"ghost": [
		{"id": "front_row", "see": ["=puppet_booth"], "say": [
			["最前面那一排，怎么没有人坐？", "Why does nobody sit in the front row?", "Kenapa barisan depan tu tak ada orang duduk?"],
			["那是留给“好兄弟”的，就是没有家人惦记的游魂。", "It is kept for the \"good brothers\", wandering spirits with no family.", "Itu untuk \"saudara baik\", roh merantau yang tiada keluarga."],
			["原来他们也来看戏。", "So they come to see the play as well.", "Rupanya mereka pun datang menonton."],
			["我们是这么相信的。请他们看一出戏，是一份好心。", "So we believe. To invite them is a small kindness.", "Itu kepercayaan kami. Menjemput mereka tanda ihsan."],
		]},
		{"id": "good_brothers", "say": [
			["为什么叫他们“好兄弟”？", "Why do you call them \"good brothers\"?", "Kenapa dipanggil \"saudara baik\"?"],
			["叫得客气，是尊重。没有人惦记的，我们来惦记。", "It is a polite name. Nobody else remembers them, so we do.", "Itu panggilan hormat. Tiada orang mengenang mereka, jadi kami kenang."],
		]},
		{"id": "joss_paper", "see": ["paper_burn", "joss_feed", "joss_stir", "joss_fold"], "say": [
			["为什么要烧这些纸？", "Why is the paper burnt?", "Kenapa kertas ni dibakar?"],
			["烧给祖先，也烧给没有子孙的，愿他们那边什么都不缺。", "For our forebears, and for those with no children, so they want for nothing.", "Untuk nenek moyang, dan yang tiada waris, supaya cukup serba-serbi."],
			["连不认识的也烧？", "Even for people you never knew?", "Untuk yang tak dikenali pun?"],
			["嗯。谁都该有人记得。", "Yes. Everybody should be remembered by someone.", "Ya. Setiap orang patut ada yang mengingati."],
		]},
		{"id": "food", "see": ["=ghost_table"], "say": [
			["门口摆了饭菜，是请谁吃的？", "Who is the food at the door for?", "Makanan di depan pintu tu untuk siapa?"],
			["请过路的“好兄弟”，让他们也吃顿饱饭。", "For the \"good brothers\" passing by, so they too have a full meal.", "Untuk \"saudara baik\" yang lalu, supaya mereka pun makan kenyang."],
			["那过后呢？", "And afterwards?", "Lepas tu?"],
			["拜过以后，很多人家会分着吃，不浪费。", "Many families share it out after. Nothing is wasted.", "Selepas itu, banyak keluarga makan bersama. Tak membazir."],
		]},
		{"id": "month", "say": [
			["今天是什么日子？路上静静的。", "What day is it? The road is so quiet.", "Hari ini hari apa? Senyap saja jalan."],
			["七月十五。老人家说，这个月先人和游魂都会回来走走。", "Our old folk say the departed come back to visit in this month.", "Kata orang tua, bulan ini roh orang yang dah pergi pulang menjenguk."],
			["所以你们准备了这么多。", "So that is why you prepare so much.", "Patutlah banyak persiapan kamu."],
			["自家的、别家的，这个月都记在心里。", "Our own and other people's, we keep them all in mind.", "Yang saudara, yang bukan, semua kami ingat."],
		]},
		{"id": "for_whom", "see": ["=puppet_booth"], "say": [
			["这出戏是演给谁看的？", "Who is the play for?", "Wayang ni untuk siapa?"],
			["先请看不见的客人，再请你我。来，坐后面。", "First for guests we cannot see, then for you and me. Come, sit behind.", "Tetamu yang tak nampak dulu, baru kita. Mari duduk di belakang."],
			["坐后面也看得很清楚。", "One sees just as well from here.", "Dari belakang pun jelas."],
		]},
		{"id": "incense", "see": ["incense", "joss_pray", "=ghost_table"], "say": [
			["门前为什么要插香？", "Why are joss sticks set before the door?", "Kenapa colok dicucuk di depan pintu?"],
			["点一支香，是打个招呼，表示敬意。", "It is a way of greeting them, with respect.", "Itu cara kami menyapa mereka dengan hormat."],
		]},
	],
	# ---------- Hari Raya Aidilfitri ----------
	"raya": [
		{"id": "ketupat", "at": "eve", "see": ["ketupat_weave", "ry_weave", "ry_fill", "ry_knot"], "say": [
			["叶子为什么要这样交叉地编？", "Why are the leaves crossed over and under like that?", "Kenapa daunnya dianyam bersilang-silang?"],
			["老人家说，像我们的过错，你缠我，我缠你。", "The old folk say it's like our mistakes, all tangled together.", "Kata orang tua, macam salah silap kita, berselirat."],
			["那里面的白米饭呢？", "And the white rice inside?", "Nasi putih di dalamnya pula?"],
			["那是互相原谅以后的心，干干净净。", "That's the heart after forgiving one another. Clean again.", "Itulah hati selepas bermaafan. Putih bersih."],
		]},
		{"id": "lamps", "night": true, "at": "eve", "say": [
			["为什么家家都点油灯？", "Why does every house light oil lamps?", "Kenapa semua rumah pasang pelita?"],
			["斋月最后几晚，老一辈就爱把院子点亮，迎接开斋节。", "In the last nights of Ramadan our elders lit up the yard to welcome Raya.", "Akhir Ramadan, orang dulu suka terangkan halaman menyambut raya."],
			["整个甘榜都亮了！", "The whole kampung is glowing!", "Terang sekampung!"],
			["客人也不怕找不到门。", "And no guest can miss the door.", "Tetamu pun tak sesat cari pintu."],
		]},
		{"id": "seven", "night": true, "at": "eve", "say": [
			["为什么是七盏灯？", "Why seven lamps?", "Kenapa tujuh pelita?"],
			["每晚多点几盏，数着日子。老人家说，这样谁也不会走错去清真寺的路。", "More each night. So that nobody misses the way to the mosque, the old folk say.", "Tiap malam ditambah. Kata orang tua, supaya tak ada yang sesat jalan ke masjid."],
			["我数过了，一盏不少！", "I counted them. All there!", "Saya dah kira. Cukup semuanya!"],
		]},
		{"id": "gateway", "night": true, "at": "eve", "see": ["=gateway", "=taper", "=cord"], "say": [
			["这道灯门是给谁走的？", "Who is the gate of lamps for?", "Gerbang pelita ni untuk siapa?"],
			["给每个去清真寺的人。四个人抬起来，全村人走过去。", "For everyone on the way to the mosque. Four raise it, all of us walk through.", "Untuk semua yang ke masjid. Empat orang angkat, sekampung lalu di bawahnya."],
		]},
		{"id": "stir", "at": "eve", "see": ["ry_paddle", "ry_paddle_low", "ry_heavy"], "say": [
			["为什么不能停下来歇一歇？", "Why may I not stop stirring?", "Kenapa tak boleh berhenti kacau?"],
			["停一次，就焦一次，人人都尝得出来。", "Stop once, and it burns once, and everyone will taste it.", "Berhenti sekali, hangus sekali. Semua orang akan terasa."],
			["手酸了怎么办？", "And when my arms ache?", "Kalau tangan lenguh?"],
			["就有人来接手。一锅糕，要好几双手。", "Then somebody takes the paddle. One pan needs many hands.", "Ada yang sambung. Dodol sekawah, banyak tangan mengacaunya."],
		]},
		{"id": "six_doors", "at": "eve", "see": ["ry_paddle", "ry_paddle_low", "=slab", "=parcel"], "say": [
			["这么大一锅，谁吃得完？", "Such a big pan! Who will eat it all?", "Besarnya kawah! Siapa nak habiskan?"],
			["不只是我们吃。切好用叶子包起来，一家一家送过去。", "Not just us. We tie it up in leaves and carry it from door to door.", "Bukan kami saja. Dibungkus daun, dihantar dari pintu ke pintu."],
		]},
		{"id": "crooked", "at": "eve", "see": ["ry_crooked", "ry_mend", "ry_weave"], "say": [
			["我编的这个是歪的。", "Mine has come out crooked.", "Yang saya anyam ni senget."],
			["歪的也一样煮得熟。我编的第一个，比你的还歪。", "It cooks just as well. My first one was worse than yours.", "Senget pun masak juga. Yang pertama saya buat dulu lagi senget."],
		]},
		{"id": "moon", "at": "eve", "see": ["ry_seek"], "say": [
			["为什么大家都望着西边？", "Why is everyone looking west?", "Kenapa semua orang pandang ke barat?"],
			["看见新月，明天就过节。看不见，就再守一天斋。", "If the new moon shows, tomorrow is Raya. If not, we fast one day more.", "Nampak anak bulan, esok raya. Kalau tak nampak, puasa sehari lagi."],
			["在那里！细得像一根线！", "There! As thin as a thread!", "Itu dia! Halus macam benang!"],
		]},
		{"id": "drum", "at": "eve", "see": ["beduk"], "say": [
			["这面大鼓怎么敲了这么久？", "Why does the great drum go on so long?", "Kenapa beduk dipukul lama sangat?"],
			["有人没看到月亮。听见鼓声，就知道明天过节了。", "Not everyone could see the moon. The drum tells them: tomorrow is Raya.", "Bukan semua nampak bulan. Dengar bunyi beduk, tahulah esok raya."],
		]},
		{"id": "rounds", "at": "eve", "night": true, "see": ["ry_murmur", "ry_sip", "torch_walk", "=mat_big"], "say": [
			["他们为什么一家一家地走？", "Why do they go from house to house?", "Kenapa mereka pergi dari rumah ke rumah?"],
			["这样每一家都有人来，没有谁是一个人迎接节日的。", "So that every house has company, and nobody meets the feast alone.", "Supaya setiap rumah ada tetamu. Tak ada yang menyambut raya seorang diri."],
		]},
		{"id": "lemang", "at": "eve", "see": ["=lemang", "ry_roll"], "say": [
			["竹筒里煮的是什么？", "What's cooking in the bamboo?", "Apa yang dimasak dalam buluh tu?"],
			["糯米和椰浆，里头垫了香蕉叶，慢慢烤。", "Sticky rice and coconut milk, lined with banana leaf. Slow over the fire.", "Pulut dan santan, beralas daun pisang. Bakar perlahan-lahan."],
			["要烤多久？", "How long does it take?", "Lama ke baru masak?"],
			["急不得。转得勤，才熟得匀。来，你也来转！", "No rushing. Keep turning them. Here, you turn too!", "Jangan gopoh. Kena rajin pusing. Mari, tolong pusingkan!"],
		]},
		{"id": "before_food", "see": ["ry_ask", "ry_pardon", "ry_hand_out"], "say": [
			["饭菜都摆好了，怎么还不吃？", "The food is ready. Why does nobody eat yet?", "Hidangan dah siap. Kenapa belum makan?"],
			["先互相原谅。心里还有旧怨，满桌的菜也像少了一半。", "First we make peace. A full table with an old quarrel is half empty.", "Berbaik dulu. Kalau ada dendam lama, hidangan penuh pun terasa separuh."],
		]},
		{"id": "forgive", "say": [
			["为什么见了面，先请对方原谅？", "Why do you ask forgiveness when you meet?", "Kenapa bila berjumpa, minta maaf dulu?"],
			["一年里难免说错话。今天说开了，心就轻了。", "A year is long, and we all say wrong things. Today we let them go.", "Setahun ni tentu ada tersilap kata. Hari ini kita lepaskan semuanya."],
			["那我也要请你原谅。", "Then forgive me my faults too.", "Kalau begitu, maafkan saya juga."],
			["我也是。好啦，吃糕点！", "And you mine. Now, have some kuih!", "Saya pun sama. Dah, jom makan kuih!"],
		]},
		{"id": "open_house", "who": "gh", "say": [
			["谁都可以上你家吃饭吗？", "May just anybody come up and eat?", "Siapa-siapa pun boleh naik makan?"],
			["来的都是客。过节要把门打开，旧朋新友都坐一坐。", "Whoever comes is a guest. At Raya the door stands open.", "Yang datang semuanya tetamu. Hari raya, pintu dibuka luas."],
			["那我就不客气了。", "Then I won't be shy.", "Kalau begitu, saya tak segan-segan."],
			["别客气，这才第一盘！", "Good. That's only your first plate!", "Jangan segan. Ini baru pinggan pertama!"],
		]},
		{"id": "elders", "see": ["salam_elder", "salam_receive", "ry_ask", "ry_pardon"], "say": [
			["为什么要先给长辈请安？", "Why do they greet the elders first?", "Kenapa bersalam dengan orang tua dulu?"],
			["他们把我们带大。先谢过他们，再去玩。", "They raised us. First we thank them, then we play.", "Merekalah yang membesarkan kita. Hormat dulu, baru main."],
		]},
		{"id": "fasting", "say": [
			["为什么叫“开斋节”？", "What is the feast for?", "Raya ni meraikan apa?"],
			["我们白天不吃不喝，守了一整个月，今天圆满了。", "For a month we fasted from dawn to dusk. Today we give thanks.", "Sebulan kami berpuasa siang hari. Hari ini kami bersyukur."],
			["一整个月！不饿吗？", "A whole month! Weren't you hungry?", "Sebulan! Tak lapar?"],
			["饿啊。饿过，才懂得别人挨饿的苦。", "Oh yes. That's how one learns what hunger is to others.", "Laparlah. Baru kita faham susahnya orang yang lapar."],
		]},
		{"id": "graves", "soft": true, "see": ["grave_pray", "grave_tend", "strew"], "say": [
			["开斋节早上，为什么来墓地？", "Why come to the graves on Raya morning?", "Kenapa ke kubur pada pagi raya?"],
			["过节了，也来看看走了的亲人，为他们祈祷。", "On a feast day we visit those who have gone, and pray for them.", "Hari raya, kita ziarah dan doakan mereka yang telah pergi."],
			["他们也还是一家人。", "They are still family.", "Mereka tetap keluarga."],
		]},
	],
	# ---------- Hari Raya Haji ----------
	"haji": [
		{"id": "shares", "see": ["=meat_share", "=share", "ry_fold"], "say": [
			["这些肉是分给谁的？", "Who is all this meat for?", "Daging ni untuk siapa?"],
			["自己家、亲友邻居，还有日子难过的人，都有份。", "For the family, for friends and neighbours, and for those in need.", "Untuk keluarga, saudara dan jiran, dan orang yang susah."],
			["不吃牛肉的邻居呢？", "And neighbours who eat no beef?", "Jiran yang tak makan daging lembu?"],
			["送他们别的，青菜糕点都好。过节不漏掉谁。", "They get something else from us. Nobody is left out.", "Kami hantar benda lain. Tak ada yang tertinggal."],
		]},
		{"id": "biggest", "see": ["ry_even", "=scale_tray"], "say": [
			["最大的那份，为什么不留给我们？", "Why is the biggest not ours?", "Kenapa yang paling besar bukan untuk kita?"],
			["我们分得匀匀的，谁也看不出哪一份最大。", "We shared it so evenly that nobody can tell which is the biggest.", "Kita bahagi sama rata, sampai tak ada yang tahu mana paling besar."],
		]},
		{"id": "thirds", "see": ["ry_fold", "ry_even", "=share"], "say": [
			["这么多，是怎么分的？", "How do you share out so much?", "Banyaknya. Macam mana dibahagi?"],
			["常听人说分三份：自己家、亲戚朋友、日子难过的人。", "In three, as we are often told: the house, kin and friends, and the poor.", "Selalunya tiga bahagian: keluarga, saudara dan sahabat, dan orang susah."],
		]},
		{"id": "own_leaf", "see": ["ry_leaf_meal"], "say": [
			["她那一份，怎么跟我的不一样？", "Why is her dish not like mine?", "Kenapa hidangan dia tak sama?"],
			["她不吃牛肉，我们另外准备了青菜。同一张席子，都是客人。", "She eats no beef, so we made her vegetables. One mat, and all are guests.", "Dia tak makan daging lembu, jadi kami sediakan sayur. Satu tikar, semuanya tetamu."],
		]},
		{"id": "ibrahim", "say": [
			["为什么今天要宰牲分肉？", "Why is there a sacrifice today?", "Kenapa hari ini ada korban?"],
			["记念先知易卜拉欣，他连最心爱的也肯献出来。", "We remember the Prophet Ibrahim, ready to give up what he loved most.", "Mengenang Nabi Ibrahim yang rela menyerahkan yang paling disayangi."],
			["所以你们也学着舍得。", "So you learn to give, too.", "Jadi kamu pun belajar memberi."],
			["对，分了出去，才算过节。", "Yes. It's no feast until it's shared.", "Ya. Bila dikongsi, barulah raya."],
		]},
		{"id": "mecca", "say": [
			["“哈芝”是什么意思？", "What does \"Haji\" mean?", "Apa maksud \"Haji\"?"],
			["是去麦加朝圣。这时候各地的人都到了那里，我们在家一起过节。", "The journey to Mecca. The pilgrims are there, and we feast at home.", "Perjalanan ke Mekah. Mereka di sana sekarang, kita beraya di sini."],
			["那条路一定很远。", "It must be a long way.", "Tentu jauh perjalanannya."],
			["坐船要好几个月。愿他们平安回来。", "Months by ship. May they come home safe.", "Berbulan-bulan naik kapal. Semoga selamat pulang."],
		]},
		{"id": "first", "see": ["=meat_share", "ry_receive", "ry_fold"], "say": [
			["为什么先送去那一家？", "Why does that house get its share first?", "Kenapa rumah tu dihantar dulu?"],
			["他们今年过得不容易。最需要的，先送到。", "They've had a hard year. Those who need it most come first.", "Tahun ni susah bagi mereka. Yang paling perlu, kita dahulukan."],
		]},
	],
	# ---------- Maulidur Rasul ----------
	"maulid": [
		{"id": "why_walk", "night": true, "say": [
			["今晚为什么打着鼓游村？", "Why the walk with drums tonight?", "Kenapa berarak dengan kompang malam ni?"],
			["今天记念先知穆罕默德诞生，我们一路走，一路唱颂他。", "It's the birth of the Prophet Muhammad. We walk and sing his praise.", "Hari lahir Nabi Muhammad. Kami berarak sambil berselawat."],
			["我也可以跟着走吗？", "May I walk along?", "Boleh saya ikut?"],
			["来吧，跟着走，站路边看，都欢迎。", "Come along, or watch from the side. You're welcome either way.", "Marilah. Nak ikut boleh, nak tengok pun boleh."],
		]},
		{"id": "kompang", "see": ["kompang_walk", "kompang"], "say": [
			["这么多手鼓，怎么不会乱？", "So many drums. How do you keep together?", "Banyak kompang, macam mana tak berterabur?"],
			["你打的，正好填进我空着的那一拍。", "Your beat falls into the gap in mine.", "Pukulan awak mengisi ruang kosong pukulan saya."],
			["那一个人就打不成了。", "Then nobody can play it alone.", "Jadi seorang diri tak menjadilah."],
			["对，要大家一起，才好听。", "Quite so. It takes all of us.", "Betul. Kena ramai-ramai, baru sedap."],
		]},
		{"id": "manggar", "see": ["banner_w"], "say": [
			["那根花花的长杆是什么？", "What's that tall pole all in flowers?", "Tiang berbunga-bunga tu apa?"],
			["叫“bunga manggar”，学椰子花的样子，有喜庆就举出来。", "Bunga manggar, made like coconut blossom. It goes with every happy day.", "Bunga manggar, macam mayang kelapa. Dibawa bila ada keraian."],
		]},
		{"id": "supper", "say": [
			["走完了做什么？", "And after the walk?", "Habis berarak, buat apa?"],
			["一起吃饭，听老人家讲先知怎样好好待人。", "We eat together, and hear how kindly the Prophet treated people.", "Makan bersama, dengar kisah Nabi yang baik dengan semua orang."],
			["那我走快一点！", "Then I'll walk faster!", "Kalau begitu saya jalan laju sikit!"],
			["慢慢走，饭跑不掉。", "Slowly now. The rice won't run away.", "Perlahan-lahan. Nasi tak lari ke mana."],
		]},
	],
	# ---------- Chinese New Year ----------
	"cny": [
		{"id": "reunion", "at": "eve", "say": [
			["为什么今晚大家一定要回家？", "Why must everyone be home tonight?", "Kenapa malam ni semua mesti balik?"],
			["旧年最后一顿饭，要一家人一起吃，叫团圆饭。", "The last meal of the old year is for the whole family together.", "Makan malam terakhir tahun lama mesti dengan seisi keluarga."],
			["那条鱼怎么没吃完？", "You haven't finished the fish.", "Kenapa ikan tu tak dihabiskan?"],
			["故意的！“鱼”和“余”同音，留一点，年年有余。", "On purpose! In Chinese, \"fish\" sounds like \"some left over\".", "Sengaja! Dalam bahasa Cina, bunyi \"ikan\" macam \"ada lebih\"."],
		]},
		{"id": "clean", "at": "eve", "say": [
			["屋子够干净了，还要扫？", "The house is clean already. Still sweeping?", "Rumah dah bersih. Masih nak sapu?"],
			["旧的灰尘扫出去，新年才好进来。明天就不能扫了。", "Out goes the old dust, in comes the new year. No sweeping tomorrow!", "Buang habuk lama, beri ruang tahun baru. Esok tak boleh sapu dah."],
			["那我今天多扫一点，明天睡晚一点！", "I'll sweep twice today and sleep late tomorrow!", "Saya sapu lebih hari ini, esok bangun lambat!"],
		]},
		{"id": "sit_up", "at": "eve", "say": [
			["今晚为什么不睡觉？", "Why does nobody go to bed tonight?", "Kenapa malam ni tak tidur?"],
			["叫守岁。陪旧年走完，再一起等新年来。", "We keep the old year company, and wait for the new one together.", "Kami temankan tahun lama, lalu tunggu tahun baru sama-sama."],
			["我一定撑得住！", "I'll stay awake, you'll see!", "Saya mesti boleh berjaga!"],
			["你去年也这么说，糕还没吃完就睡着了。", "You said so last year, and fell asleep over your cake.", "Tahun lepas pun cakap begitu. Kuih belum habis, dah tertidur."],
		]},
		{"id": "no_sweeping", "say": [
			["满地红纸，怎么不扫一扫？", "Red paper everywhere. Shall I sweep it?", "Kertas merah bersepah. Nak saya sapu?"],
			["今天别扫！怕把刚进门的福气也扫出去。", "Not today! You'd sweep out the luck that has just come in.", "Jangan hari ini! Nanti tuah yang baru masuk tersapu sekali."],
			["那什么时候才扫？", "When, then?", "Habis, bila nak sapu?"],
			["过几天。今天就让扫把也放假。", "In a few days. Even the broom has a holiday.", "Beberapa hari lagi. Penyapu pun nak cuti."],
		]},
		{"id": "oranges", "say": [
			["柑为什么要送两个？", "Why are the oranges always given in twos?", "Kenapa limau diberi dua biji?"],
			["好事成双嘛。用广东话说，“柑”听起来又像“金”。", "Good things come in twos. In Cantonese it sounds like \"gold\", too.", "Yang baik biar berdua. Dalam Kantonis, bunyinya macam \"emas\"."],
			["那你送了我两块金！", "Then you've given me two lumps of gold!", "Wah, awak beri saya dua ketul emas!"],
			["对，还是能吃的金。", "Yes, and you can eat them.", "Ya, emas yang boleh dimakan."],
		]},
		{"id": "ang_pow", "see": ["ang_pow", "ang_pow_take"], "say": [
			["红包里装的是什么？", "What is in the red packet?", "Apa dalam sampul merah tu?"],
			["是长辈的祝福，愿小的平安长大。多少不要紧。", "An elder's good wishes for the young ones. How much is no matter.", "Doa orang tua supaya anak muda selamat. Banyak sikit tak penting."],
			["可以现在打开吗？", "May it be opened now?", "Boleh buka sekarang?"],
			["先说谢谢，回家再开，这才有礼貌。", "Say thank you, and open it at home. That's good manners.", "Ucap terima kasih, buka di rumah. Itu baru sopan."],
		]},
		{"id": "nian", "say": [
			["过年为什么要放鞭炮、贴红纸？", "Why the crackers, and all the red?", "Kenapa main mercun dan pasang kertas merah?"],
			["故事说，有只叫“年”的怪兽，最怕响声和红色。", "In the old tale a beast called Nian fears loud noise and red.", "Dalam cerita lama, raksasa Nian takut bunyi kuat dan warna merah."],
			["它今年会来吗？", "Will it come this year?", "Tahun ni dia datang tak?"],
			["这么响，它哪里敢来！", "With this racket? It wouldn't dare!", "Bising begini? Mana dia berani!"],
		]},
		{"id": "greens", "see": ["drum_lion", "=cai_qing", "=lion_drum"], "say": [
			["狮子怎么会吃青菜？", "Since when do lions eat greens?", "Sejak bila singa makan sayur?"],
			["这叫采青。“生菜”像“生财”，它一吐，大家都有福。", "Its Chinese name sounds like \"making wealth\". The lion tosses it out to share.", "Nama Cinanya macam \"murah rezeki\". Daun ditabur, tuah dikongsi."],
			["那我站近一点！", "I'll stand closer, then!", "Kalau begitu saya berdiri dekat sikit!"],
		]},
		{"id": "big_head", "see": ["buddha_tease", "buddha_w"], "say": [
			["那个笑眯眯的大头是谁？", "Who's that with the big smiling head?", "Siapa yang kepala besar tersengih tu?"],
			["是大头佛。他拿扇子逗狮子，带它去找青菜。", "The Big-Head. With his fan he teases the lion along to the greens.", "Si Kepala Besar. Dengan kipas, dia mengusik singa sampai ke sayur."],
			["狮子会生气吗？", "Doesn't the lion mind?", "Singa tu tak marah?"],
			["不会，他们是老朋友！", "Not at all. They're old friends!", "Tak, mereka kawan lama!"],
		]},
		{"id": "nian_gao", "say": [
			["过年为什么吃年糕？", "Why nian gao at New Year?", "Kenapa makan kuih bakul masa tahun baru?"],
			["“年糕”就是“年高”，愿日子一年比一年高。", "The name sounds like \"higher each year\". We wish it for everyone.", "Bunyi namanya macam \"makin tinggi tiap tahun\". Itulah harapannya."],
			["我吃两块，会长高吗？", "If I eat two, will I grow taller?", "Kalau makan dua, saya jadi tinggi?"],
			["会先长肚子。", "Rounder first, I think.", "Perut dulu yang besar."],
		]},
	],
	# ---------- Chap Goh Mei ----------
	"chapgoh": [
		{"id": "name", "say": [
			["“Chap Goh Mei”是什么意思？", "What does \"Chap Goh Mei\" mean?", "Apa maksud \"Chap Goh Mei\"?"],
			["福建话，“十五夜”。新年第一个月圆的晚上。", "It's Hokkien: the fifteenth night, the first full moon of the year.", "Bahasa Hokkien: malam kelima belas, bulan penuh pertama tahun baru."],
			["那新年就过完了？", "So the New Year ends tonight?", "Jadi tahun baru habis malam ni?"],
			["是啊，所以今晚要玩个够！", "Yes. So tonight we make the most of it!", "Ya. Sebab itu malam ni kita puas-puaskan!"],
		]},
		{"id": "toss", "see": ["throw_fruit"], "say": [
			["她们为什么把柑抛进水里？", "Why do they throw oranges in the water?", "Kenapa mereka campak limau ke air?"],
			["许个愿，盼一段好姻缘。我们这边海边的人爱这么玩。", "A wish for a good match. It's a way we have here by the sea.", "Berhajat dapat jodoh yang baik. Begitulah adat orang tepi laut di sini."],
			["那柑会漂到谁那里？", "And who gets the orange?", "Limau tu hanyut ke siapa?"],
			["这就看缘分了。", "Ah, that's for fate to say.", "Itu terserah pada jodoh."],
		]},
		{"id": "one_night", "night": true, "say": [
			["今晚怎么这么多人出来走？", "Why is everybody out walking tonight?", "Kenapa ramai orang keluar malam ni?"],
			["听说从前姑娘很少出门，就盼这一晚出来看灯。", "They say girls once seldom went out. This was their night.", "Katanya dulu anak dara jarang keluar. Malam inilah yang dinanti."],
			["难怪大家都笑得这么甜。", "No wonder everyone is smiling.", "Patutlah semua tersenyum manis."],
		]},
		{"id": "lanterns", "night": true, "say": [
			["为什么今晚又提灯笼？", "Why carry lanterns tonight?", "Kenapa bawa tanglung malam ni?"],
			["今晚也叫元宵。月亮圆了，灯也点亮，一起送新年。", "The moon is full, so we light ours too, and see the New Year out.", "Bulan dah penuh, tanglung pun menyala. Penutup tahun baru."],
		]},
	],
	# ---------- Qingming ----------
	"qingming": [
		{"id": "sweep", "soft": true, "see": ["@kubur_cina"], "say": [
			["为什么每年都要来扫墓？", "Why do we sweep the graves every year?", "Kenapa tiap tahun kita bersihkan kubur?"],
			["来看看祖先，把他们的地方打扫干净。没有他们，就没有我们。", "To visit our forebears and tidy their place. Without them, we'd not be here.", "Menziarahi nenek moyang, mengemas tempat mereka. Dari merekalah kita ada."],
		]},
		{"id": "paper", "soft": true, "see": ["@kubur_cina"], "say": [
			["墓上为什么压着纸？", "Why is there paper laid on the grave?", "Kenapa ada kertas di atas kubur?"],
			["让人一看就知道，这家的子孙来过了。", "It shows that the children of this family have come.", "Tandanya anak cucu keluarga ini sudah datang."],
			["那我来放一张。", "May I lay one too?", "Biar saya letak sehelai."],
			["好。用小石头压着，风才吹不走。", "Yes. Put a little stone on it, for the wind.", "Baik. Tindih dengan batu kecil, supaya tak diterbangkan angin."],
		]},
		{"id": "tea", "soft": true, "see": ["@kubur_cina"], "say": [
			["为什么给他们倒茶？", "Why do you pour them tea?", "Kenapa tuangkan teh untuk mereka?"],
			["他们在的时候，我们也这样倒茶。现在也一样。", "We poured it for them when they lived. We still do.", "Semasa hayat mereka pun begitu. Sekarang pun sama."],
			["那些糕点呢？", "And the cakes?", "Kuih-kuih tu pula?"],
			["拜过了，一家人坐下来分着吃，像从前一样。", "Afterwards the family sits and shares them, as we used to.", "Selepas itu kami duduk makan bersama, macam dulu."],
		]},
		{"id": "together", "soft": true, "say": [
			["今天你们家来了好多人。", "So many of your family are here today.", "Ramai keluarga kamu datang hari ini."],
			["远的近的都约好回来。看祖先，兄弟姐妹也见个面。", "They come from near and far. We visit our elders, and see one another too.", "Yang jauh pun pulang. Dapat ziarah, dapat jumpa adik-beradik."],
		]},
		{"id": "stories", "soft": true, "say": [
			["你还记得他们的样子吗？", "Do you still remember their faces?", "Masih ingat wajah mereka?"],
			["记得。在这里讲讲他们的事，孩子也就认识他们了。", "I do. We tell their stories here, and so the children know them.", "Ingat. Di sini kami bercerita tentang mereka, supaya anak-anak kenal."],
		]},
		{"id": "season", "soft": true, "say": [
			["为什么选在这个时候？", "Why at this time of year?", "Kenapa pada waktu begini?"],
			["老家那边正是春天，草长高了，该来打理了。", "In the old country it is spring. The grass is high and wants clearing.", "Di negeri asal kami, musim bunga. Rumput dah tinggi, perlu dibersihkan."],
			["这里的草也长得快。", "It grows fast here as well.", "Di sini pun cepat rumput tumbuh."],
		]},
	],
	# ---------- Duanwu ----------
	"duanwu": [
		{"id": "dumplings", "say": [
			["今天为什么吃粽子？", "Why rice dumplings today?", "Kenapa makan kuih chang hari ini?"],
			["传说诗人屈原投了江，大家往水里丢米饭，让鱼别伤他。", "The poet Qu Yuan drowned, they say, and people fed the fish rice.", "Kisahnya, bila penyair Qu Yuan lemas, orang beri nasi pada ikan demi dia."],
			["后来米饭就包进叶子里了。", "So the fish would leave him be?", "Lama-lama nasi tu dibalut daun."],
			["对。吃一口，就想起他。", "Yes. Later it was wrapped in leaves, and with every bite we think of him.", "Ya. Setiap suap, kami teringat dia."],
		]},
		{"id": "boats", "say": [
			["为什么要划龙舟？", "Why the dragon boats?", "Kenapa berlumba perahu naga?"],
			["传说大家划船去找屈原。也有人说，更早以前就有了。", "Some say boats raced to find Qu Yuan. Some say the races are older still.", "Katanya, orang berdayung mencari Qu Yuan. Mungkin lebih lama lagi."],
			["不管怎样，快划吧！", "Either way, row!", "Tak kisahlah, dayung!"],
		]},
		{"id": "drum", "say": [
			["船上的鼓是助兴的吗？", "Is the drum in the boat just for fun?", "Gendang dalam perahu tu untuk suka-suka?"],
			["不只助兴。大家听着鼓划，桨才会齐。", "It keeps the paddles together. One beat, one stroke.", "Bukan. Ikut gendanglah dayung jadi serentak."],
			["要是乱了呢？", "And if you miss the beat?", "Kalau tersilap rentak?"],
			["那就原地打转，给全村笑！", "Then we go round in circles, and the kampung laughs!", "Berpusing-pusinglah kami, satu kampung ketawa!"],
		]},
		{"id": "herbs", "say": [
			["为什么有人在门上挂草？", "Why hang herbs over the door?", "Kenapa ada orang gantung daun di pintu?"],
			["是艾草。五月天热虫多，老人家用它赶虫、防病。", "It's mugwort. In this hot month it keeps off insects and illness.", "Daun mugwort. Waktu panas begini, dia menghalau serangga."],
		]},
		{"id": "leaves", "see": ["=bakchang"], "say": [
			["为什么用竹叶包？", "Why wrap them in bamboo leaves?", "Kenapa dibalut daun buluh?"],
			["煮久了，叶子的香味都跑进饭里。带上船也方便。", "They boil for ages, and the leaf scents the rice. Handy in a boat, too.", "Lama direbus, wangi daun masuk ke nasi. Senang juga dibawa naik perahu."],
			["我知道，我已经吃了三个。", "I know. I've had three.", "Saya tahu. Dah makan tiga."],
		]},
		{"id": "family", "see": ["=bakchang"], "say": [
			["你包得真快，谁教的？", "How fast you wrap them! Who taught you?", "Cepatnya awak membalut! Siapa ajar?"],
			["奶奶教妈妈，妈妈教我。各家有各家的味道。", "Grandmother taught Mother, and Mother me. Each house has its way.", "Nenek ajar mak, mak ajar saya. Setiap rumah lain rasanya."],
			["那谁家的最好吃？", "And whose are the best?", "Rumah siapa paling sedap?"],
			["这个……可不能乱说！", "Ah. That I had better not say!", "Yang itu... tak berani saya jawab!"],
		]},
	],
	# ---------- Mid-Autumn ----------
	"autumn": [
		{"id": "round", "say": [
			["月饼为什么是圆的？", "Why are mooncakes round?", "Kenapa kuih bulan bulat?"],
			["月亮圆，饼也圆，就是一家人团圆。", "Round like the moon, and like a family all together.", "Bulat macam bulan, macam keluarga yang lengkap berkumpul."],
			["那为什么又切开？", "Then why cut it up?", "Kalau begitu, kenapa dipotong?"],
			["一人一块，大家都分到。", "So that everybody has a part of it.", "Supaya semua dapat merasa."],
		]},
		{"id": "moon_lady", "night": true, "say": [
			["月亮上真的有人吗？", "Is there really somebody on the moon?", "Betul ke ada orang di bulan?"],
			["故事说，有位仙子住在月宫里，还有一只玉兔陪她。", "The tale says a lady called Chang'e lives there, with a jade rabbit.", "Kisahnya, puteri bernama Chang'e tinggal di sana dengan arnab jed."],
			["她不寂寞吗？", "Isn't she lonely?", "Dia tak sunyi ke?"],
			["所以今晚大家都抬头看她呀。", "That's why we all look up tonight.", "Sebab itulah malam ni semua mendongak."],
		]},
		{"id": "lanterns", "see": ["lantern_walk"], "say": [
			["孩子们为什么提灯笼？", "Why do the children carry lanterns?", "Kenapa budak-budak bawa tanglung?"],
			["月亮最亮的晚上，大人赏月，孩子提灯跟月亮比亮。", "The grown-ups admire the moon. The children try to outshine it.", "Orang dewasa pandang bulan. Budak-budak nak lawan terangnya."],
			["谁赢了？", "And who wins?", "Siapa menang?"],
			["月亮。不过灯笼离我们近！", "The moon. But the lanterns are nearer!", "Bulan. Tapi tanglung lebih dekat!"],
		]},
		{"id": "harvest", "say": [
			["为什么是今晚，不是别的晚上？", "Why tonight, and no other night?", "Kenapa malam ni, bukan malam lain?"],
			["八月十五的月亮圆，秋天也收成了，正好道声谢。", "The autumn moon is full and the harvest is in. A good night for thanks.", "Bulan penuh, tuaian pun dah siap. Eloklah kita bersyukur."],
		]},
		{"id": "far_away", "night": true, "say": [
			["有家人不在，怎么团圆？", "How can it be a reunion with someone far away?", "Kalau ada yang jauh, macam mana nak berkumpul?"],
			["你抬头看，他看的也是同一个月亮。", "Look up. It's the same moon they are looking at.", "Dongaklah. Bulan yang sama juga dia pandang."],
			["那我也给他留一块饼。", "Then I'll keep a piece for them.", "Saya simpankan sepotong untuk dia."],
		]},
		{"id": "tea", "see": ["=mooncake"], "say": [
			["吃月饼为什么要配茶？", "Why tea with the mooncake?", "Kenapa makan kuih bulan dengan teh?"],
			["月饼甜。喝口茶，嘴里清清的，才能再吃一块。", "It's very sweet. A sip of tea, and there's room for another piece.", "Kuihnya manis. Hirup teh, baru boleh makan sepotong lagi."],
			["你只是想再吃一块吧？", "You only want another piece!", "Awak saja nak makan lagi, kan?"],
			["被你看穿了！", "You've caught me!", "Alamak, dah tahu!"],
		]},
	],
	# ---------- Winter Solstice ----------
	"solstice": [
		{"id": "round", "say": [
			["今天为什么吃汤圆？", "Why tangyuan today?", "Kenapa makan tangyuan hari ini?"],
			["圆圆的，名字也像“团圆”。一家人围着搓，就团圆了。", "Round, and the name sounds like \"reunion\". So we all roll them together.", "Bulat, bunyi namanya macam \"berkumpul\". Jadi kita gentel sama-sama."],
		]},
		{"id": "older", "say": [
			["吃了真的大一岁？", "Does eating them make me a year older?", "Betul ke makan ni umur tambah setahun?"],
			["古时候，有人把冬至当作一年的开头，就这么说下来了。", "Long ago the solstice was counted as the start of a year. The saying stayed.", "Dulu hari ini dikira permulaan tahun. Kata-kata itu kekal."],
			["那我不吃，就不会老！", "Then if I don't, I'll never grow old!", "Kalau tak makan, tak tualah saya!"],
			["好啊，你那碗给我。", "Very well. I'll have your bowl.", "Baiklah, mangkuk awak bagi saya."],
		]},
		{"id": "longest_night", "say": [
			["冬至是什么日子？", "What is the solstice?", "Dongzhi ni hari apa?"],
			["在北方，今天夜最长。过了今天，白天又慢慢变长。", "In the north it's the longest night. From now on the days grow again.", "Di utara, malam ini paling panjang. Lepas ini siang makin panjang."],
			["我们这里天天都一样长。", "Here the days are always the same.", "Di sini siang malam sama saja."],
			["是啊，不过汤圆照样要吃！", "So they are. We eat the tangyuan all the same!", "Betul, tapi tangyuan tetap kena makan!"],
		]},
		{"id": "first_bowl", "see": ["=tangyuan"], "say": [
			["第一碗端去哪里？", "Where does the first bowl go?", "Mangkuk pertama tu nak dibawa ke mana?"],
			["先敬祖先，再一家人坐下来吃。", "To our ancestors first. Then we all sit down to eat.", "Untuk nenek moyang dulu. Lepas itu baru kami makan."],
		]},
		{"id": "colours", "see": ["knead", "=tangyuan"], "say": [
			["为什么有红的，有白的？", "Why are some red and some white?", "Kenapa ada merah, ada putih?"],
			["红色喜气，配着白的好看。孩子都先抢红的。", "Red is for joy, and pretty with white. The children grab the red ones.", "Merah tanda gembira. Budak-budak selalu berebut yang merah."],
			["你小时候也抢吗？", "Did you, when you were small?", "Masa kecil awak pun berebut?"],
			["我现在也抢！", "I still do!", "Sekarang pun masih!"],
		]},
	],
	# ---------- Ponggal ----------
	"ponggal": [
		{"id": "boil_over", "see": ["=pot", "=hearth"], "say": [
			["锅都溢出来了，不端开吗？", "The pot's boiling over! Shouldn't you lift it?", "Periuk dah melimpah! Tak nak angkat?"],
			["就是要它溢！“Pongal”就是溢出来的意思。", "It's meant to! \"Pongal\" means boiling over.", "Memang kena melimpah! \"Pongal\" maksudnya melimpah."],
			["溢出来有什么好？", "And why is that good?", "Apa eloknya melimpah?"],
			["满到装不下，就盼今年样样都有余。", "Too full to hold. May the whole year be like that.", "Penuh sampai tak muat. Semoga rezeki setahun pun begitu."],
		]},
		{"id": "sun", "see": ["=pot", "=hearth"], "say": [
			["这锅甜米饭先给谁？", "Who gets the sweet rice first?", "Nasi manis ni untuk siapa dulu?"],
			["先谢太阳。没有太阳，稻子不会熟。", "First we thank the sun. No sun, no ripe rice.", "Kami berterima kasih pada matahari. Tanpanya, padi tak masak."],
			["雨水和土地呢？", "What about the rain and the earth?", "Hujan dan tanah macam mana?"],
			["都谢过了。来，轮到你了！", "Thanked as well. Now it's your turn!", "Dah juga. Sekarang giliran awak!"],
		]},
		{"id": "cattle", "see": ["=trough", "tm_scrub", "tm_paint", "tm_tie"], "say": [
			["水牛今天怎么戴着花？", "Why is the buffalo wearing flowers?", "Kenapa kerbau pakai kalungan bunga?"],
			["它帮我们犁了一年的田。今天不干活，还要谢谢它。", "It pulled the plough all year. Today it rests, and we thank it.", "Setahun dia membajak sawah. Hari ini kami hargai dia pula."],
			["它知道今天过节吗？", "Does it know it's a feast?", "Kerbau tu tahu ke hari ini perayaan?"],
			["你看它，神气得很！", "Just look at that proud head. I'd say so!", "Tengoklah gayanya, megah sungguh!"],
		]},
		{"id": "kolam", "at": "eve", "see": ["tm_kolam"], "say": [
			["为什么用米粉画？", "Why draw it in rice flour?", "Kenapa dilukis dengan tepung beras?"],
			["蚂蚁和小鸟也能来吃。自己过节，也分它们一点。", "So the ants and the birds can eat. It's their feast as well.", "Supaya semut dan burung pun dapat makan. Rezeki dikongsi."],
			["那图不就没了？", "But then the pattern's gone!", "Habis, hilanglah coraknya?"],
			["没了，明早再画新的。", "Then I draw a new one in the morning.", "Kalau hilang, esok pagi saya lukis yang baru."],
		]},
		{"id": "new_pot", "say": [
			["旧锅还能用，为什么换新的？", "The old pot is fine. Why a new one?", "Periuk lama elok lagi. Kenapa guna yang baru?"],
			["新的收成，新的开始，就用新锅煮第一顿。", "New rice, a fresh start. So the first of it goes in a new pot.", "Beras baru, permulaan baru. Jadi dimasak dalam periuk baru."],
		]},
		{"id": "sugar_cane", "see": ["=pot", "=hearth"], "say": [
			["旁边为什么放甘蔗和黄姜？", "Why the sugar cane and turmeric beside it?", "Kenapa letak tebu dan kunyit di sebelah?"],
			["都是刚收成的。把田里的好东西摆出来，道声谢。", "They're fresh from the harvest. We set out the best of it to give thanks.", "Baru dituai. Hasil terbaik diletakkan, tanda syukur."],
			["甘蔗等下可以吃吗？", "Can we chew the cane later?", "Tebu tu nanti boleh makan?"],
			["可以，那是给你们留的。", "You may. It's kept for you.", "Boleh. Itu memang untuk kamu."],
		]},
		{"id": "bhogi", "at": "eve", "see": ["tm_torch", "tm_warm", "tm_drum", "=yard_gate"], "say": [
			["好好的旧席子，怎么拿去烧？", "Why burn an old mat you could still sit on?", "Tikar lama tu elok lagi. Kenapa dibakar?"],
			["今晚是 Bhogi，旧年的最后一晚。破的旧的送走，屋子也扫干净。", "It's Bhogi, the old year's last night. What is worn out goes, and the house is swept.", "Malam ni Bhogi, malam akhir tahun lama. Yang usang dilepaskan."],
			["明早我们吃什么？", "What will we eat in the morning?", "Esok pagi kita makan apa?"],
			["明天是新的月份、新的锅、新的米。", "Tomorrow there's a new month, a new pot and new rice.", "Esok bulan baru, periuk baru, beras baru."],
		]},
		{"id": "neem", "at": "eve", "see": ["=yard_gate", "tm_up"], "say": [
			["门上为什么绑一把叶子？", "Why is a bunch of leaves tied over the gate?", "Kenapa seikat daun digantung di pintu pagar?"],
			["是 neem 树的叶，老人家说能把不好的挡在外面。", "Neem leaves. The old folk say they keep harm from the door.", "Daun semambu. Kata orang tua, ia menghalang yang buruk."],
			["闻起来苦苦的。", "It smells bitter.", "Baunya pahit."],
			["就是要苦的守门，甜的留在锅里。", "Bitter at the gate, and sweet in the pot.", "Yang pahit jaga pintu, yang manis dalam periuk."],
		]},
		{"id": "waiting", "see": ["=pot", "=hearth"], "say": [
			["大家围着锅，在等什么？", "What is everybody waiting for, round the pot?", "Semua orang keliling periuk ni tunggu apa?"],
			["等牛奶自己升上来。急不得，火和心都要稳。", "For the milk to rise by itself. It can't be hurried.", "Tunggu susu naik sendiri. Tak boleh digesa."],
			["我可以喊第一声吗？", "May I shout first?", "Boleh saya jerit dulu?"],
			["一起喊，才热闹！", "We all shout together!", "Kita jerit sama-sama, baru meriah!"],
		]},
		{"id": "birds", "see": ["=bird_leaf", "tm_pinch"], "say": [
			["饭团怎么放在地上给鸟吃？", "Why put rice out for the birds?", "Kenapa nasi diletak untuk burung?"],
			["姐妹们一边放，一边为自己的兄弟许个愿。", "The sisters lay it out, and with each heap they wish their brothers well.", "Adik-beradik perempuan meletaknya sambil mendoakan saudara lelaki."],
			["鸟吃光了，愿望就成了？", "And if the birds eat it all?", "Kalau burung makan habis?"],
			["鸟吃饱了，我们就高兴。", "Then they're full, and we're glad.", "Burung kenyang, kami pun gembira."],
		]},
		{"id": "horns", "see": ["tm_paint", "tm_scrub", "=beast_garland"], "say": [
			["牛角为什么涂颜色？", "Why are the horns painted?", "Kenapa tanduknya dicat?"],
			["先洗干净，再打扮，像家里人过节穿新衣。", "Washed first, then dressed up, like one of the family in new clothes.", "Dimandikan dulu, lepas itu dihias, macam ahli keluarga berbaju baru."],
			["它一动也不动，真乖。", "It stands so still. What a good beast.", "Diam saja dia. Baik betul."],
			["等下有它爱吃的，它知道！", "There's something good to eat after, and it knows!", "Lepas ni ada makanan sedap, dia tahu!"],
		]},
	],
	# ---------- Thaipusam ----------
	"thaipusam": [
		{"id": "lamps", "night": true, "at": "eve", "say": [
			["今晚为什么家家点灯？", "Why is there a lamp at every door tonight?", "Kenapa setiap pintu ada pelita malam ni?"],
			["明天要走去庙里还愿。点了灯，心也静下来。", "Tomorrow we walk to the temple. A lamp helps the heart grow quiet.", "Esok kami berjalan ke kuil. Bila pelita menyala, hati pun tenang."],
		]},
		{"id": "kavadi", "see": ["kavadi_walk", "road_bear"], "say": [
			["他肩上扛的是什么？", "What is he carrying on his shoulders?", "Apa yang dipikulnya tu?"],
			["是卡瓦第，意思是担子。许过愿的人扛着它，向姆鲁甘神道谢。", "A kavadi, a \"burden\". He vowed to carry it, in thanks to Lord Murugan.", "Kavadi, maksudnya beban. Dia menunaikan nazar kepada Dewa Murugan."],
			["看起来很重。", "It looks heavy.", "Nampak berat."],
			["重。可是心里有感谢，脚就走得动。", "It is. But a thankful heart keeps the feet going.", "Memang berat. Tapi hati yang bersyukur menguatkan langkah."],
		]},
		{"id": "milk", "see": ["pot_walk", "tm_give_pot", "tm_pot", "road_pot"], "say": [
			["他们头上顶的是什么？", "What is in the pots on their heads?", "Apa dalam belanga di atas kepala mereka?"],
			["是牛奶，洁白干净，献给姆鲁甘神。", "Milk, white and pure, for Lord Murugan.", "Susu, putih dan suci, untuk Dewa Murugan."],
			["这么远，怎么不会洒？", "Such a long way, and not a drop spilt.", "Jauh begini, tak tumpah pun."],
			["走得慢，心也静，就稳了。", "Walk slowly, with a quiet mind, and it stays.", "Jalan perlahan, hati tenang, tak tumpahlah."],
		]},
		{"id": "coconuts", "see": ["coconut", "=coconut_stone", "road_nut", "=stone"], "say": [
			["为什么要把椰子摔开？", "Why are the coconuts broken?", "Kenapa kelapa dipecahkan?"],
			["老人家说，硬壳像人的骄傲。摔开了，里面是干净的白。", "The old folk say the hard shell is our pride. Break it, and inside it is white.", "Kata orang, tempurung itu ego kita. Di dalamnya putih bersih."],
			["我会记住的。", "I shall remember that.", "Saya akan ingat."],
		]},
		{"id": "fasting", "say": [
			["走这段路，要准备很久吗？", "Does it take long to prepare for the walk?", "Lama tak persiapan untuk berjalan ni?"],
			["好几个星期。只吃素，早起祈祷，先把心收好。", "Weeks. Plain food without meat, and prayer, until the heart is ready.", "Berminggu-minggu. Tak makan daging, berdoa, dan sediakan hati."],
		]},
		{"id": "barefoot", "see": ["kavadi_walk", "pot_walk", "road_bear", "road_pot"], "say": [
			["他们怎么都不穿鞋？", "Why do they all go barefoot?", "Kenapa semua berkaki ayam?"],
			["表示谦卑。家里人也陪着走，累了就扶一把。", "To be humble. The family walks beside them, to lend an arm.", "Tanda rendah hati. Keluarga berjalan sama, boleh papah bila penat."],
			["我去端点水来。", "I'll fetch them some water.", "Biar saya ambilkan air."],
			["谢谢你，那最好不过了。", "Thank you. Nothing could be better.", "Terima kasih. Itu yang terbaik."],
		]},
		{"id": "yellow", "say": [
			["今天为什么这么多人穿黄色？", "Why are so many in yellow today?", "Kenapa ramai pakai baju kuning hari ini?"],
			["那是姆鲁甘神的颜色，走路还愿的人都爱穿。", "It is Lord Murugan's colour. Those who walk like to wear it.", "Itu warna Dewa Murugan. Yang menunaikan nazar suka memakainya."],
		]},
		{"id": "handed_over", "see": ["tm_give_pot", "tm_take_pot", "tm_pot"], "say": [
			["他们走到门口，把牛奶交给谁？", "Whom do they give the milk to at the door?", "Di pintu, susu itu diserahkan kepada siapa?"],
			["交给祭司，由他捧进去。许过的愿，到这里就还了。", "To the priest, who carries it in. With that the promise is kept.", "Kepada sami, yang membawanya masuk. Di sini nazar ditunaikan."],
			["难怪他们脸上那么平静。", "No wonder their faces are so peaceful.", "Patutlah wajah mereka tenang."],
		]},
		{"id": "washed_feet", "see": ["road_wash"], "say": [
			["为什么给他们冲脚？", "Why do you pour water over their feet?", "Kenapa air dituang ke kaki mereka?"],
			["他们替大家走这段路，我们就给他们洗洗脚，凉一凉。", "They walk for all of us. So we cool and wash their feet.", "Mereka berjalan untuk kita semua. Jadi kami basuh dan sejukkan kaki mereka."],
		]},
		{"id": "shed", "see": ["=shed"], "who": "kh", "say": [
			["这个棚子的水，要给钱吗？", "Must they pay for the drinks here?", "Minuman di pondok ni kena bayar ke?"],
			["不用。走路的人口渴，谁来都有一杯。", "No. Whoever walks is thirsty, and whoever comes gets a cup.", "Tak. Orang berjalan tentu dahaga. Sesiapa datang, dapat secawan."],
			["那我也来端。", "Then I'll carry cups too.", "Kalau begitu, saya pun nak tolong."],
		]},
		{"id": "neighbours_help", "see": ["=shed", "road_drink"], "who": "hg", "say": [
			["这不是你们的节，你们也来端水？", "It isn't your feast, and still you bring them water?", "Ini bukan perayaan awak, tapi awak hidangkan air juga?"],
			["邻居走远路，递杯水是应该的。", "When a neighbour has far to walk, one brings a drink.", "Jiran berjalan jauh, eloklah dihulurkan air."],
			["轮到你们过节，我们也来帮忙。", "And when your feast comes, we shall be there.", "Bila tiba perayaan awak, kami pula datang membantu."],
		]},
		{"id": "chariot", "see": ["road_pull"], "say": [
			["车上的帘子里是谁？", "Who is behind the curtains?", "Siapa di sebalik tirai tu?"],
			["是姆鲁甘神的像。今天请他出门，和大家一起走。", "The image of Lord Murugan. Today he goes out and travels with us.", "Patung Dewa Murugan. Hari ini baginda keluar bersama kami."],
		]},
		{"id": "ropes", "see": ["road_pull"], "say": [
			["这么多人拉，车子很重吗？", "Is it so heavy, that many hands must pull?", "Berat sangat ke, sampai ramai yang menarik?"],
			["不重。可是谁都想拉一把，绳子就做长一点。", "Not at all. But everybody would like to help, so the rope is long.", "Taklah. Tapi semua nak menarik sama, jadi talinya dipanjangkan."],
		]},
		{"id": "swept", "see": ["=basket"], "who": "kh", "say": [
			["碎椰子为什么要扫起来？", "Why must we sweep up the pieces?", "Kenapa serpihan kelapa mesti disapu?"],
			["后面的人光着脚，路要干净。", "Those who come after us are barefoot. The road should be clean.", "Yang di belakang berkaki ayam. Jalan mesti bersih."],
		]},
	],
	# ---------- Theemithi ----------
	"theemithi": [
		{"id": "why_fire", "see": ["=fire_pit", "firewalk", "=ember", "=glow_bed"], "say": [
			["他们为什么要走过炭火？", "Why do they walk over the embers?", "Kenapa mereka berjalan di atas bara?"],
			["有人还愿，有人道谢，把自己交托给女神。", "Some made a vow, some give thanks. They put their trust in the goddess.", "Ada yang bernazar, ada yang bersyukur. Mereka berserah kepada dewi."],
			["他们不怕吗？", "Are they not afraid?", "Mereka tak takut?"],
			["怕也走。心里信得过她。", "Perhaps. They walk all the same, because they trust her.", "Mungkin takut. Tapi mereka percaya, jadi mereka berjalan."],
		]},
		{"id": "draupadi", "say": [
			["这个节是记念谁的？", "Whom does this day honour?", "Hari ini memuliakan siapa?"],
			["女神德劳帕蒂。故事里，她走过火，证明自己清白。", "Draupadi. In the old story she walked through fire to show she was true.", "Dewi Draupadi. Kisahnya, dia merentas api untuk membuktikan kesuciannya."],
			["所以大家走她走过的路。", "So they walk as she walked.", "Jadi mereka mengikut langkahnya."],
		]},
		{"id": "prepare", "say": [
			["他们事先练习过吗？", "Do they practise beforehand?", "Mereka berlatih dulu ke?"],
			["不是练习。是斋戒祈祷好些日子，把心准备好。", "Not practise. They fast and pray for many days, to make the heart ready.", "Bukan berlatih. Berhari-hari mereka berpuasa dan berdoa."],
		]},
		{"id": "no_running", "see": ["=fire_pit", "firewalk", "milk_step"], "say": [
			["他们走得真稳，怎么不跑过去？", "How steadily they go. Why does nobody run?", "Tenang sungguh. Kenapa tak ada yang berlari?"],
			["心定了，就不用跑。一步一步，心里只想着女神。", "A quiet heart does not hurry. Step by step, with the goddess in mind.", "Bila hati tetap, tak perlu berlari. Selangkah demi selangkah."],
		]},
		{"id": "stand_back", "see": ["=fire_pit", "=glow_bed"], "say": [
			["可以走近一点看吗？", "May we go nearer?", "Boleh kita dekat sikit?"],
			["就站这里吧。炭火很烫，也别让他们分心。", "Let us stay here. It is very hot, and we must not disturb them.", "Di sini sajalah. Panas, dan jangan ganggu tumpuan mereka."],
			["那我们安静地陪着。", "Then we'll keep them company quietly.", "Kalau begitu, kita temankan diam-diam."],
		]},
		{"id": "priest_first", "see": ["=fire_pit", "firewalk", "=trough_milk"], "say": [
			["走在最前面的是谁？", "Who is it that goes first?", "Siapa yang berjalan paling depan?"],
			["是庙里的大祭司，头上顶着装饰好的罐子。他先走，别人才跟着。", "The chief priest, a decorated pot on his head. The others go after him.", "Ketua sami, menjunjung belanga berhias. Yang lain mengikut selepasnya."],
			["走完了，脚踩在什么里面？", "And what do they step into at the end?", "Di hujung sana, mereka pijak apa?"],
			["牛奶，凉凉的。", "Milk, and it is cool.", "Susu, sejuk rasanya."],
		]},
		{"id": "wood", "see": ["=log_"], "say": [
			["柴为什么要一层一层排得这么整齐？", "Why is the wood laid so neatly, layer upon layer?", "Kenapa kayu disusun kemas, selapis demi selapis?"],
			["这样烧得匀，炭也匀，走过去才平稳。", "So it burns evenly, and the bed of embers will be even too.", "Supaya terbakar rata, dan baranya pun rata nanti."],
		]},
		{"id": "raked", "see": ["road_rake"], "say": [
			["他们拿长耙做什么？", "What are they doing with the long rakes?", "Apa mereka buat dengan penyodok panjang tu?"],
			["把炭火摊平，不高也不低。这件事要慢慢来。", "They spread the embers till the bed is flat. It takes patience.", "Meratakan bara. Kerja ini perlu sabar."],
		]},
		{"id": "drums_stop", "see": ["road_hush"], "say": [
			["鼓怎么停了？", "Why have the drums stopped?", "Kenapa gendang berhenti?"],
			["他们要走了。大家静下来，陪着他们。", "They are about to walk. We keep still, and are with them.", "Mereka akan mula berjalan. Kita diam, menemani mereka."],
		]},
		{"id": "lamps_after", "see": ["road_set"], "say": [
			["炭火暗了，为什么还摆灯？", "The embers are dark. Why set lamps round them?", "Bara dah malap. Kenapa pelita diletak di sini?"],
			["大家都平安走过来了，点几盏灯，说声谢谢。", "All came across safely. A few lamps say our thanks.", "Semua selamat menyeberang. Pelita ini tanda syukur kami."],
		]},
	],
	# ---------- Deepavali ----------
	"deepavali": [
		{"id": "oil_bath", "at": "eve", "say": [
			["明天天没亮就冲凉，不冷吗？", "A bath before dawn tomorrow! Won't you be cold?", "Esok mandi sebelum subuh? Tak sejuk?"],
			["先抹芝麻油，再冲干净，像把旧的都洗掉，重新开始。", "Sesame oil first, then water. The old is washed off, and we begin afresh.", "Sapu minyak bijan, lepas itu mandi. Yang lama pergi, kita mula baru."],
			["那你明天一定亮晶晶的。", "You'll shine like a lamp, then.", "Berkilatlah awak esok."],
			["比油灯还亮！", "Brighter than the lamps!", "Lebih terang daripada pelita!"],
		]},
		{"id": "forebears", "at": "eve", "soft": true, "say": [
			["过节前，为什么先拜祖先？", "Why remember the forebears before the feast?", "Kenapa ingat nenek moyang sebelum perayaan?"],
			["好日子先告诉他们，再摆上他们爱吃的菜。", "We share the good day with them first, and set out food they loved.", "Hari baik ini kami kongsi dengan mereka dulu, dengan lauk kegemaran."],
		]},
		{"id": "row_of_lamps", "say": [
			["“Deepavali”是什么意思？", "What does \"Deepavali\" mean?", "Apa maksud \"Deepavali\"?"],
			["一排灯。光明胜过黑暗，我们就点灯记住它。", "A row of lamps. Light won over darkness, and we light them to remember.", "Barisan pelita. Cahaya menewaskan gelap, jadi kami nyalakan pelita."],
			["一盏不够吗？", "Isn't one enough?", "Satu tak cukup?"],
			["一盏照亮一间屋，一排照亮一条路。", "One lights a room. A row lights the whole road.", "Satu menerangi bilik. Sebaris menerangi jalan."],
		]},
		{"id": "narakasura", "say": [
			["故事里，是谁打败了谁？", "Who beat whom, in the story?", "Dalam cerita tu, siapa kalahkan siapa?"],
			["黑天神打败了恶王纳拉卡苏拉。恶王临终求大家，每年点灯记住这天。", "Lord Krishna beat Narakasura, who asked to be recalled with light.", "Dewa Krishna menewaskan Narakasura. Dia minta pelita dipasang."],
			["坏人也想要光。", "Even he wanted light, in the end.", "Akhirnya dia pun mahukan cahaya."],
		]},
		{"id": "kolam", "see": ["@decor"], "say": [
			["门口为什么画这么大的图？", "Why such a big pattern at the door?", "Kenapa lukis corak besar di pintu?"],
			["这叫古拉姆，欢迎客人，也欢迎福气进门。", "A kolam. It welcomes guests, and good fortune with them.", "Ini kolam. Mengalu-alukan tetamu, dan tuah sekali."],
			["哎呀，我踩到了！", "Oh dear, I've stepped on it!", "Alamak, terpijak!"],
			["不要紧，有客人来才会踩到。", "Never mind. It means a guest has come.", "Tak apa. Tandanya ada tetamu datang."],
		]},
		{"id": "murukku", "say": [
			["“姆鲁古”，这名字真好玩。", "\"Murukku\". What a funny name.", "\"Muruku\". Lucu namanya."],
			["是淡米尔话的“扭”，你看它弯弯扭扭的。", "It's Tamil for \"twisted\". Just look at it.", "Dalam bahasa Tamil maksudnya \"berpintal\". Tengoklah rupanya."],
			["这个怎么特别歪？", "This one's very twisted.", "Yang ni terlebih pintal."],
			["那是我做的。快吃掉，别让人看见！", "I made that one. Eat it before anyone sees!", "Itu saya yang buat. Makan cepat, nanti orang nampak!"],
		]},
		{"id": "sharing", "who": "gh", "say": [
			["送这么多甜点来，怎么好意思！", "All these sweets for us? You shouldn't have!", "Banyaknya manisan! Susah-susah saja!"],
			["过节的甜，要分给邻居才算甜。", "Feast-day sweets are only sweet when shared.", "Manisan perayaan, bila dikongsi baru terasa manis."],
			["那盘子我怎么还？", "How shall I return the tray?", "Dulang ni macam mana nak pulangkan?"],
			["等你们过节，装满了再还！", "Full, when it's your feast!", "Penuh, masa perayaan kamu nanti!"],
		]},
		{"id": "kolattam", "see": ["kolattam"], "say": [
			["棍子敲来敲去，怎么不会打到手？", "How do they never hit their fingers?", "Macam mana kayu tu tak kena jari?"],
			["Kol 是棍子，attam 是舞。跟着歌敲，一圈人就齐了。", "\"Kol\" is stick, \"attam\" is dance. Follow the song, and the ring keeps time.", "\"Kol\" kayu, \"attam\" tari. Ikut lagu, seluruh bulatan jadi serentak."],
			["要是敲错了呢？", "And if somebody slips?", "Kalau tersilap?"],
			["就“哎哟”一声，再来！", "Then it's \"ouch\", and on we go!", "\"Aduh\" sekali, sambung semula!"],
		]},
		{"id": "one_flame", "at": "eve", "see": ["tm_light", "tm_flame"], "say": [
			["为什么不每家自己点火？", "Why doesn't each house strike its own light?", "Kenapa setiap rumah tak nyalakan api sendiri?"],
			["一朵火苗，从第一盏传到最后一盏，又传到隔壁家。", "One flame goes from lamp to lamp, and on to the next house.", "Satu api dibawa dari pelita ke pelita, lepas itu ke rumah sebelah."],
			["分出去，第一盏会变小吗？", "Does the first lamp grow dim from sharing?", "Pelita pertama jadi malap ke?"],
			["不会。光越分越多。", "Not at all. Light only grows when you share it.", "Tidak. Cahaya, makin dikongsi makin banyak."],
		]},
		{"id": "dots_first", "at": "eve", "see": ["tm_kolam"], "say": [
			["为什么先点那么多小点？", "Why so many little dots first?", "Kenapa buat titik-titik dulu?"],
			["点是骨架，线绕着点走，一笔也不断，最后回到开头。", "The dots hold it. The line winds round them, unbroken, back to where it began.", "Titik jadi rangka. Garisnya melingkar tanpa putus, kembali ke mula."],
			["不用画稿？", "With nothing to copy from?", "Tak tiru apa-apa?"],
			["妈妈教我的，手记得。", "My mother taught me. The hand remembers.", "Emak yang ajar. Tangan saya ingat."],
		]},
		{"id": "eldest_first", "see": ["tm_oil", "tm_oiled", "=bath_house"], "say": [
			["为什么由奶奶来抹油？", "Why is it Grandmother who puts on the oil?", "Kenapa nenek yang sapu minyak?"],
			["最年长的抹给每一个人，那是她的祝福。从大到小，一个也不漏。", "She is the eldest: it is her blessing, from the oldest to the smallest.", "Dia yang paling tua. Itu restunya, dari yang tua sampai yang kecil."],
			["最小的那个最不肯坐好！", "The smallest one won't sit still!", "Yang kecil sekali tu tak nak duduk diam!"],
			["我小时候也是。", "Neither did I, at that age.", "Saya dulu pun begitu."],
		]},
		{"id": "touch_feet", "see": ["cs_pada", "cs_asirvad"], "say": [
			["孩子为什么弯下腰碰长辈的脚？", "Why does the child bend to touch the elder's feet?", "Kenapa budak tu tunduk menyentuh kaki orang tua?"],
			["那是敬重。长辈把手放在他头上，就是祝福。", "It's respect. The elder lays a hand on the head, and that is the blessing.", "Tanda hormat. Orang tua meletak tangan di kepalanya, itulah restu."],
			["然后就有甜点？", "And then there are sweets?", "Lepas tu dapat manisan?"],
			["被你发现了！", "You've found us out!", "Pandai awak teka!"],
		]},
	],
	# ---------- Kaamatan ----------
	"kaamatan": [
		{"id": "magavau", "at": "eve", "say": [
			["今晚他们排着队去田里，找什么呢？", "They go to the field in a line tonight. What do they seek?", "Malam ni mereka beratur ke sawah. Apa yang dicari?"],
			["找米的灵魂。收割时散落的，要请它回家。", "The rice spirit. Some was scattered at harvest, and is called home.", "Semangat padi. Yang tercicir semasa menuai dijemput pulang."],
			["请回来以后呢？", "And when it is home?", "Bila dah pulang?"],
			["有人疼它，来年的稻子才长得好。", "Cared for, it will bless next year's rice.", "Bila dijaga, padi tahun depan menjadi."],
		]},
		{"id": "bobohizan", "say": [
			["波波希赞是什么人？", "Who is the bobohizan?", "Siapa bobohizan tu?"],
			["是我们的女祭司。她记得古老的祷词，懂得请米的灵魂。", "Our priestess. She knows the old chants, and how to call the rice spirit.", "Pendeta wanita kami. Dia tahu cara menjemput semangat padi."],
			["我也能学吗？", "Could I learn it?", "Boleh saya belajar?"],
			["要跟老人家学好多年，慢慢来。", "It takes many years beside an elder. One word at a time.", "Bertahun-tahun belajar dengan orang tua. Perlahan-lahan."],
		]},
		{"id": "huminodun", "say": [
			["掉了一粒米，你也捡起来？", "You pick up a single grain?", "Sebutir beras pun dikutip?"],
			["传说闹饥荒时，胡米诺顿舍了自己，大地才长出稻子。", "In a famine, the legend says, Huminodun gave her life, and rice grew.", "Legendanya, Huminodun berkorban semasa lapar. Tumbuhlah padi."],
			["所以一粒也不浪费。", "So not a grain is wasted.", "Jadi sebutir pun tak dibazirkan."],
			["对，每一粒都有她的心意。", "Not one. Her love is in every grain.", "Ya. Setiap butir ada kasihnya."],
		]},
		{"id": "sumazau", "see": ["sumazau", "rice_fly"], "say": [
			["跳舞时手为什么这样张开？", "Why do the dancers hold their arms out so?", "Kenapa penari mendepakan tangan begitu?"],
			["像老鹰在熟了的稻田上，慢慢地飞。", "Like an eagle gliding over the ripe fields.", "Macam helang melayang di atas sawah yang masak."],
			["那我这样像不像？", "Like this?", "Macam ni?"],
			["嗯……像一只小鸡。再试试！", "Hm. More like a chick. Try again!", "Hmm, macam anak ayam. Cuba lagi!"],
		]},
		{"id": "rice_wine", "who": "gh", "say": [
			["为什么用米酒请客？", "Why are guests offered rice wine?", "Kenapa tetamu dijamu lihing?"],
			["是自家的米酿的，请你尝尝我们的收成。", "It's made from our own rice. We share the harvest with you.", "Dibuat daripada beras kami sendiri. Kami kongsi hasil tuaian."],
			["我喝水就好。", "Water will do for me.", "Saya minum air kosong saja."],
			["好，水也有，心意一样。", "Water it is. The welcome is the same.", "Boleh. Air pun ada, mesranya sama."],
		]},
		{"id": "one_line", "at": "eve", "see": ["line_walk", "line_light", "line_bear"], "say": [
			["他们为什么手搭着前面的人？", "Why do they hold on to the one in front?", "Kenapa mereka pegang orang di depan?"],
			["免得有人在路上走散了。这条线不能断。", "So that nobody is lost on the way. The line must not break.", "Supaya tiada yang tertinggal. Barisan ni tak boleh putus."],
		]},
		{"id": "gongs", "see": ["gong_beat", "gong_w", "one_gong"], "say": [
			["锣声怎么敲个不停？", "Do the gongs never stop?", "Gong ni tak henti-henti ke?"],
			["锣声传得远，隔着山也听得见，是在叫大家来。", "A gong carries over the hills. It is calling everyone to come.", "Bunyi gong sampai ke balik bukit. Dia memanggil semua datang."],
		]},
		{"id": "buffalo", "say": [
			["水牛怎么也来过节？", "Even the buffalo has come to the feast?", "Kerbau pun datang berpesta?"],
			["没有它犁田，哪来的米？今天也有它的份。", "Who ploughed the field? No buffalo, no rice.", "Siapa yang membajak sawah? Tanpa kerbau, tiadalah beras."],
		]},
		{"id": "seven_ears", "at": "eve", "see": ["#rice_home"], "say": [
			["为什么要留下七根稻子？", "Why keep seven stalks of rice?", "Kenapa simpan tujuh tangkai padi?"],
			["田里最好的，留作明年的种子，就睡在米上面。", "They are next year's seed. The best of the field sleeps on top of the rice.", "Itu benih tahun depan. Yang terbaik tidur di atas beras."],
		]},
		{"id": "one_word", "see": ["one_gong"], "say": [
			["一首歌，要这么多面锣？", "So many gongs for one tune?", "Satu lagu, banyaknya gong?"],
			["一面锣只会说一个字。六面一起，才是一首歌。", "Each has only one little word to say. The song is all of them together.", "Satu gong, satu kata saja. Semua bersama, barulah jadi lagu."],
		]},
		{"id": "the_call", "see": ["rice_fly"], "say": [
			["刚才是谁在喊？", "Who was that calling out?", "Siapa yang berseru tadi?"],
			["一个人喊一声，大家就把手张开，一起飞。", "One of us calls, and then we all open our arms and fly.", "Seorang berseru, lalu semua mendepakan tangan dan terbang."],
			["下次让我来喊！", "Next time, let me!", "Lain kali biar saya!"],
		]},
		{"id": "one_jar", "see": ["#rice_jar"], "say": [
			["这么多人，只有一个缸？", "Only one jar, for so many?", "Ramai begini, satu tempayan saja?"],
			["一个缸，大家才会坐在一起。喝一口，就请下一位。", "One jar, so we all sit together. A sip, and then it's the next one's turn.", "Satu tempayan, baru kita duduk bersama. Seteguk, lalu jemput yang lain."],
			["那我呢？", "And what about me?", "Saya pula?"],
			["你吃水果，喝清水。坐过来吧！", "Fruit and cool water for you. Come, sit with us!", "Buah dan air sejuk untuk awak. Mari duduk!"],
		]},
		{"id": "arm_game", "see": ["#mipulos"], "say": [
			["谁的力气大？", "Which of them is stronger?", "Siapa lebih kuat?"],
			["今天是他，明天是另一个。赢的人要把对方拉起来。", "Today this one, tomorrow the other. Whoever wins helps the other up.", "Hari ni dia, esok yang seorang lagi. Yang menang tolong yang kalah bangun."],
		]},
		{"id": "greeting", "who": "gh", "say": [
			["“Kotobian Tadau Kaamatan”是什么意思？", "What does \"Kotobian Tadau Kaamatan\" mean?", "Apa maksud \"Kotobian Tadau Kaamatan\"?"],
			["就是“丰收节快乐”。慢慢念，念错也没关系。", "\"Happy Harvest Festival.\" Say it slowly, and never mind mistakes.", "\"Selamat Hari Kaamatan.\" Sebut perlahan-lahan, salah pun tak apa."],
			["Ko-to-bi-an，对吗？", "Ko-to-bi-an... like that?", "Ko-to-bi-an... betul ke?"],
			["对了！说得真好，来吃饭！", "That's it! Well said. Now come and eat!", "Betul! Pandai pun. Mari makan!"],
		]},
	],
	# ---------- Gawai Dayak ----------
	"gawai": [
		{"id": "long_mat", "at": "eve", "see": ["mat_unroll", "mat_pat"], "say": [
			["为什么要把席子一张接一张？", "Why join one mat to the next?", "Kenapa tikar disambung-sambung?"],
			["每家门前都铺到，今晚全屋的人就坐在同一张席子上。", "So it runs past every door. Tonight the whole house sits on one mat.", "Supaya sampai ke setiap pintu. Malam ni seisi rumah duduk setikar."],
		]},
		{"id": "greed", "at": "eve", "who": "ka", "see": ["mat_drag"], "say": [
			["他们为什么把破东西往篮子里丢？", "Why are they throwing old things into that basket?", "Kenapa barang buruk dibuang ke dalam bakul tu?"],
			["连同贪心一起丢出去。心里还贪，节就过不好。", "That's greed, going out with them. A feast can't start with greed in the house.", "Tamak pun dibuang sekali. Kalau masih tamak, tak elok Gawai kita."],
			["叔叔差点把好罐子也丢了！", "Uncle nearly threw in a good pot!", "Pak cik hampir buang periuk elok!"],
			["高兴过了头。幸好婶婶看见。", "He got carried away. Lucky Auntie was watching.", "Terlebih seronok. Nasib baik mak cik nampak."],
		]},
		{"id": "plate_by_plate", "at": "eve", "who": "ka", "see": ["mat_fill"], "say": [
			["他为什么一盘一盘慢慢放？", "Why does he fill the plates so slowly?", "Kenapa dia isi piring perlahan-lahan?"],
			["招待谁都不能急。先敬看不见的，再请客人，最后才轮到我们。", "Nobody is served in a hurry. First those we can't see, then guests, then us.", "Melayan tak boleh gopoh. Dulu yang tak nampak, lalu tetamu, baru kita."],
		]},
		{"id": "seven", "at": "eve", "see": ["mat_fill"], "say": [
			["为什么是七盘？", "Why seven plates?", "Kenapa tujuh piring?"],
			["我们这里，过大节就摆七盘。别条河的人，数法也许不同。", "Here it is seven for a feast. Other rivers count in their own way.", "Di sini, tujuh untuk Gawai. Orang sungai lain ada kiraannya sendiri."],
		]},
		{"id": "one_cup", "at": "eve", "see": ["#mat_cup"], "say": [
			["这么多人，怎么只有一个小杯？", "So many people, and just one little cup?", "Ramai begini, satu cawan kecil saja?"],
			["这叫长寿水。一起沾过唇，心里的气就放下了。", "It's the water of long life. Share it, and old quarrels are laid down.", "Itu air panjang umur. Bila dikongsi, yang bermasam muka pun berbaik."],
			["我也有份吗？", "Is there some for me?", "Saya pun dapat?"],
			["有。你那杯是清水，祝福是一样的。", "There is. Yours is plain water, and the wish is the same.", "Dapat. Awak punya air kosong, doanya sama saja."],
		]},
		{"id": "one_dancer", "at": "eve", "see": ["ngajat"], "say": [
			["怎么只有一个人跳？", "Why does only one of them dance?", "Kenapa seorang saja yang menari?"],
			["这样大家才看得清他。下一个轮到你。", "So that we can all see him. Next, it's you.", "Supaya semua boleh tengok. Lepas ni giliran awak."],
		]},
		{"id": "miring", "at": "eve", "say": [
			["今晚为什么要摆那么多小盘的食物？", "Why are so many little dishes set out tonight?", "Kenapa banyak piring kecil diatur malam ni?"],
			["叫米令，献给神灵和祖先，谢谢他们照看今年的收成。", "It's miring, for the gods and our ancestors, in thanks for the harvest.", "Itu miring, untuk dewa dan nenek moyang, tanda syukur atas tuaian."],
		]},
		{"id": "late_gong", "at": "eve", "see": ["gawai_gong"], "say": [
			["夜这么深，怎么敲起锣来？", "A gong, so late at night?", "Dah lewat malam, kenapa palu gong?"],
			["达雅节到了！大家举杯，互相祝愿长寿。", "It's Gawai! We all raise a cup, and wish each other long life.", "Gawai dah tiba! Semua angkat cawan, doakan panjang umur."],
			["我举一杯水，可以吗？", "May mine be water?", "Boleh saya angkat air kosong?"],
			["当然可以，心意到了就好。", "Of course. It's the wish that counts.", "Tentu boleh. Yang penting niatnya."],
		]},
		{"id": "greeting", "who": "gh", "say": [
			["“Gayu guru, gerai nyamai”是什么意思？", "What does \"Gayu guru, gerai nyamai\" mean?", "Apa maksud \"Gayu guru, gerai nyamai\"?"],
			["祝你长寿、健康、日子舒服。", "Long life, good health and an easy heart to you.", "Panjang umur, sihat, hidup senang."],
			["那你也一样，gayu guru！", "And gayu guru to you, too!", "Awak pun, gayu guru!"],
		]},
		{"id": "first_cup", "who": "gh", "say": [
			["我才进门，就递我一杯？", "A cup, and I'm hardly through the door?", "Baru masuk, dah dihulur cawan?"],
			["这是给客人洗尘的规矩，先润润喉再聊天。", "That's how we welcome a guest. Wet your throat, then talk.", "Begitulah kami menyambut tetamu. Basahkan tekak dulu."],
			["我不喝酒的。", "I don't take wine.", "Saya tak minum tuak."],
			["那就喝水，一样欢迎！", "Then water. You're just as welcome!", "Air kosong pun ada. Sama juga mesranya!"],
		]},
		{"id": "ngajat", "see": ["ngajat", "ngajat_ruai"], "say": [
			["跳雅吉舞的人在学什么？", "What is the ngajat dancer showing?", "Penari ngajat tu menggayakan apa?"],
			["听说是学林子里的大鸟，慢慢张开翅膀。", "The great argus of the forest, they say, slowly opening its wings.", "Katanya burung ruai di rimba, membuka sayapnya perlahan-lahan."],
			["头上的羽毛真好看。", "What fine feathers on his head.", "Cantik bulu di kepalanya."],
			["那是犀鸟的羽毛，我们很看重它。", "Hornbill feathers. We think highly of that bird.", "Bulu kenyalang. Burung itu kami muliakan."],
		]},
		{"id": "rice_spirit", "say": [
			["稻子收完了，为什么还要谢它？", "The rice is in. Why thank it still?", "Padi dah dituai. Kenapa berterima kasih lagi?"],
			["我们相信稻子也有灵魂。待它好，它明年才肯来。", "We believe rice has a spirit. Treat it well, and it comes again.", "Kami percaya padi ada semangat. Bila dilayan baik, ia datang lagi."],
		]},
		{"id": "ruai", "see": ["@rumah_panjang"], "say": [
			["这么长的长廊，是谁家的？", "Whose is this long gallery?", "Ruai panjang ni milik siapa?"],
			["是大家的。门里是各家，门外的长廊全屋人共用。", "Everyone's. Behind each door is a family. The ruai belongs to all of us.", "Milik semua. Di balik pintu, bilik masing-masing. Ruai dikongsi."],
			["难怪过节这么热闹！", "No wonder the feasts are so merry!", "Patutlah Gawai meriah!"],
		]},
		{"id": "taboh", "see": ["ngajat", "ngajat_ruai", "ngajat_pua"], "say": [
			["他们怎么知道什么时候踏脚？", "How do they know when to step?", "Macam mana mereka tahu bila nak melangkah?"],
			["听 taboh，大锣、小锣和鼓一起敲。锣慢，脚也慢。", "They listen to the taboh, gongs and drum together. Slow gong, slow foot.", "Ikut taboh, gong dan gendang. Gong perlahan, kaki pun perlahan."],
			["我的脚自己动起来了！", "My feet have started by themselves!", "Kaki saya dah bergerak sendiri!"],
		]},
		{"id": "belikan", "who": "gh", "say": [
			["你们也弹沙贝琴吗？", "Do you play the sape here as well?", "Di sini pun orang main sape?"],
			["那是上游人家的琴。我们的叫 belikan，三根弦，性子急。", "No, that's from upriver. Ours is the belikan: three strings, always in a hurry.", "Sape itu dari hulu. Kami ada belikan, tiga tali, rentaknya pantas."],
			["怎么很少听见？", "Why does one hear it so seldom?", "Kenapa jarang kedengaran?"],
			["会弹的人不多了。晚上静下来，你再仔细听。", "Few can play it. Listen for it when the evening is quiet.", "Tak ramai yang pandai. Dengarlah bila malam dah sunyi."],
		]},
		{"id": "when", "say": [
			["哪一天过节，是谁定的？", "Who decides the day of the feast?", "Siapa yang tentukan hari Gawai?"],
			["看稻子。哪间长屋的米进了仓，就轮到它请客。", "The rice does. When a longhouse has its rice in, it calls the guests.", "Padi yang tentukan. Bila padi dah disimpan, rumah itu menjemput tetamu."],
			["那可以一间一间吃过去！", "Then one could eat from house to house!", "Bolehlah makan dari rumah ke rumah!"],
			["你的肚子受得了就行。", "If your belly can bear it.", "Kalau perut awak tahan."],
		]},
		{"id": "one_by_one", "who": "gh", "see": ["#gawai_guests"], "say": [
			["为什么要一个一个上梯子？", "Why do we go up the ladder one at a time?", "Kenapa kami naik tangga seorang demi seorang?"],
			["每位客人都要好好迎接，不能一堆人一起招呼过去。", "So that each guest is properly welcomed. Nobody is greeted in a heap.", "Supaya setiap tetamu disambut elok-elok, bukan ramai-ramai sekali gus."],
		]},
		{"id": "second_cup", "who": "kh", "see": ["#gawai_guests"], "say": [
			["喝了第二杯，大家笑什么？", "Why does everyone laugh at the second cup?", "Kenapa semua ketawa pada cawan kedua?"],
			["第一杯还是客人，第二杯就是自己人了，高兴嘛。", "At the first you're a guest. At the second you're one of us, and we're glad.", "Cawan pertama, tetamu. Cawan kedua, dah macam saudara!"],
			["我喝的是水，也算吗？", "Mine was water. Does that count?", "Saya punya air kosong. Kira juga?"],
			["算！一口就够，喝什么都行。", "It does! One sip of anything will do.", "Kira! Seteguk pun cukup, minum apa saja."],
		]},
		{"id": "ring", "who": "gh", "see": ["ngajat_ruai", "ngajat_pua", "ngajat_frog"], "say": [
			["围了这么大一圈，只出来一个人跳？", "Such a big ring, and a single dancer?", "Bulatan sebesar ini, penarinya seorang saja?"],
			["一起跳，谁也看不清谁。轮着来，人人都有被看见的时候。", "If all dance, nobody is looked at. This way each has a moment.", "Kalau semua menari, siapa yang tengok? Begini, setiap orang dapat giliran."],
			["那下一个是谁？", "And who is next?", "Lepas ni siapa?"],
			["今天我们这样玩：树上的饭包递给谁，就轮到谁。", "Today we do it like this: whoever is handed the rice parcel off the tree.", "Hari ini begini caranya: siapa dapat bungkusan nasi dari pokok itu."],
		]},
		{"id": "argus_floor", "who": "kh", "see": ["ngajat_ruai"], "say": [
			["他还没跳，怎么先用手扫地？", "Why does he brush the ground before he dances?", "Kenapa dia sapu tanah dulu sebelum menari?"],
			["林子里的大鸟 ruai 起舞前，会先把自己的场子清干净。他学的就是它。", "The ruai, the great argus, clears its own floor before it dances. He is being that bird.", "Burung ruai pun bersihkan gelanggangnya dulu. Dia meniru burung itu."],
		]},
		{"id": "frog_dance", "who": "gh", "see": ["ngajat_frog"], "say": [
			["那孩子是在学青蛙吗？", "Is that child being a frog?", "Budak itu tiru katak ke?"],
			["对，这种舞就是跳来逗大家开心的。想笑就笑！", "Yes. That dance is there to make us merry, so do laugh!", "Ya. Tarian itu memang untuk menghiburkan orang. Ketawalah!"],
		]},
		{"id": "pua_dance", "who": "kh", "see": ["ngajat_pua"], "say": [
			["她为什么搭着一块布跳舞？", "Why does she dance with a cloth over her arms?", "Kenapa dia menari dengan kain di lengan?"],
			["那是 pua，一根线一根线织出来的。这么好的布，要给大家看看。", "It's a pua, woven thread by thread. A cloth like that ought to be seen.", "Itu pua, ditenun benang demi benang. Kain secantik itu patut ditunjukkan."],
		]},
		{"id": "four_players", "who": "kh", "see": ["taboh_row", "taboh_great", "taboh_middle", "taboh_drum"], "say": [
			["他为什么老是敲同一下？", "Why does he keep on playing the same stroke?", "Kenapa dia asyik palu yang sama saja?"],
			["每个人只管自己那几下，四个人合起来才成调子。", "Each of the four has a few strokes to mind. Only together are they a tune.", "Masing-masing jaga paluan sendiri. Bila berempat, barulah jadi lagu."],
			["那少一个人呢？", "And if one is missing?", "Kalau kurang seorang?"],
			["那就缺了一块，跳舞的脚会踩空。", "Then there's a hole in it, and the dancer steps into it.", "Berlubanglah lagunya, dan penari pun tersilap langkah."],
		]},
	],
	# ---------- the day after Gawai: the mat is rolled up ----------
	"gawai_after": [
		{"id": "rolled_up", "who": "ka", "say": [
			["可以不要卷起来吗？", "Can't we leave the mat out?", "Tak boleh ke tikar ni dibiarkan?"],
			["席子一卷，达雅节就过完了。明年再铺。", "Once it's rolled up, Gawai is over. We'll lay it again next year.", "Bila dah digulung, habislah Gawai. Tahun depan kita bentang lagi."],
			["那我再坐一会儿。", "Then I'll sit on it a little longer.", "Kalau begitu, saya duduk sekejap lagi."],
		]},
		{"id": "gong_covered", "say": [
			["锣为什么也盖起来了？", "Why is the gong covered as well?", "Kenapa gong pun ditutup?"],
			["它也该歇一歇了。接下来，要想想田里的活。", "It has earned its rest. It's time to think of the fields again.", "Gong pun perlu berehat. Dah tiba masa kita ingat kerja ladang."],
		]},
	],
	# ---------- the Harvest Fair ----------
	"fair": [
		{"id": "after_harvest", "who": "aa", "say": [
			["为什么收成以后才办市集？", "Why is the fair after the harvest?", "Kenapa pesta ni selepas menuai?"],
			["谷仓满了，手也闲了，正好拿多的换缺的。", "The barns are full and hands are free. We trade what we can spare.", "Jelapang penuh, tangan lapang. Boleh tukar yang lebih dengan yang kurang."],
		]},
		{"id": "price", "who": "aa", "see": ["=stall"], "say": [
			["瓜果这么好，怎么不卖贵一点？", "Such fine fruit. Why not ask more for it?", "Buah elok begini, kenapa tak jual mahal sikit?"],
			["邻居吃了说好，明年还来找我，那才值钱。", "If a neighbour likes it, they'll be back next year. That's worth more.", "Kalau jiran puas hati, tahun depan datang lagi. Itu lebih berharga."],
			["那我先吃一个，再告诉你好不好。", "Let me eat one, and I'll tell you if it's good.", "Biar saya makan satu dulu, baru saya beritahu."],
			["又来了！去年你也是这样！", "Again? You did that last year!", "Lagi? Tahun lepas pun begitu!"],
		]},
		{"id": "everybody", "who": "aa", "say": [
			["今天怎么什么人都来了？", "Everyone in the world seems to be here!", "Macam-macam orang datang hari ini!"],
			["山里的带藤，海边的带鱼。缺什么，这里都碰得到。", "Rattan from the hills, fish from the shore. We all find what we need.", "Orang bukit bawa rotan, orang laut bawa ikan. Semua ada di sini."],
		]},
		{"id": "tops", "who": "aa", "say": [
			["为什么收成了就爱比陀螺？", "Why spin tops at harvest time?", "Kenapa main gasing lepas menuai?"],
			["田里没活了，晒谷的空地正好用来玩。", "The field work is done, and there's dry open ground to play on.", "Kerja sawah dah habis, tanah lapang pun kering. Eloklah bermain."],
			["谁转得最久？", "And who spins the longest?", "Siapa pusing paling lama?"],
			["听说是你隔壁那个老人家！", "Your old neighbour, they say!", "Katanya orang tua sebelah rumah awak tu!"],
		]},
	],
	# ---------- the Sultan's Birthday ----------
	"sultan": [
		{"id": "yellow", "who": "aa", "say": [
			["为什么只有苏丹打黄伞？", "Why does only the Sultan have a yellow parasol?", "Kenapa hanya Sultan ada payung kuning?"],
			["黄色是王家的颜色，别人不能随便穿出来。", "Yellow is the royal colour. The rest of us don't wear it in public.", "Kuning warna diraja. Orang lain tak boleh memakainya sesuka hati."],
			["幸好我今天穿别的颜色。", "A good thing I'm not in yellow today.", "Nasib baik saya tak pakai kuning hari ini."],
		]},
		{"id": "daulat", "who": "aa", "say": [
			["“Daulat Tuanku”是什么意思？", "What does \"Daulat Tuanku\" mean?", "Apa maksud \"Daulat Tuanku\"?"],
			["愿君主福泽长存。大家齐声喊，是祝福，也是敬意。", "Long live the king, and his blessing on us. We call it out in his honour.", "Semoga raja diberkati dan berpanjangan. Kita seru tanda hormat."],
			["那我喊大声一点！", "Then I'll shout louder!", "Kalau begitu saya seru kuat-kuat!"],
		]},
		{"id": "sembah", "who": "aa", "say": [
			["见君主时，手为什么举到额头？", "Why raise the hands to the brow before the Sultan?", "Kenapa tangan diangkat ke dahi di depan Sultan?"],
			["这叫 sembah，是见君主的礼。双手合好，头低下来。", "That's the sembah, the greeting for a ruler. Palms together, head bowed.", "Itu sembah, cara menghadap raja. Tangan dirapat, kepala tunduk."],
		]},
		{"id": "nobat", "who": "aa", "say": [
			["听说君主有自己的乐队？", "Is it true the Sultan has his own players?", "Betul ke Sultan ada pemuzik sendiri?"],
			["叫诺巴，有鼓有笛。一听到，就知道君主驾到。", "The nobat, with drums and pipes. When it sounds, the ruler is there.", "Nobat, ada gendang dan serunai. Bila berbunyi, raja ada di situ."],
			["别人不能奏吗？", "May nobody else play it?", "Orang lain tak boleh main?"],
			["不能，那是君主才有的。", "No. It belongs to the ruler alone.", "Tak boleh. Itu hak raja sahaja."],
		]},
		{"id": "silat", "who": "aa", "say": [
			["君主生日，为什么要看武术？", "Why silat on the Sultan's birthday?", "Kenapa ada silat pada hari jadi Sultan?"],
			["那是祖辈传下来的功夫，献给君主，也让大家安心。", "It's the art our elders handed down. We show it in his honour.", "Itu ilmu warisan orang tua. Dipersembahkan sebagai tanda hormat."],
			["看起来像跳舞。", "It looks like a dance.", "Nampak macam menari."],
			["像吧？可别站太近！", "Doesn't it? But don't stand too close!", "Kan? Tapi jangan berdiri dekat sangat!"],
		]},
		{"id": "our_day", "who": "aa", "say": [
			["君主生日，怎么全村都过节？", "It's his birthday. Why do we all have a feast?", "Hari jadi baginda, kenapa sekampung berpesta?"],
			["苏丹守着大家的平安。苏丹安康，甘榜也安心。", "He keeps the peace for all of us. If he is well, we rest easy.", "Baginda menjaga keamanan kita. Baginda sihat, kita pun tenang."],
		]},
	],
	# ---------- Sports Day ----------
	"sukan": [
		{"id": "mixed_teams", "who": "aa", "say": [
			["为什么把各族的人编在一队？", "Why mix the communities in every team?", "Kenapa setiap pasukan campur semua kaum?"],
			["拉起绳子来，谁还分你我？一条绳，一条心。", "Once you pull on one rope, there's no yours and mine.", "Bila tarik tali yang sama, tiada lagi awak dan saya."],
		]},
		{"id": "rattan_ball", "who": "aa", "say": [
			["踢的球为什么用藤编？", "Why is the ball woven from rattan?", "Kenapa bola tu dianyam daripada rotan?"],
			["藤又轻又弹，踢在脚上也不太疼。", "Rattan is light and springy, and kind to the foot.", "Rotan ringan dan melantun, tak sakit sangat kaki."],
			["可以用手吗？", "May I use my hands?", "Boleh guna tangan?"],
			["不行！用脚、用膝盖、用头，就看谁不让它落地。", "No! Feet, knees and head. The thing is to keep it up.", "Tak boleh! Kaki, lutut, kepala. Jangan bagi jatuh."],
		]},
		{"id": "garland", "who": "aa", "say": [
			["赢的人为什么戴花环？", "Why a garland for the winner?", "Kenapa pemenang dikalungkan bunga?"],
			["钱会花完。戴过花环，全村都记得你。", "Money gets spent. A garland, the whole kampung remembers.", "Duit habis dibelanjakan. Kalungan bunga, sekampung ingat."],
		]},
		{"id": "shake_hands", "who": "aa", "say": [
			["输了还要跟对手拉拉手？", "You lost, and still you clasp hands?", "Dah kalah, masih bersalam dengan lawan?"],
			["要啊。今天是对手，明天还要一起下田。", "Of course. Today we compete. Tomorrow we work the same field.", "Mestilah. Hari ini lawan, esok turun sawah bersama."],
			["说得对。明年我再赢你！", "True. But next year I'll beat you!", "Betul. Tahun depan saya menang pula!"],
		]},
		{"id": "tug", "who": "aa", "say": [
			["拔河有什么窍门？", "What's the trick to a tug-of-war?", "Apa rahsia tarik tambang?"],
			["别各拉各的。脚站稳，听人喊，一起用力。", "Don't each pull alone. Plant your feet, hear the call, pull as one.", "Jangan tarik ikut suka. Pasang kaki, dengar laungan, tarik serentak."],
			["那喊的人很重要！", "So the one who calls matters most!", "Jadi tukang laung tu penting!"],
			["对，所以找了嗓门最大的你。", "Yes. That's why we picked you. You're the loudest.", "Ya. Sebab itu kami pilih awak. Suara paling kuat."],
		]},
		{"id": "why_games", "who": "aa", "say": [
			["为什么每年都要办运动会？", "Why do we hold games every year?", "Kenapa tiap tahun ada sukan?"],
			["平时各忙各的。一起跑、一起喊，就都认识了。", "Other days we're all busy. Run and shout together, and you make friends.", "Hari biasa semua sibuk. Bila berlari dan bersorak bersama, jadi kawan."],
		]},
	],
	# ---------- Founding Day ----------
	"founding": [
		{"id": "why", "who": "aa", "say": [
			["开村日是记念什么？", "What do we remember on Founding Day?", "Apa yang diperingati pada Hari Kampung?"],
			["第一批人在这里上岸，搭起第一间屋子的日子。", "The day the first people came ashore and put up the first house.", "Hari orang pertama mendarat dan mendirikan rumah pertama."],
			["那时候只有几个人？", "Were there only a few of them?", "Waktu tu cuma beberapa orang?"],
			["几个人，一点米，还有很大的胆子。", "A handful of people, a little rice, and a great deal of courage.", "Beberapa orang, beras sedikit, dan hati yang berani."],
		]},
		{"id": "lantern_walk", "night": true, "at": "eve", "who": "aa", "say": [
			["今晚为什么提灯走一圈？", "Why walk round with lanterns tonight?", "Kenapa berjalan keliling bawa tanglung malam ni?"],
			["让孩子看看，村子是怎样一家一家亮起来的。", "So the children see how the kampung lit up, house by house.", "Supaya anak-anak nampak kampung ni jadi terang, rumah demi rumah."],
		]},
		{"id": "long_table", "who": "aa", "say": [
			["为什么要全村坐一张长桌？", "Why one long table for everybody?", "Kenapa semua duduk di satu meja panjang?"],
			["当年人少，一锅饭分着吃。现在人多了，还是一起吃。", "Once we were few and shared one pot. We are many now, and share still.", "Dulu orang sikit, seperiuk nasi dikongsi. Sekarang ramai, tetap makan sama."],
		]},
		{"id": "every_dish", "who": "aa", "see": ["=long_feast"], "say": [
			["菜为什么分开摆？", "Why are the dishes set apart?", "Kenapa lauk diasing-asingkan?"],
			["有人不吃猪肉，有人不吃牛肉，有人吃素。摆清楚，人人都吃得安心。", "Some eat no pork, some no beef, some no meat. So all can eat at ease.", "Ada tak makan babi, ada tak makan lembu. Begini semua boleh makan."],
			["想得真周到。", "How thoughtful.", "Telitinya."],
			["住在一起久了，自然就记得。", "Live side by side long enough, and one remembers.", "Dah lama berjiran, ingatlah."],
		]},
		{"id": "banners", "who": "aa", "say": [
			["每一族的旗子，为什么走在一起？", "Why do all the banners go together?", "Kenapa semua panji berarak bersama?"],
			["村子是大家一起盖的，少了谁都不行。", "We all built this kampung. It wouldn't stand without any of us.", "Kampung ni dibina bersama. Kurang seorang pun tak jadi."],
		]},
		{"id": "dances", "who": "aa", "say": [
			["一天里跳这么多种舞？", "So many dances in one day!", "Banyaknya tarian dalam sehari!"],
			["你学我的，我学你的，学久了就都是我们的。", "You learn mine, I learn yours. After a while they're all ours.", "Awak belajar tarian saya, saya belajar tarian awak. Lama-lama jadi milik kita."],
			["那你教我一步。", "Then teach me a step.", "Kalau begitu, ajar saya selangkah."],
			["来，先别踩到我的脚！", "Come on. First, not on my toes!", "Mari. Yang pertama, jangan pijak kaki saya!"],
		]},
	],
	# ---------- a wedding: by whose it is ----------
	"wedding_melayu": [
		{"id": "king_for_a_day", "see": ["=pelamin"], "say": [
			["新人为什么坐得像君王？", "Why do the two sit up there like a king and queen?", "Kenapa pengantin duduk macam raja?"],
			["结婚这一天，人人都让他们做一天的王，叫 raja sehari。", "On their wedding day they are \"raja sehari\", king and queen for a day.", "Hari ini mereka raja sehari. Semua orang meraikan mereka."],
			["那明天呢？", "And tomorrow?", "Esok pula?"],
			["明天就要自己洗碗啦！", "Tomorrow they wash their own bowls!", "Esok basuh pinggan sendirilah!"],
		]},
		{"id": "the_sash", "see": ["hd_sash", "=pelamin"], "who": "kh", "say": [
			["她们为什么拉布条拦住新郎？", "Why do they hold a sash across his way?", "Kenapa mereka tahan pengantin lelaki dengan selendang?"],
			["人家的女儿，哪能敲一次门就给？要他好好求一求。", "A daughter is not given at the first knock. He has to ask nicely.", "Anak orang, takkan sekali ketuk terus diberi. Kenalah minta elok-elok."],
			["那个小包里是什么？", "What's in the little packet?", "Apa dalam bungkusan kecil itu?"],
			["一点心意，逗大家笑的。", "A small thank-you, and a good laugh for everybody.", "Sedikit buah tangan, buat semua orang ketawa."],
		]},
		{"id": "the_fan", "see": ["hd_fan", "=pelamin"], "say": [
			["新娘为什么用扇子遮着脸？", "Why does the bride hide behind a fan?", "Kenapa pengantin perempuan berlindung di balik kipas?"],
			["那是最后一道门。扇子放下，两个人才见面。", "It's the last gate. When the fan sinks, the two see each other.", "Itulah pintu terakhir. Kipas turun, barulah mereka bertentang mata."],
		]},
		{"id": "egg_flower", "see": ["=egg_bank"], "who": "kh", "say": [
			["为什么送每个客人一个蛋？", "Why does every guest get an egg?", "Kenapa setiap tetamu dapat telur?"],
			["蛋里有新生命，是祝新人儿女满堂。", "There's new life in an egg. It's a wish for children in the new home.", "Telur tanda hidup baru. Doanya, semoga mereka beroleh anak."],
			["我的那朵花不吃，留着！", "I'm keeping the flower that goes with it!", "Bunganya saya nak simpan!"],
		]},
		{"id": "sprinkling", "see": ["=bless_stand"], "say": [
			["每家的婚礼都这样撒花瓣和米吗？", "Does every family scatter petals and rice like this?", "Semua keluarga tabur bunga dan beras begini?"],
			["不一定。有的人家只祝福几句，也一样好。", "No. Some families only say a good word, and that is just as well.", "Tidak. Ada keluarga yang cukup dengan ucapan baik, sama eloknya."],
		]},
		{"id": "blessing", "see": ["hd_act", "bless"], "say": [
			["客人为什么一个一个上前？", "Why do the guests go up one by one?", "Kenapa tetamu naik seorang demi seorang?"],
			["每人送新人一份祝福。各家做法不同，心意都一样。", "Each brings the couple a blessing. Families do it in their own ways.", "Setiap orang memberi restu. Cara lain-lain, niatnya sama."],
		]},
	],
	# ...and the evening before it
	"wedding_eve": [
		{"id": "henna", "see": ["=henna_dish"], "who": "kh", "say": [
			["她手心里绿绿的是什么？", "What's that green on her palms?", "Apa yang hijau di tapak tangannya itu?"],
			["是捣碎的指甲花叶。明天洗掉，手就红红的，人人都知道她是新娘。", "Pounded henna. Tomorrow her hands are red, and all can see she's the bride.", "Daun inai yang ditumbuk. Esok merahlah tangannya, tanda dia pengantin."],
		]},
		{"id": "one_by_one", "see": ["hd_pillow"], "say": [
			["为什么要一个一个来抹？", "Why does each of them put on a little?", "Kenapa setiap orang calit sedikit?"],
			["每人一点，就是每人一份祝福。她明天带着大家的手去。", "Each dab is a good wish. Tomorrow she takes all our hands with her.", "Setiap calit satu doa. Esok dia pergi bersama restu kita semua."],
		]},
		{"id": "candles", "see": ["hd_candle"], "say": [
			["手心上托着蜡烛跳舞，不怕烫吗？", "Dancing with candles on their palms! Isn't it hot?", "Menari dengan lilin di tapak tangan! Tak panas?"],
			["慢慢转，火就不晃。听说北边的村子最会跳。", "Turn slowly and the flame stays still. They say it's danced best in the north.", "Pusing perlahan, api pun tenang. Katanya orang utara paling pandai."],
		]},
	],
	"wedding_cina": [
		{"id": "tea", "say": [
			["新人为什么给长辈敬茶？", "Why do the couple serve tea to the elders?", "Kenapa pengantin hidangkan teh kepada orang tua?"],
			["谢谢他们养大自己。喝了这杯茶，就是一家人了。", "To say thank you for bringing them up. After the tea, all are one family.", "Tanda terima kasih kerana dibesarkan. Lepas minum, jadilah sekeluarga."],
		]},
		{"id": "red", "say": [
			["怎么到处都是红色？", "Why is everything red?", "Kenapa semuanya merah?"],
			["红色是喜气。东西也一对一对地摆，好事成双。", "Red is the colour of joy. And things come in pairs, like the couple.", "Merah warna gembira. Barang pun berpasangan, macam pengantin."],
		]},
	],
	"wedding_india": [
		{"id": "lifted", "see": ["hd_garland", "hd_both"], "who": "kh", "say": [
			["朋友们为什么把新郎抬起来？", "Why do his friends lift him up?", "Kenapa kawan-kawan mengangkat pengantin lelaki?"],
			["让新娘够不着，逗她呢！笑一笑，就不紧张了。", "So she has to stretch! It's a tease, and laughing takes the nerves away.", "Biar pengantin perempuan tak sampai! Bergurau, hilanglah gementar."],
		]},
		{"id": "yellow_rice", "see": ["=rice_tray", "hd_fist"], "say": [
			["为什么每个人手里都抓一把黄米？", "Why does everybody hold a handful of yellow rice?", "Kenapa semua orang pegang segenggam beras kuning?"],
			["等一下一起撒，就是大家一起祝福。姜黄的黄色是吉利的。", "We throw it all together, so the blessing comes from all. Turmeric is a lucky yellow.", "Nanti kita tabur serentak, restu daripada semua. Kuning kunyit membawa tuah."],
		]},
		{"id": "loud_drums", "see": ["tm_tie", "hd_throw"], "say": [
			["鼓声怎么忽然那么响？", "Why are the drums suddenly so loud?", "Kenapa gendang tiba-tiba kuat?"],
			["他在系 thali。鼓声一响，别的声音就进不来了。", "He's tying the thali. The drums keep every other sound away.", "Dia sedang mengikat thali. Bunyi gendang menutup segala bunyi lain."],
			["系几个结？", "How many knots?", "Berapa simpulan?"],
			["三个。为什么是三个，各家说法不一样。", "Three. Ask three families why, and you'll hear three reasons.", "Tiga. Sebabnya? Setiap keluarga ada cerita sendiri."],
		]},
		{"id": "round_the_fire", "see": ["hd_lead"], "say": [
			["他们为什么牵着手绕火走？", "Why do they walk round the fire hand in hand?", "Kenapa mereka berpimpin tangan mengelilingi api?"],
			["火是见证。从今天起，路要一起走。", "The fire is their witness. From today they go the same way.", "Api jadi saksi. Mulai hari ini, mereka sejalan."],
		]},
		{"id": "to_the_feet", "see": ["cs_pada"], "say": [
			["最后为什么向父母弯腰？", "Why do they bow to the parents last?", "Kenapa akhirnya mereka tunduk kepada ibu bapa?"],
			["没有父母，就没有今天。先谢过，再出门。", "Without them there'd be no today. You say thank you before you go.", "Tanpa mereka, tiadalah hari ini. Berterima kasih dulu, baru melangkah."],
		]},
		{"id": "garlands", "see": ["garland_give", "=garland_worn"], "say": [
			["他们为什么互相戴花环？", "Why do they garland each other?", "Kenapa mereka saling mengalungkan bunga?"],
			["你给我戴，我给你戴，就是说：我愿意跟你过日子。", "Each one is saying: I take you, gladly.", "Maknanya: saya terima awak dengan senang hati."],
		]},
	],
	"wedding_iban": [
		{"id": "five_pieces", "see": ["=nut_piece"], "who": "kh", "say": [
			["为什么要数槟榔有几块？", "Why count the pieces of the nut?", "Kenapa kira berapa keping pinang itu?"],
			["五块，就是五天后，他们一起回他妈妈家。", "Five pieces, so in five days they go to his mother's together.", "Lima keping, jadi lima hari lagi mereka pergi ke rumah ibunya."],
		]},
		{"id": "betel_box", "see": ["=betel_box"], "say": [
			["两位妈妈为什么互相递槟榔盒？", "Why do the two mothers pass the betel box?", "Kenapa kedua-dua ibu bertukar bekas sirih?"],
			["你吃我的，我吃你的，从此就是亲家。", "Each takes from the other. Now they're one family.", "Masing-masing makan sirih yang lain. Kini mereka berbesan."],
		]},
		{"id": "on_gongs", "see": ["=gong_seat"], "say": [
			["新人怎么坐在铜锣上？", "Why do the couple sit on gongs?", "Kenapa pengantin duduk di atas gong?"],
			["铜锣是家里的宝贝。坐在上面，盼日子像它一样又稳又响亮。", "Gongs are a family's treasure. May their life be as solid, and as well heard.", "Gong itu harta keluarga. Semoga hidup mereka kukuh dan masyhur."],
		]},
		{"id": "the_pua", "see": ["=pua_folded", "=pua_worn"], "say": [
			["披在他们肩上的是什么布？", "What cloth is that round their shoulders?", "Kain apa yang disangkut di bahu mereka?"],
			["是 pua kumbu，家里的女人一根线一根线织的。大事才拿出来。", "A pua kumbu. The women of the house wove it thread by thread. It's for great days.", "Pua kumbu, tenunan orang perempuan rumah ini. Untuk hari besar."],
		]},
	],
	"wedding_kadazan": [
		{"id": "big_pan", "see": ["=rice_mat"], "who": "kh", "say": [
			["才两个人，为什么用这么大的锅？", "Why such a big pan for only two?", "Kenapa kuali sebesar itu untuk dua orang?"],
			["这样，家里的饭就永远够吃。", "So there will always be enough.", "Supaya nasi di rumah mereka sentiasa cukup."],
			["够我也来吃吗？", "Enough for me too?", "Cukup untuk saya juga?"],
			["当然够！来，这包给你。", "Of course! Here, this leaf is yours.", "Mestilah! Nah, bungkus ini untuk awak."],
		]},
		{"id": "feed_each_other", "see": ["=rice_mat"], "say": [
			["他们为什么互相喂饭？", "Why do they feed each other?", "Kenapa mereka saling menyuap?"],
			["以后你照顾我，我照顾你。第一口就从今天开始。", "From now on each looks after the other. It begins with this mouthful.", "Lepas ini saling menjaga. Mulanya dengan sesuap nasi hari ini."],
		]},
	],
	"wedding": [
		{"id": "he_comes_to_her", "see": ["procession", "gong_w", "drum_walk", "kompang_walk"], "say": [
			["为什么新郎要走到新娘这边来？", "Why does the groom come to the bride?", "Kenapa pengantin lelaki datang ke tempat pengantin perempuan?"],
			["是他来求亲嘛。带着鼓声来，全村都替他作证。", "He's the one who asks. And with drums, so the whole kampung knows he means it.", "Dialah yang meminang. Datang dengan paluan, satu kampung jadi saksi."],
		]},
		{"id": "everyone_helps", "say": [
			["怎么全村都来帮忙？", "Has the whole kampung come to help?", "Satu kampung datang menolong?"],
			["叫 gotong-royong。今天你帮我，明天我帮你，再大的喜事也不累。", "Gotong-royong. You help me today, I help you tomorrow. It's lighter so.", "Gotong-royong. Hari ini awak tolong saya, esok saya tolong awak."],
			["那我帮忙吃！", "I'll help with the eating!", "Saya tolong makan!"],
			["这个你最会了。", "You're best of all at that.", "Yang itu memang awak pandai."],
		]},
	],
	# ---------- a new baby ----------
	"birth_melayu": [
		{"id": "seven_snips", "see": ["=lock_bowl", "hd_both"], "who": "kh", "say": [
			["为什么每个人都剪一点点头发？", "Why does everyone snip a little hair?", "Kenapa setiap orang gunting sedikit rambut?"],
			["每人剪一点，每人祝福一次。娃娃就认识大家了。", "A snip and a good wish from each. That's how we welcome a child.", "Setiap orang gunting sedikit, beri satu doa. Begitulah kita menyambut anak."],
			["会疼吗？", "Does it hurt?", "Sakit tak?"],
			["不疼，你看，还睡着呢。", "Not a bit. Look, still asleep.", "Tak. Tengok, masih lena."],
		]},
		{"id": "sashes", "see": ["hd_draw"], "say": [
			["为什么用布带拉摇篮？", "Why draw the cradle by its sashes?", "Kenapa buaian ditarik dengan selendang?"],
			["坐着就能轮流摇，谁也不累。这一天，摇篮也穿新衣。", "So we can take turns, and nobody tires. Today even the cradle wears its best.", "Boleh bergilir-gilir, tak ada yang penat. Hari ini buaian pun berhias."],
		]},
		{"id": "some_do_not", "say": [
			["家家都这样庆祝吗？", "Does every family do it this way?", "Semua keluarga buat begini?"],
			["各家不同。有的只请邻居吃一顿饭，娃娃一样有福。", "No, it differs. Some just share a meal, and the child is as well loved.", "Lain keluarga, lain caranya. Ada yang cukup menjamu jiran."],
		]},
	],
	"birth_india": [
		{"id": "the_name", "see": ["=in_sling", "hd_whisper", "hd_aloud"], "who": "kh", "say": [
			["爷爷在娃娃耳边说什么？", "What does Grandfather say in the baby's ear?", "Apa yang datuk bisikkan di telinga bayi?"],
			["说名字，轻轻说三次。自己的名字，要自己先听见。", "The name, three times, softly. The one it belongs to should hear it first.", "Namanya, tiga kali, perlahan-lahan. Tuannya mesti dengar dahulu."],
		]},
		{"id": "which_day", "say": [
			["为什么不是一出生就取名？", "Why wasn't it named on the day it was born?", "Kenapa tak dinamakan pada hari lahir?"],
			["等妈妈休息好了，再请大家来。等几天，每家不一样。", "We wait till the mother has rested. How many days differs from house to house.", "Tunggu ibunya cukup rehat. Berapa hari, lain rumah lain kiraannya."],
		]},
	],
	"birth_bangles": [
		{"id": "hears_them", "see": ["=bangle_stand", "hd_shake"], "who": "kh", "say": [
			["为什么给她戴那么多手环？", "Why does she get so many bangles?", "Kenapa dia dipakaikan banyak gelang?"],
			["玻璃叮叮响，肚子里的娃娃听得见。", "Glass rings when she moves, and the child inside can hear it.", "Gelang kaca berdenting, anak dalam kandungan pun mendengarnya."],
		]},
		{"id": "shake_them", "see": ["hd_shake"], "say": [
			["她为什么摇手？", "Why is she shaking her arms?", "Kenapa dia goyangkan tangan?"],
			["让我们也听听！娃娃在里面听着，就知道妈妈在。", "So that we hear it too! The child listens, and knows its mother is there.", "Biar kita pun dengar! Anak itu mendengar dan tahu ibunya ada."],
		]},
	],
	"birth_kadazan": [
		{"id": "one_lock", "see": ["=shell_bowl"], "who": "kh", "say": [
			["奶奶为什么剪下一撮头发？", "Why does Grandmother cut one lock?", "Kenapa nenek gunting sejemput rambut?"],
			["第一次剪发，全家都要在。头发收在椰壳里，不能乱丢。", "It's the first haircut, so we're all here. The lock is kept in a shell.", "Gunting rambut pertama, semua mesti ada. Rambutnya disimpan dalam tempurung."],
		]},
	],
	"birth": [
		{"id": "small_foot", "see": ["=in_sling", "=sling"], "say": [
			["为什么只摸小脚，不摸脸？", "Why touch the little foot, and not the face?", "Kenapa sentuh kaki kecilnya, bukan muka?"],
			["娃娃睡着，脸要留着做梦。摸摸脚，就算打过招呼了。", "It's asleep, so let the face dream. A touch on the foot is hello enough.", "Dia sedang tidur, biar bermimpi. Sentuh kaki, sudah kira bertegur sapa."],
		]},
		{"id": "cradle", "say": [
			["摇篮为什么要一直摇？", "Why keep the cradle rocking?", "Kenapa buaian kena dihayun selalu?"],
			["摇一摇，唱几句，娃娃就觉得还在妈妈怀里。", "Rock a little, sing a little, and the baby feels held.", "Hayun sikit, nyanyi sikit, rasa macam dalam dakapan ibu."],
			["唱得我也想睡了。", "It's making me sleepy too.", "Saya pun jadi mengantuk."],
		]},
		{"id": "gifts", "say": [
			["大家怎么都带东西来？", "Why does everyone bring something?", "Kenapa semua orang bawa buah tangan?"],
			["添了娃娃，家里忙。邻居帮一点，做妈妈的就能多歇歇。", "A new baby keeps a house busy. With a little help, the mother can rest.", "Ada bayi, rumah sibuk. Jiran tolong sikit, dapatlah ibunya berehat."],
		]},
	],
	# ---------- small everyday scenes of the Iban (Beginnings, HillDays) ----------
	"bath_iban": [
		{"id": "to_the_river", "see": ["#bath_iban"], "who": "kh", "say": [
			["为什么要抱新生的孩子去河边？", "Why carry a new child to the river?", "Kenapa bayi baru dibawa ke sungai?"],
			["让河认识他。我们喝它的水，走它的路。", "So the river knows who it is. We drink from it, and it is our road.", "Supaya sungai kenal dia. Airnya kita minum, alirannya jalan kita."],
		]},
		{"id": "it_cried", "see": ["laugh"], "say": [
			["孩子一哭，大家怎么都笑了？", "Why did everyone laugh when it cried?", "Kenapa semua ketawa bila dia menangis?"],
			["哭得响，就是有力气。大家放心了，才笑。", "A loud cry is a strong one. They laughed because they were relieved.", "Kuat tangisnya, kuatlah badannya. Mereka ketawa sebab lega."],
		]},
		{"id": "every_door", "see": ["bb_touch"], "say": [
			["大家为什么都摸摸那块布？", "Why does everyone touch the cloth?", "Kenapa semua orang sentuh kain itu?"],
			["从今天起，他是长屋的人了。每一家都打个招呼。", "From today the child belongs to the longhouse. Every door says hello.", "Mulai hari ini dia orang rumah panjang. Setiap pintu menyapanya."],
		]},
	],
	"padi_pun": [
		{"id": "last_one", "see": ["#padi_pun"], "who": "gh", "say": [
			["为什么那一丛留到最后才割？", "Why cut that one last?", "Kenapa rumpun itu dituai paling akhir?"],
			["那是我家的 padi pun，外婆的妈妈传下来的，它认得回家的路。", "That's our padi pun. It came from my mother's mother, and it knows the way home.", "Itu padi pun kami, turun daripada nenek. Ia tahu jalan pulang."],
		]},
		{"id": "ear_by_ear", "see": ["bb_reap"], "who": "gh", "say": [
			["一穗一穗割，不慢吗？", "Isn't it slow, ear by ear?", "Tak lambatkah, setangkai demi setangkai?"],
			["小刀藏在手心里，稻子就不害怕。老人家是这么说的。", "Hidden in the palm, the knife won't frighten the rice, our old folk say.", "Pisau tersorok di tapak tangan, padi tak terkejut. Begitu kata orang tua."],
			["每一穗你都见过面了。", "And you have met every ear of it.", "Setiap tangkai pun sudah awak jumpa."],
		]},
	],
	"bird_day": [
		{"id": "called_twice", "see": ["#bird_day"], "who": "kh", "say": [
			["鸟说了什么？", "What did the bird say?", "Apa kata burung itu?"],
			["它又叫了一声。照我们的规矩，今天可以下种。", "It called once more. By our custom, today we may sow.", "Ia berbunyi sekali lagi. Ikut adat kami, hari ini boleh menugal."],
		]},
		{"id": "ask_first", "see": ["#bird_day"], "who": "kh", "say": [
			["为什么要先听鸟叫？", "Why do we listen to the bird first?", "Kenapa kita dengar burung dulu?"],
			["开地以前，先问一声。我爸爸这样做，我爷爷也这样做。", "We ask before we open the ground. My father did, and his father too.", "Sebelum buka tanah, kita tanya dulu. Bapa dan datuk saya pun begitu."],
		]},
	],
	"bird_home": [
		{"id": "stay_home", "see": ["#bird_home"], "who": "kh", "say": [
			["它今天说了什么？", "What did it say today?", "Apa katanya hari ini?"],
			["说今天是待在家里的日子。", "That today is a day for staying at home.", "Katanya, hari ini hari untuk duduk di rumah."],
			["那我们明天再来听。", "Then we'll come and listen again tomorrow.", "Kalau begitu, esok kita datang dengar lagi."],
		]},
	],
	"sowing": [
		{"id": "two_by_two", "see": ["bb_dibble"], "say": [
			["为什么一个戳洞，一个放种子？", "Why does one make the holes and another drop the seed?", "Kenapa seorang menugal, seorang lagi menabur benih?"],
			["前面的开路，后面的跟上。两双手合起来，很快就种完。", "One opens the ground, the next follows. With two pairs of hands it's soon done.", "Seorang buka tanah, seorang ikut. Dua pasang tangan, cepat siap."],
		]},
		{"id": "a_few", "see": ["bb_drop"], "say": [
			["一个洞里怎么只放几粒？", "Why only a few grains in each hole?", "Kenapa beberapa biji saja setiap lubang?"],
			["几粒就好。挤在一起，谁也长不高。", "A few are enough. Crowded together, none of them grows tall.", "Itu sudah cukup. Kalau bersesak, semuanya tak tinggi."],
		]},
	],
	"yarn_tread": [
		{"id": "with_feet", "see": ["bb_tread"], "say": [
			["线为什么要用脚踩？", "Why tread the yarn with your feet?", "Kenapa benang dipijak dengan kaki?"],
			["要踩到每一根线里去，颜色才留得住。", "The bath must get into every thread, or the colour won't stay.", "Airnya mesti meresap ke setiap benang, barulah warnanya kekal."],
		]},
		{"id": "arm_in_arm", "see": ["bb_tread"], "say": [
			["她们为什么搂着肩膀？", "Why do they hold each other's shoulders?", "Kenapa mereka berpaut bahu?"],
			["里面滑。一个人滑了，两个人扶着。", "It's slippery in there. If one slips, the others hold her.", "Licin di dalam tu. Kalau seorang tergelincir, yang lain menahannya."],
		]},
	],
}

static func of(key: String) -> Array:
	return TALKS.get(key, [])
