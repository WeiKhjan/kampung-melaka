class_name CardLines
extends RefCounted
## The one short sentence of each culture card: what is said first, under its picture (CardView). It says nothing that
## the full text (Cards.body) does not say; the full text waits behind "more". Order of languages: zh, en, ms.
## The measure, kept by the check `picbook`: at most 28 signs in Chinese, 14 words in English and in Malay.

const ZH_MAX := 28
const WORDS_MAX := 14

const LINE := {
	# buildings
	"istana": ["书里说，王宫的屋顶层层叠叠，共有七重。", "The old book gives the palace a roof of seven tiers.", "Kata kitab lama, bumbung istana bertingkat tujuh."],
	"rumah": ["不用一根铁钉，整间屋子可以拆开搬走。", "Not one nail: the whole house can be taken apart and moved.", "Tanpa sebatang paku, seluruh rumah boleh dibuka dan dipindahkan."],
	"sawah": ["割头几穗时把小刀藏在掌心，免得惊动稻魂。", "The first ears are cut with a hidden blade, not to frighten the rice.", "Tangkai pertama dituai dengan pisau tersembunyi, supaya semangat padi tidak terkejut."],
	"jeti": ["渔人乘着整根树干刳成的独木舟出海。", "Fishermen put to sea in canoes hollowed from a single tree trunk.", "Nelayan turun ke laut dengan perahu daripada sebatang kayu."],
	"kandang": ["傍晚，孩子们骑在水牛背上回家。", "At dusk the children ride home on the buffalo's back.", "Waktu senja, kanak-kanak pulang menunggang kerbau."],
	"pemburu": ["海船争买的许多货，是从丛林里一步步走出来的。", "Much that ships came to buy began as a walk in the jungle.", "Banyak barang yang dicari kapal bermula dengan perjalanan kaki di rimba."],
	"balak": ["婆罗洲的铁木太重了，放进水里会沉。", "Borneo's ironwood is so heavy that it sinks in water.", "Kayu besi Borneo begitu berat sehingga tenggelam di dalam air."],
	"kebun": ["黑胡椒和白胡椒，是同一种果实。", "Black pepper and white pepper come from the very same berry.", "Lada hitam dan lada putih datang daripada buah yang sama."],
	"gudang": ["英语的货仓 godown，来自马来语 gudang。", "The English word 'godown' comes from the Malay gudang.", "Perkataan Inggeris 'godown' berasal daripada kata Melayu gudang."],
	"perigi": ["传说汉丽宝的井，再大的旱灾也没干过。", "Legend says the well of Hang Li Po's people has never run dry.", "Kata orang, perigi pengiring Hang Li Po tidak pernah kering."],
	"kedai": ["门面窄窄，里头却深得出奇，还开着天井。", "Narrow at the street, surprisingly deep inside, with wells of open air.", "Sempit di depan, tetapi memanjang jauh ke belakang dengan telaga udara."],
	"pelabuhan": ["风不转向，船就回不了家，只好在这里等。", "No ship could sail home until the wind turned, so they waited here.", "Kapal hanya boleh pulang apabila angin beralih, maka semuanya menunggu di sini."],
	"gelanggang": ["每一堂课，都以行礼开始，以行礼结束。", "Every lesson opens and closes with a salute of respect.", "Setiap latihan dibuka dan ditutup dengan tanda hormat."],
	"menara": ["敲响空心木，警报一屋传一屋，比人跑得快。", "Knocks on a hollow log ran from house to house faster than a runner.", "Bunyi ketukan kayu berongga lebih pantas daripada orang berlari."],
	"taman": ["每朵大红花只开一天，新花苞已在后面等着。", "Each hibiscus lasts a single day, while new buds wait behind it.", "Setiap bunga raya kembang sehari sahaja, dan kudup baharu sudah menunggu."],
	"pelita": ["斋月最后几夜，小路和楼梯边点起一排排小灯。", "In the last nights of Ramadan, rows of little lamps line the paths.", "Pada malam-malam akhir Ramadan, deretan pelita menerangi lorong dan tangga."],
	"kelapa": ["马来人说，椰树有一千种用处。", "Malays call the coconut the tree of a thousand uses.", "Orang Melayu menggelar kelapa pokok seribu guna."],
	"jalan": ["老满剌加真正的大路，是水路。", "In old Melaka the real highways were water.", "Di Melaka lama, jalan raya yang sebenar ialah sungai."],
	"masjid": ["马来世界的老清真寺没有圆顶，屋顶一层叠一层。", "The old mosques of the Malay world have tiered roofs, not domes.", "Masjid lama Alam Melayu berbumbung tingkat, tidak berkubah."],
	"tokong": ["同一座庙里，敬奉着佛、道、儒三教。", "One roof honours three teachings: Buddhist, Taoist and Confucian.", "Satu bumbung memuliakan tiga ajaran: Buddha, Tao dan Konfusianisme."],
	"kuil": ["老兴都庙、清真寺、华人庙同在「和谐街」。", "The old temple shares Harmony Street with a mosque and a Chinese temple.", "Kuil lama ini berkongsi Jalan Harmoni dengan masjid dan tokong Cina."],
	"bangsal": ["那时没有锯子：木匠用木楔把原木顺纹劈开。", "They had no saw: wooden wedges split the log along its grain.", "Tiada gergaji: baji kayu membelah balak mengikut ira."],
	"busut": ["木头闷在土堆里慢慢成炭，有人日夜守着。", "Under earth the wood slowly chars, and someone watches day and night.", "Di bawah tanah kayu menjadi arang perlahan-lahan, dijaga siang dan malam."],
	"pondok_serat": ["有一种布不用织，是把树皮敲打出来的。", "Some cloth is never woven at all: it is beaten from bark.", "Ada kain yang tidak ditenun, tetapi diketuk daripada kulit kayu."],
	"tenun": ["这织布机没有架子，织布的人往后一靠就绷紧了。", "This loom has no frame: the weaver leans back to pull it tight.", "Kek ini tiada rangka: penenun bersandar untuk menegangkannya."],
	"celup": ["布出缸时是绿的，一碰到空气就变成蓝。", "The cloth comes out green, and turns blue when the air touches it.", "Kain keluar berwarna hijau, lalu menjadi biru apabila disentuh udara."],
	"relau": ["锡熔成小块，四十块用藤捆成一大捆，当钱用。", "Tin was cast in little blocks, tied with rattan and used as money.", "Timah dituang menjadi bongkah kecil, diikat dengan rotan dan dijadikan wang."],
	"zirah": ["水牛皮护甲里垫木棉，再配一面藤编圆盾。", "Buffalo hide padded with kapok, and a round shield of coiled rattan.", "Kulit kerbau berlapik kekabu, dengan perisai bulat daripada rotan."],
	"gerai_kain": ["从前量布用自己的身体：手肘到指尖是一哈斯达。", "Cloth was measured on one's own arm, from elbow to fingertip.", "Dahulu kain diukur dengan lengan sendiri, dari siku ke hujung jari."],
	"tukang": ["不同的铁反复折叠锻打，刀身便现出银色花纹。", "Folded irons leave a silvery pattern in the blade.", "Lipatan besi meninggalkan corak keperakan pada bilah keris."],
	"sinseh": ["大夫按两手的脉，再从满墙小抽屉里抓药。", "He feels both wrists, then weighs herbs from a wall of little drawers.", "Dirasanya nadi kedua-dua tangan, lalu ditimbangnya ubat dari laci-laci kecil."],
	"chetti": ["仄迪人守着兴都信仰，说的却是马来话。", "The Chitty kept their Hindu faith and made Malay their mother tongue.", "Orang Chetti kekal beragama Hindu, dan bahasa ibundanya bahasa Melayu."],
	"lombong": ["木盘在流水里转一转，沙走了，锡留下来。", "Swirl a wooden pan in the stream: sand goes, tin stays.", "Pusingkan dulang di dalam air: pasir hanyut, bijih timah tinggal."],
	"kaamatan": ["最后一捆稻进仓，铜锣敲响，全村聚到一起。", "The last sheaf is in, the gongs sound, and the whole village gathers.", "Padi terakhir sudah masuk, gong dipalu dan seluruh kampung berkumpul."],
	"lihing": ["糯米和酒饼封进坛里几星期，倒出来金黄香甜。", "Weeks in a sealed jar turn rice into golden, sweet wine.", "Berminggu-minggu di dalam tempayan, pulut menjadi lihing yang keemasan dan manis."],
	"kedai_tuak": ["酒肆门口挂着「非清真」的牌子，人人看得懂。", "The tavern hangs out a NON-HALAL board that everyone can read.", "Kedai ini menggantung papan TIDAK HALAL yang jelas kepada semua."],
	"gawai": ["好吃的挂在小树上，跳舞的人绕着树取下来。", "Treats hang on a little tree, and dancers take them down.", "Makanan digantung pada pokok kecil, dan penari mengambilnya sambil menari."],
	"rumah_panjang": ["一座长屋，就是一整个村子。", "A longhouse is a whole village under one roof.", "Sebuah rumah panjang ialah sebuah kampung di bawah satu bumbung."],
	"tabib": ["在医师眼里，森林就是一个大药箱。", "The healer knew the forest as a medicine chest.", "Bagi tabib, hutan ialah peti ubat yang besar."],
	"hospital": ["有人病了，左邻右舍轮流来照料。", "When someone fell ill, the neighbours took turns to help.", "Apabila ada yang sakit, jiran tetangga bergilir-gilir membantu."],
	"sekolah": ["孩子们对着老师大声念，学会了字母。", "Children learned their letters by reciting aloud to the teacher.", "Kanak-kanak mengenal huruf dengan membaca kuat di hadapan guru."],
	"warung": ["不管哪一族，大家都坐在一起，聊到深夜。", "Everyone, of every background, sits down together late into the night.", "Semua orang, daripada semua kaum, duduk bersama hingga larut malam."],
	"pasar": ["从前满剌加的集市开在桥上，凉风从水面吹来。", "Melaka once had a market on a bridge, in the breeze above the water.", "Dahulu Melaka mempunyai pasar di atas jambatan, berangin di atas air."],
	"kubur": ["清明和开斋节，家人都来扫墓、祈祷。", "At Qingming and at Hari Raya, families come to tend the graves.", "Pada Qingming dan Hari Raya, keluarga datang membersihkan pusara."],
	"balai": ["这里的每一个节日，都从大会堂开始。", "In this kampung every festival begins here.", "Di kampung ini, setiap perayaan bermula di sini."],
	# festivals
	"raya": ["这天，晚辈向长辈请求原谅，家家开门迎客。", "The young ask their elders' forgiveness, and every house welcomes visitors.", "Yang muda memohon maaf kepada yang tua, dan setiap rumah menyambut tetamu."],
	"cny": ["除夕吃团圆饭，新年从新月一直过到月圆。", "It begins with a family dinner and ends under a full moon.", "Bermula dengan makan besar keluarga, berakhir di bawah bulan penuh."],
	"qingming": ["扫过墓、祭过祖，一家人就像野餐那样分着吃。", "After the prayers the family shares the food, rather like a picnic.", "Selepas sembahyang, keluarga berkongsi makanan, seakan-akan berkelah."],
	"thaipusam": ["信徒斋戒数周，然后捧着牛奶罐列队还愿。", "After weeks of fasting, devotees walk in procession with pots of milk.", "Selepas berminggu-minggu berpuasa, penganut berarak membawa belanga susu."],
	"theemithi": ["斋戒祈祷后，信徒赤脚走过炭火，踏进牛奶。", "After fasting and prayer, devotees cross glowing embers and step into milk.", "Selepas berpuasa dan berdoa, penganut melintasi bara lalu memijak susu."],
	"deepavali": ["一排排小油灯亮起，庆祝光明胜过黑暗。", "Rows of small lamps celebrate the victory of light over darkness.", "Deretan pelita kecil meraikan kemenangan cahaya ke atas kegelapan."],
	"kaamatan_fest": ["锣声里，人们张开双臂，像飞鸟一样跳舞。", "To the gongs, people dance with arms spread like soaring birds.", "Diiringi gong, orang menari dengan tangan terbuka seperti burung terbang."],
	"gawai_fest": ["感谢稻米丰收，各家的席子在长廊上接成一条。", "Thanks for the harvest, on mats joined into one along the gallery.", "Tanda syukur selepas menuai: semua tikar disambung menjadi satu di sepanjang ruai."],
	"open_house": ["过节时大门敞开，不论信什么，都请进来吃。", "At festival time every door is open: come in, sit down, eat.", "Pada musim perayaan pintu terbuka: masuklah, duduk dan makan."],
	"wedding": ["新郎新娘，就是当天的国王和王后。", "Bride and groom are king and queen for a day.", "Pengantin menjadi raja sehari."],
	"national": ["这一天全村歇工，同坐一张长席吃饭。", "Work stops, and the whole village eats from one long mat.", "Kerja berhenti, dan seluruh kampung makan di atas satu tikar panjang."],
	# legends
	"kancil": ["小小的白鼠鹿，一脚把猎狗踢进了河里。", "A tiny white mouse-deer kicked a hunting dog into the river.", "Seekor pelanduk putih yang kecil menendang anjing pemburu ke dalam sungai."],
	"hang_tuah": ["相传谁带着达明沙里宝剑，谁就不会受伤。", "Whoever bore the keris Taming Sari, they say, could not be wounded.", "Kata orang, sesiapa yang membawa keris Taming Sari tidak dapat dilukai."],
	"ledang": ["公主开出的聘礼，有一座金桥和一座银桥。", "The princess asked for a bridge of gold and a bridge of silver.", "Puteri itu meminta sebuah jambatan emas dan sebuah jambatan perak."],
	"badang": ["他抓住偷鱼的河妖，换来一身大力气。", "He caught the river spirit that stole his fish, and won enormous strength.", "Dia menangkap hantu sungai yang mencuri ikannya, lalu beroleh tenaga luar biasa."],
	"mahsuri": ["传说她流出白色的血，证明自己清白。", "Legend says her blood ran white, proof of her innocence.", "Menurut lagenda, darahnya putih, bukti dia tidak bersalah."],
	"sang_kancil_buaya": ["鼠鹿让鳄鱼排成一排，踩着它们的背过了河。", "The mouse-deer lined up the crocodiles and skipped across their backs.", "Sang Kancil menyuruh buaya berbaris, lalu melompat di atas belakang mereka."],
	# wildlife
	"harimau": ["马来西亚国徽上，是两只老虎扶着盾牌。", "Two tigers hold up the shield on Malaysia's coat of arms.", "Dua ekor harimau memegang perisai pada jata negara Malaysia."],
	"rusa": ["水鹿很害羞，夜里才悄悄来舔盐。", "A shy deer that comes to the salt licks at night.", "Rusa yang pemalu ini datang menjilat garam pada waktu malam."],
	"kerbau": ["它可以整个泡在水里，只露出鼻孔和牛角。", "It can bathe with only its nostrils and horns showing.", "Kerbau boleh berendam dengan hanya hidung dan tanduknya kelihatan."],
	"enggang": ["雌鸟封在树洞里，雄鸟从窄缝喂它几个月。", "For months he feeds her through a slit in the walled-up nest.", "Berbulan-bulan si jantan menyuapkan makanan melalui celah sarang."],
	"tapir": ["马来貘像是有半截身子浸过白漆。", "It looks as if it were dipped halfway in white paint.", "Tapir kelihatan seolah-olah separuh badannya dicelup cat putih."],
	"rafflesia": ["没有叶、没有茎，却开出世界最大的花之一。", "No leaves, no stem, yet one of the largest flowers on earth.", "Tanpa daun dan batang, bunganya antara yang terbesar di dunia."],
	"kelip": ["成千上万只一同闪烁，整棵树像一盏灯。", "Thousands flash together, so that a whole tree blinks like one lamp.", "Beribu-ribu ekor berkelip serentak, dan seluruh pokok berkerdip seperti pelita."],
	"penyu": ["母海龟会回到自己出生的那片海滩产蛋。", "She lays her eggs on the shore where she herself hatched.", "Penyu bertelur di pantai tempat ia sendiri menetas."],
	"bekantan": ["大鼻子让它的叫声更响，游泳也是好手。", "His great nose makes his call louder, and he swims well.", "Hidung besarnya menguatkan panggilannya, dan ia pandai berenang."],
	"orangutan": ["它每天傍晚都在高树上搭一个新睡窝。", "Each evening it bends branches into a fresh nest high in the trees.", "Setiap petang ia membuat sarang tidur baharu tinggi di atas pokok."],
	"durian_tree": ["它的花只在夜里开，由蝙蝠来传粉。", "Its flowers open only at night, and bats pollinate them.", "Bunganya kembang pada waktu malam dan didebungakan oleh kelawar."],
	# food
	"ketupat": ["米在椰叶编的小篮里煮，越胀越紧。", "Rice boiled in a little basket woven from coconut leaf.", "Nasi yang direbus di dalam sarung kecil daripada daun kelapa."],
	"lemang": ["糯米和椰浆灌进竹筒，在慢火边转上几小时。", "Rice and coconut milk in green bamboo, turned for hours beside the fire.", "Pulut dan santan di dalam buluh, dipusing berjam-jam di tepi api."],
	"rendang": ["小火煮上几小时，做好了能在路上放几个星期。", "Simmered for hours, it keeps for weeks on a journey.", "Direneh berjam-jam, rendang tahan berminggu-minggu dalam perjalanan."],
	"nasi_lemak": ["椰浆煮的饭，用蕉叶一包，就是农夫的早餐。", "Coconut rice in a banana leaf: a farmer's breakfast.", "Nasi santan berbungkus daun pisang: sarapan orang ke sawah."],
	"satay": ["小肉串在炭火上烤，厨师在旁边不停扇风。", "Small skewers over charcoal, while the cook fans the flames.", "Daging bercucuk di atas arang, sementara tukang masak mengipas api."],
	"roti_canai": ["师傅把面团在半空中甩得像布一样薄。", "The cook spins the dough in the air until it is thin as cloth.", "Doh diuli dan ditebar di udara hingga nipis seperti kain."],
	"teh_tarik": ["茶在两个杯子间拉成长长一条，一滴也不洒。", "Tea pulled in a long ribbon from mug to mug, never spilling a drop.", "Teh ditarik panjang dari cawan ke cawan tanpa tumpah setitik pun."],
	"cili": ["满剌加王朝的厨师，从来没见过辣椒。", "No cook of the Melaka sultanate ever saw a chilli.", "Tukang masak zaman Kesultanan Melaka tidak pernah melihat cili."],
	"kuih": ["绿色来自香兰叶，蓝色来自蝶豆花。", "Green from pandan leaf, blue from the butterfly-pea flower.", "Hijau daripada daun pandan, biru daripada bunga telang."],
	"hinava": ["不用火，酸柑汁就把鱼片「煮」熟了。", "No fire at all: sour lime juice firms the fresh fish.", "Tanpa api: air limau yang masam mengeraskan ikan segar."],
	"pansoh": ["鸡肉塞进竹筒里，染上竹子的清香。", "Chicken steamed in a bamboo tube, sweet with the scent of bamboo.", "Ayam dimasak di dalam buluh hingga harum bau buluh."],
	"tuak_lihing": ["长屋梯口的第一杯杜阿克，敬给客人。", "The first cup of tuak goes to the guest at the longhouse steps.", "Cawan tuak pertama untuk tetamu di kepala tangga rumah panjang."],
	"durian": ["气味传遍森林，连大象和老虎都闻香而来。", "Its smell carries through the forest and draws elephants and tigers.", "Baunya merentas hutan hingga memikat gajah dan harimau."],
	"rempah": ["肉豆蔻，当年只长在小小的班达群岛。", "Nutmeg grew on the tiny Banda islands alone.", "Buah pala hanya tumbuh di Kepulauan Banda yang kecil."],
	# crafts
	"keris": ["刀身像游动的蛇，弯数永远是单数。", "Its blade curves like a snake, always an odd number of times.", "Bilahnya berlok seperti ular, dan bilangan loknya sentiasa ganjil."],
	"batik": ["热蜡画过的地方，颜色染不进去。", "Where the hot wax lies, the colour cannot reach.", "Di tempat lilin panas dilukis, warna tidak dapat masuk."],
	"songket": ["金银线一针针挑进布里，一幅要织几个月。", "Gold thread is slipped in by hand; one length can take months.", "Benang emas disungkit satu demi satu; sehelai kain memakan masa berbulan-bulan."],
	"pua_kumbu": ["最有力量的花纹，据说是在梦里来的。", "The most powerful designs, they say, come to a weaver in a dream.", "Corak yang paling berkuasa, kata orang, datang dalam mimpi penenun."],
	"labu_sayong": ["黑陶壶微微渗水，里面的水就一直清凉。", "A little water seeps through the clay and keeps the rest cool.", "Sedikit air meresap keluar melalui tanah liat, maka air di dalamnya sejuk."],
	"wayang_kulit": ["一个人、一盏灯，演活整部史诗的所有角色。", "One man and one lamp bring a whole epic to life.", "Seorang dalang dan sebuah pelita menghidupkan seluruh hikayat."],
	"dondang_sayang": ["两位歌者即兴对唱班顿，你逗我、我答你。", "Two singers tease and answer each other in verses made on the spot.", "Dua penyanyi berbalas pantun yang dikarang di situ juga."],
	"kompang": ["弓邦鼓从不单独敲，几个节奏扣成一片。", "It is never played alone: simple beats lock into one rolling rhythm.", "Kompang tidak dipalu seorang diri: rentak-rentaknya berjalin menjadi satu."],
	"gamelan_gong": ["铜锣在这甘榜的每一个族群里都会响起。", "The gong sounds in every community of this kampung.", "Gong berbunyi dalam setiap kaum di kampung ini."],
	"kavadi": ["木架上插着孔雀羽，扛在肩上，是虔诚的心意。", "A frame of peacock feathers, carried on the shoulders in devotion.", "Rangka berhias bulu merak, dipikul di bahu tanda bakti."],
	"kolam": ["用米粉画在门口，也喂饱了蚂蚁和小鸟。", "Drawn in rice flour at the door, it feeds ants and birds too.", "Dilukis dengan tepung beras di muka pintu, ia turut memberi makan semut dan burung."],
	# games
	"silat": ["先学像舞蹈的「花」，「果」才是实战。", "First the 'flower', slow as a dance; hidden inside it, the 'fruit'.", "Mula-mula 'bunga' yang lembut seperti tarian; di dalamnya tersembunyi 'buah'."],
	"sepak_raga": ["藤球在圈子里飞，什么都能用，就是不能用手。", "Keep the rattan ball in the air with anything but your hands.", "Timang bola rotan dengan apa sahaja, kecuali tangan."],
	"congkak": ["船形木板上，一颗一颗撒贝壳，填满自己的家。", "Drop the shells one by one, and fill your own house first.", "Jatuhkan siput satu demi satu dan penuhkan rumah sendiri."],
	"gasing": ["一只好陀螺，能转上一个多小时。", "A good top can spin for more than an hour.", "Gasing yang baik boleh berpusing lebih daripada sejam."],
	"wau": ["比人还高的风筝，在风里嗡嗡作响。", "A kite taller than the man who flies it, humming in the wind.", "Layang-layang lebih tinggi daripada orangnya, berdengung ditiup angin."],
	"lion_dance": ["一头狮子，两个人：一个舞头，一个做尾。", "One lion, two dancers: one is the head, one the tail.", "Seekor singa, dua penari: seorang kepala, seorang ekor."],
	"sumazau": ["锣声一变，双臂张开，像鸟儿乘风滑翔。", "The arms rise, and the dancers glide like birds on the wind.", "Tangan diangkat, dan penari melayang seperti burung ditiup angin."],
	"ngajat": ["步子又慢又警觉，忽然腾空一跃。", "Slow, watchful steps that suddenly break into leaps.", "Langkah perlahan dan berjaga-jaga, tiba-tiba melompat."],
	# people
	"melayu": ["许多智慧藏在四句的班顿诗里。", "Much of their wisdom is carried in pantun, verses of four lines.", "Banyak kebijaksanaan mereka tersimpan dalam pantun empat baris."],
	"cina": ["他们乘东北风而来，带来丝绸和瓷器。", "They sailed down on the north-east wind with silk and porcelain.", "Mereka belayar bersama angin timur laut, membawa sutera dan tembikar."],
	"baba_nyonya": ["听舂香料的节奏，就知道娘惹的手艺。", "A Nyonya was judged, it is said, by the rhythm of her pounding.", "Kata orang, seorang Nyonya dinilai daripada rentak tumbukan lesungnya."],
	"india": ["马来语里的「船」和「店」，都来自淡米尔语。", "The Malay words for ship and shop both come from Tamil.", "Perkataan kapal dan kedai berasal daripada bahasa Tamil."],
	"chitty": ["每年一次，在蕉叶上为祖先摆开一桌好菜。", "Once a year they lay a feast on banana leaves for their ancestors.", "Setiap tahun mereka menghidang jamuan atas daun pisang untuk nenek moyang."],
	"mamak": ["「嘛嘛」本是淡米尔语的舅舅，一声敬称。", "Mamak is Tamil for a mother's brother: a respectful word.", "Mamak ialah kata Tamil untuk bapa saudara, panggilan yang penuh hormat."],
	"kadazan": ["铜锣是他们的传家宝，神山是祖灵安息之地。", "Bronze gongs are their heirlooms, and Mount Kinabalu is sacred to them.", "Gong gangsa pusaka mereka, dan Gunung Kinabalu suci bagi mereka."],
	"iban": ["出发远行之前，先听听七种鸟的叫声。", "Before a journey they listened for the calls of seven birds.", "Sebelum mengembara, mereka mendengar panggilan tujuh jenis burung."],
	"bobohizan": ["长长的古老祷词，她全都记在心里。", "She knows long chants in an old language, all by heart.", "Dia menghafal rinait yang panjang dalam bahasa lama."],
	"lemambang": ["他的吟唱从黄昏到天亮，全凭记忆。", "His chant can last from dusk until dawn, all from memory.", "Nyanyiannya boleh berlarutan dari senja hingga subuh, semuanya daripada ingatan."],
	"pendekar": ["真本领像稻穗：越饱满，头垂得越低。", "True knowledge is like rice: the fuller the ear, the lower it bows.", "Ilmu seperti resmi padi: makin berisi, makin tunduk."],
	"nelayan": ["有的船上有听鱼人：头伸进水里，听声辨鱼。", "Some crews had a listener who knew the fish by sound, under water.", "Ada juru selam yang mengenal ikan melalui bunyinya di dalam air."],
	"petani": ["稻子快熟时，孩子们拉响稻草人赶鸟。", "While the grain ripens, children rattle scarecrows to keep the birds off.", "Ketika padi masak, kanak-kanak menarik orang-orang untuk menghalau burung."],
	# history
	"monsoon": ["马来之地，水手叫它「风下之地」。", "Sailors called the Malay lands 'the lands below the wind'.", "Pelaut menggelar Alam Melayu 'negeri di bawah angin'."],
	"zheng_he": ["七支大船队下西洋，满剌加是中途的落脚地。", "Seven great fleets, and Melaka was their staging post.", "Tujuh armada besar, dan Melaka tempat persinggahannya."],
	"tin_money": ["有的锡钱铸成鳄鱼、乌龟、大象和公鸡。", "Some tin money was cast as crocodiles, tortoises, elephants and cockerels.", "Ada wang timah berbentuk buaya, kura-kura, gajah dan ayam jantan."],
	"languages": ["在满剌加的港口，能听到八十四种语言。", "Eighty-four languages could be heard in Melaka's port.", "Lapan puluh empat bahasa kedengaran di pelabuhan Melaka."],
	"shahbandar": ["四位港务官，各管一方来的商人。", "Four harbour masters, each for traders from one part of the world.", "Empat syahbandar, masing-masing untuk pedagang dari satu rantau."],
	"orang_laut": ["他们住在船上，认得每一道海流和沙洲。", "They lived aboard their boats and knew every current and sandbank.", "Mereka tinggal di atas perahu dan mengenal setiap arus dan beting."],
	"undang": ["在海上，船长就像国王。", "At sea, the old law says, the captain is as a king.", "Di laut, kata undang-undang lama, nakhoda umpama raja."],
	"gotong_royong": ["几十个邻居一起，把整间屋子扛到新地方。", "Dozens of neighbours lift a whole house and walk it to its new place.", "Berpuluh-puluh jiran mengusung sebuah rumah ke tapak baharu."],
}

## What a treasure from a ship is, in a sentence (Story.GOODS).
const GOOD := {
	"porcelain": ["碎片至今还能在古老的海岸边捡到。", "Shards of it still turn up on old shores.", "Serpihannya masih ditemui di pantai-pantai lama."],
	"silk": ["君王之间，拿上好的丝绸当礼物。", "At court, fine silk was a gift between rulers.", "Di istana, sutera halus menjadi hadiah antara raja."],
	"lacquer": ["亮漆髹了一层又一层。", "Glossy lacquer, laid on layer upon layer.", "Lakuer berkilat, disapu berlapis-lapis."],
	"fan": ["纸和竹做的，一合就收在手里。", "Paper and bamboo that fold away into the hand.", "Kertas dan buluh yang dilipat ke dalam genggaman."],
	"cloth": ["凭这样的布，在各个岛上都能换到香料。", "Cloth like this bought spices all over the islands.", "Dengan kain begini, rempah dibeli di serata kepulauan."],
	"beads": ["橘红的珠子，一手传一手，到了很远的岛上。", "Red-orange beads, passed from hand to hand to far islands.", "Manik merah jingga, berpindah tangan hingga ke pulau yang jauh."],
	"pelikat": ["格子布的名字里，留着一个印度港口。", "Its Malay name still carries that of an Indian port.", "Namanya masih membawa nama sebuah pelabuhan di India."],
	"lamp": ["黄昏和过节时，点亮它。", "Lit at dusk and on feast days.", "Dinyalakan waktu senja dan pada hari perayaan."],
	"rosewater": ["迎客和婚礼上，至今还洒它。", "Sprinkled on guests and at weddings to this day.", "Hingga kini direnjis kepada tetamu dan pengantin."],
	"incense": ["几粒放在炭火上，满屋子都是香气。", "A few grains on hot coals fill a whole house with scent.", "Beberapa butir di atas bara mengharumkan seisi rumah."],
}

# the days that have a page of their own and no card (FestCard.ABOUT)
const FEAST := {
	"haji": ["早上一起祈祷，再把肉分给家人、邻居和穷人。", "Prayers together, then meat shared with family, neighbours and the poor.", "Solat bersama, lalu daging korban dikongsi dengan keluarga, jiran dan orang miskin."],
	"maulid": ["大家诵念赞词，讲述先知的生平。", "People recite the Prophet's praises and tell the story of his life.", "Orang berselawat dan mendengar kisah hidup Nabi Muhammad SAW."],
	"chapgoh": ["新年第一个月圆之夜，人们点起花灯。", "Lanterns are lit under the first full moon of the year.", "Tanglung dinyalakan di bawah bulan purnama yang pertama."],
	"duanwu": ["人们赛龙舟、吃粽子，记念诗人屈原。", "Dragon boats race, and rice dumplings are eaten, for the poet Qu Yuan.", "Perahu naga berlumba dan kuih chang dimakan, mengenang penyair Qu Yuan."],
	"ghost": ["戏也演给先人看，最前面的座位特地空着。", "Shows are played for the departed too, with the front seats left empty.", "Ada persembahan untuk roh juga, dan tempat duduk paling depan dibiarkan kosong."],
	"autumn": ["一家人赏月、点灯笼，吃圆圆的月饼。", "The family looks at the moon, lights lanterns and eats round mooncakes.", "Sekeluarga memandang bulan, memasang tanglung dan makan kuih bulan."],
	"solstice": ["一家人搓汤圆，再一起吃，就是团圆。", "The family rolls little balls of rice dough and eats them together.", "Sekeluarga menggentel tangyuan, lalu memakannya bersama."],
	"ponggal": ["新米和牛奶煮到溢出来，大家就欢呼。", "When the pot of new rice and milk boils over, everyone cheers.", "Apabila periuk beras baharu dan susu melimpah, semua bersorak."],
	"fair": ["稻谷进了仓，全村一起歇半天。", "The rice is in, and everybody rests for half a day together.", "Padi sudah masuk ke jelapang, dan semua berehat setengah hari bersama."],
	"sultan": ["百姓向苏丹祝寿，黄伞是君王的标志。", "The people wish their sultan well; a yellow parasol is a ruler's sign.", "Rakyat mendoakan sultan; payung kuning tanda kebesaran raja."],
	"sukan": ["三支队伍，每一队都有各个族群的人。", "Three teams, and every team has people of every community.", "Tiga pasukan, dan setiap pasukan dianggotai semua kaum."],
	"founding": ["甘榜的生日，不属于哪一族，是大家的。", "Our kampung's birthday belongs to no one community but to all.", "Hari jadi kampung kita milik semua, bukan milik satu kaum."],
}

static func feast(id: String, lang: int, whole: String) -> String:
	return str(FEAST[id][clampi(lang, 0, 2)]) if FEAST.has(id) else first(whole)

static func of(id: String, lang: int) -> String:
	var l: Array = LINE.get(id, [])
	return str(l[clampi(lang, 0, 2)]) if not l.is_empty() else first(Cards.body(id, lang))

static func good(id: String, lang: int) -> String:
	var l: Array = GOOD.get(id, [])
	return str(l[clampi(lang, 0, 2)]) if not l.is_empty() else ""

## The first sentence of a longer text, for those that have none of their own (a tale, a feast's page): the rest is what
## "more" unfolds. A text that is only a little longer than that is left whole.
static func first(text: String) -> String:
	var open := 0   # inside brackets or quotes a full stop ends nothing
	for k in text.length():
		var c := text[k]
		if c in ["（", "(", "「", "《", "“"]:
			open += 1
		elif c in ["）", ")", "」", "》", "”"]:
			open = maxi(0, open - 1)
		elif c == "\n" and k > 0:
			return text.substr(0, k).strip_edges()
		elif open == 0 and (c in ["。", "！", "？"] or (c in [".", "!", "?"] and (k + 1 >= text.length() or text[k + 1] in [" ", "\n"]) and k > 24)):
			var cut := text.substr(0, k + 1)
			return cut if text.length() - cut.length() > 6 else text
	return text
