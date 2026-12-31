class_name Cards
extends RefCounted
## Culture cards: short "did you know" texts. Order of languages: zh, en, ms.
## Each card: "title": [zh, en, ms], "body": [zh, en, ms], "group": String, optional "era": [zh, en, ms].
##
## "era" is an honest one-line note where the game bends history: the kampung is dressed as the
## 15th-century Melaka sultanate, but some of what it celebrates is later (or from across the sea).
## Cards are listed in display order inside each group; ids() returns them in that order.

const GROUPS := ["building", "festival", "legend", "wildlife", "food", "craft", "game", "people", "history"]

const CARDS := {
	# ───────────────────────── buildings (id = building id) ─────────────────────────
	"istana": {
		"group": "building",
		"title": ["王宫", "The Palace", "Istana"],
		"body": [
			"《马来纪年》记载，苏丹曼苏尔沙的王宫用雕花木料建成，屋顶层层叠叠共七重，见者无不称奇。王宫的中心是敞开的朝堂（balai），使节与大臣按品级依次入座。今天马六甲的木造王宫博物馆，就是依照书中的描述重建的。书里还有一则小故事：有人送给宰相（bendahara）一乘轿子，他用黄布包好，挂在家中墙上，从不乘坐。他说，若是坐着轿子出门，前后又有人簇拥，自己与君主还有什么分别？",
			"According to the Malay Annals, Sultan Mansur Shah's palace rose in seven tiers of carved timber and was the wonder of all who saw it. Its heart was the balai, the open audience hall where envoys and chiefs sat in strict order of rank. The wooden replica in Melaka today was built from that description. The same book tells a small story: the bendahara, the chief minister, was once given a litter. He wrapped it in yellow cloth and hung it on his wall, for if he were carried in it with people walking before and behind him, he said, what would set him apart from the ruler?",
			"Menurut Sejarah Melayu, istana Sultan Mansur Shah dibina daripada kayu berukir dengan bumbung tujuh tingkat, sehingga hairan sesiapa yang memandangnya. Nadinya ialah balai, tempat utusan dan pembesar menghadap serta duduk mengikut pangkat masing-masing. Replika kayu di Melaka hari ini dibina berpandukan gambaran itu. Dalam kitab yang sama ada satu cerita kecil: bendahara pernah dihadiahi sebuah usungan. Dibalutnya dengan kain kuning lalu digantungnya di dinding rumah, kerana jika dia diusung dengan orang berjalan di hadapan dan di belakang, katanya, apalah bezanya dengan raja?",
		],
	},
	"rumah": {
		"group": "building",
		"title": ["高脚屋", "The Kampung House", "Rumah Kampung"],
		"body": [
			"甘榜的屋子架在木桩上，既防水患，也防蛇虫和潮气；凉风从地板下和雕花气窗穿过，屋里自然凉快。梁柱靠榫卯和木楔接合，不用铁钉，整间屋子可以拆开、搬走、再搭起来。随郑和来到满剌加的马欢，也记下了这种高脚屋。",
			"A kampung house stands on stilts to keep out floods, snakes and the damp, while the breeze passes under the floor and through carved vents. Its timbers are slotted and wedged together rather than nailed, so a house can be taken apart, moved and raised again. Ma Huan, visiting Melaka with Zheng He, described just such raised houses.",
			"Rumah kampung didirikan di atas tiang supaya selamat daripada banjir, ular dan lembap, sementara angin lalu di bawah lantai dan menerusi kekisi berukir. Kayunya disambung dengan tanggam dan pasak, bukan paku, maka rumah boleh dibuka, dipindahkan dan didirikan semula. Ma Huan yang singgah di Melaka bersama Cheng Ho turut mencatat rumah bertiang seperti ini.",
		],
	},
	"sawah": {
		"group": "building",
		"title": ["稻田", "The Paddy Field", "Sawah Padi"],
		"body": [
			"稻米被看作有灵性的生命，马来人称它的魂为「稻魂」（semangat padi）。按马来习俗，收割最初几穗时，要把小刀藏在掌心里割，以免惊动稻魂。其实满剌加自己种的稻不够吃，葡萄牙人皮雷斯记载，城里的米粮多靠爪哇、暹罗和勃固的帆船运来。",
			"Rice was treated as a living thing with a spirit of its own, the semangat padi. In Malay tradition the first ears were cut with a tiny blade hidden in the palm, so the rice would not take fright. Melaka itself grew too little; Tomé Pires noted that junks from Java, Siam and Pegu fed the city.",
			"Padi dianggap bernyawa dan mempunyai semangat sendiri, iaitu semangat padi. Mengikut adat Melayu, tangkai pertama dituai dengan pisau kecil yang disembunyikan di tapak tangan supaya semangat padi tidak terkejut. Melaka sendiri kekurangan beras; Tomé Pires mencatat bahawa jong dari Jawa, Siam dan Pegu membawa beras untuk kota itu.",
		],
	},
	"jeti": {
		"group": "building",
		"title": ["渔栈", "The Fishing Jetty", "Jeti Nelayan"],
		"body": [
			"马欢记载，满剌加人多以捕鱼为生，乘着用整根树干刳成的独木舟出海。吃不完的鱼获就腌咸、晒干，小虾则舂成峇拉煎（belacan）——这种气味浓烈的虾酱，至今仍是马来西亚厨房里少不了的调味料。",
			"Ma Huan wrote that most people of Melaka lived by fishing, putting out to sea in canoes hollowed from a single tree trunk. The catch that could not be eaten fresh was salted, dried in the sun or pounded into belacan, the pungent shrimp paste that still seasons Malaysian kitchens.",
			"Ma Huan menulis bahawa kebanyakan orang Melaka hidup sebagai nelayan dan turun ke laut dengan perahu yang ditebuk daripada sebatang kayu. Tangkapan yang tidak habis dimakan segar akan diasinkan, dijemur atau ditumbuk menjadi belacan, perisa berbau kuat yang masih menyedapkan masakan di Malaysia hingga hari ini.",
		],
	},
	"kandang": {
		"group": "building",
		"title": ["牲畜栏", "The Livestock Pen", "Kandang"],
		"body": [
			"水牛是甘榜的犁、车子，也是一家人的积蓄。它爱泡在泥塘里，是因为汗腺很少，必须靠泥水降温，身上那层泥还能挡住蚊蝇叮咬。放牛多半是孩子的差事，傍晚时分，他们就骑在牛背上回家。",
			"The water buffalo was the kampung's plough, cart and savings all in one. It wallows in mud because it has few sweat glands and must cool off, and the mud coat also keeps biting flies away. A family's buffalo were often minded by children, who rode them home at dusk.",
			"Kerbau ialah bajak, kereta dan simpanan harta bagi orang kampung. Kerbau suka berkubang kerana kelenjar peluhnya sedikit dan badannya perlu disejukkan, malah lumpur yang melekat turut menghalau lalat dan agas. Biasanya kanak-kanaklah yang menggembala kerbau, lalu menunggangnya pulang apabila senja tiba.",
		],
	},
	"pemburu": {
		"group": "building",
		"title": ["猎人小屋", "The Hunter's Lodge", "Pondok Pemburu"],
		"body": [
			"森林给人的不只是兽肉。藤条、树脂、蜂蜜、蜂蜡、樟脑和名贵的沉香，都由熟悉每一道山脊与溪流的原住民（Orang Asli）采集，再顺河运到下游交易。外国商船到满剌加争相收购的货物，有不少最初就是从丛林里一步一步走出来的。",
			"The forest gave more than meat. Rattan, resin, honey, beeswax, camphor and fragrant gaharu wood were gathered by the Orang Asli, the first peoples of the peninsula, who knew every ridge and stream, and carried downriver to be traded. Much of what foreign ships came to Melaka to buy began as a walk in the jungle.",
			"Hutan memberi lebih daripada daging. Rotan, damar, madu, lilin lebah, kapur barus dan kayu gaharu dikumpul oleh Orang Asli yang arif akan setiap permatang dan anak sungai, lalu dibawa ke hilir untuk ditukar. Banyak barang yang dicari kapal asing di Melaka bermula dengan perjalanan kaki di dalam rimba.",
		],
	},
	"balak": {
		"group": "building",
		"title": ["伐木场", "The Lumber Camp", "Pondok Balak"],
		"body": [
			"马来工匠选木料十分讲究。正甘木（cengal）沉重耐腐，最适合做屋柱和船身；婆罗洲的铁木（belian）质地极密，放进水里会下沉，因此得名。砍下的木头靠水牛拖出林子，或趁着雨季涨水顺河漂到下游。",
			"Malay builders chose their timber with care. Cengal, heavy and slow to rot, was prized for house posts and boat hulls, and Borneo's belian is so dense that it sinks in water, earning the name ironwood. Felled logs were dragged out by buffalo or floated downriver on the rains.",
			"Tukang Melayu memilih kayu dengan teliti. Cengal yang berat dan tahan reput dijadikan tiang rumah dan badan perahu, manakala belian dari Borneo begitu padat sehingga tenggelam di dalam air, lalu digelar kayu besi. Balak yang ditebang ditarik keluar oleh kerbau atau dihanyutkan ke hilir ketika musim hujan.",
		],
	},
	"kebun": {
		"group": "building",
		"title": ["香料园", "The Spice Garden", "Kebun Rempah"],
		"body": [
			"胡椒像藤蔓一样攀爬，种植人让每一株都顺着活树或硬木桩往上长。同一种果实，整粒晒干是黑胡椒，浸水去皮就成了白胡椒。丁香则是丁香树的花蕾，要赶在开花前一朵一朵用手摘下晒干。",
			"Pepper climbs like ivy, and growers train each vine up a living tree or a hardwood post. The same berry gives black pepper when dried whole and white pepper when soaked and husked. Cloves are the dried flower buds of a tree, picked by hand just before they open.",
			"Lada memanjat seperti sirih, dan pekebun melilitkan setiap pokok pada tiang kayu keras atau pokok hidup. Buah yang sama menjadi lada hitam apabila dijemur bulat-bulat, dan lada putih apabila direndam lalu dibuang kulitnya. Cengkih pula ialah kudup bunga yang dipetik dengan tangan sebelum sempat kembang.",
		],
		"era": [
			"十五世纪时丁香只长在遥远东方的摩鹿加群岛，满剌加只转卖、不种植，游戏里的丁香树算是小小的想象。",
			"In the 15th century cloves grew only in the Maluku islands far to the east; Melaka sold them but did not grow them, so our clove trees are a small liberty.",
			"Pada abad ke-15 cengkih hanya tumbuh di Kepulauan Maluku jauh di timur; Melaka menjualnya tetapi tidak menanamnya, jadi pokok cengkih dalam permainan ini sekadar rekaan kecil.",
		],
	},
	"gudang": {
		"group": "building",
		"title": ["谷仓", "The Storehouse", "Gudang"],
		"body": [
			"英语里的「godown」（货仓）一词，至今仍在亚洲各地通用，它正是来自马来语的 gudang。在一座木板和亚答叶盖成的港城里，人们最怕的就是火灾。马欢记载，大明船队到了满剌加，会用栅栏围起一座小城，把仓库和钱粮都安顿在里面。",
			"The English word 'godown', still used for a warehouse across Asia, comes from the Malay gudang. Fire was the great fear in a port built of timber and thatch. Ma Huan records that when the Ming fleet called at Melaka it raised a stockade like a small walled town and kept its granaries and stores inside.",
			"Perkataan Inggeris 'godown', yang masih dipakai di serata Asia untuk gudang barang, berasal daripada kata Melayu gudang. Di pelabuhan yang dibina daripada kayu dan atap nipah, kebakaranlah yang paling ditakuti. Ma Huan mencatat bahawa armada Ming mendirikan kubu kayu seperti kota kecil ketika singgah di Melaka, lalu menyimpan gudang dan bekalannya di dalamnya.",
		],
	},
	"perigi": {
		"group": "building",
		"title": ["水井", "The Well", "Perigi"],
		"body": [
			"马六甲三宝山脚下有一口古井，叫「王井」（Perigi Raja），也称汉丽宝井。传说《马来纪年》里嫁给苏丹曼苏尔沙的中国公主汉丽宝来到满剌加后，这口井就是为她的随从挖的，而且再大的旱灾也不曾干涸。",
			"At the foot of Bukit Cina in Melaka is an old well known as Perigi Raja, the King's Well. Legend says it was dug for the followers of Hang Li Po, the Chinese princess who, in the Malay Annals, married Sultan Mansur Shah, and that it has never run dry even in the worst drought.",
			"Di kaki Bukit Cina, Melaka, terdapat sebuah telaga lama bernama Perigi Raja. Menurut cerita orang tua-tua, perigi itu digali untuk pengiring Hang Li Po, puteri China yang dalam Sejarah Melayu dikahwinkan dengan Sultan Mansur Shah, dan airnya dikatakan tidak pernah kering walaupun pada musim kemarau panjang.",
		],
	},
	"kedai": {
		"group": "building",
		"title": ["峇峇娘惹店屋", "The Baba Nyonya Shophouse", "Rumah Kedai Baba Nyonya"],
		"body": [
			"峇峇娘惹的店屋门面窄、进深却出奇地长，屋里开着天井，让阳光、雨水和凉风都进得来。前头做生意，后头和楼上住人。这个族群的祖先是落脚马六甲的华人商贾，他们与本地人通婚，守着华人的礼俗，却说马来话、穿马来衣、煮出独一无二的娘惹菜。",
			"A Baba Nyonya shophouse is narrow at the street and surprisingly deep, with open air-wells that let in light, rain and cool air. The family traded at the front and lived behind and above. The community traces its roots to Chinese traders who settled in Melaka, married locally and blended Chinese custom with Malay speech, dress and cooking.",
			"Rumah kedai Baba Nyonya sempit di bahagian hadapan tetapi memanjang jauh ke belakang, dengan telaga udara yang membawa masuk cahaya, hujan dan angin. Keluarga berniaga di depan dan tinggal di belakang serta di tingkat atas. Masyarakat ini berasal daripada pedagang Cina yang menetap di Melaka, berkahwin dengan orang tempatan, lalu memadukan adat Cina dengan bahasa, pakaian dan masakan Melayu.",
		],
		"era": [
			"马六甲老街上的砖造店屋其实建于荷兰和英国统治的年代，王朝时期的商人住的是木屋。",
			"The brick shophouses of Melaka's old streets date from the Dutch and British centuries; the sultanate's traders lived in timber houses.",
			"Rumah kedai batu di jalan-jalan lama Melaka sebenarnya dibina pada zaman Belanda dan British; pedagang zaman kesultanan tinggal di rumah kayu.",
		],
	},
	"pelabuhan": {
		"group": "building",
		"title": ["港口", "The Harbour", "Pelabuhan"],
		"body": [
			"马六甲正好位于两股季候风交会的地方。印度和阿拉伯的船乘着一股季风来，中国的帆船乘着另一股来，风向不转，谁也回不了家。于是每年总有好几个月，港口挤满等风的船员，整座城就成了他们的大市集。马六甲的海事法典准许随船的商人租下货舱里的一格，叫做“petak”，带着自己的货一同出海。",
			"Melaka sits where two wind systems meet. Ships from India and Arabia arrived on one monsoon, junks from China on the other, and neither could go home until the wind turned. So for months each year the harbour filled with waiting crews, and the whole city became their market. Under Melaka's sea code a travelling merchant could rent a part of the hold, called a petak, and sail with goods of their own.",
			"Melaka terletak di tempat pertemuan dua angin monsun. Kapal dari India dan Tanah Arab tiba dengan satu monsun, jong dari China dengan monsun yang satu lagi, dan semuanya tidak dapat pulang selagi angin belum bertukar. Maka selama berbulan-bulan setiap tahun, pelabuhan penuh dengan anak kapal yang menunggu, dan seluruh kota menjadi pasar mereka. Menurut Undang-Undang Laut Melaka, saudagar yang menumpang kapal boleh menyewa sebahagian ruang muatan, dipanggil petak, dan belayar membawa dagangan sendiri.",
		],
	},
	"gelanggang": {
		"group": "building",
		"title": ["武术场", "The Silat Ground", "Gelanggang Silat"],
		"body": [
			"「格朗刚」（gelanggang）就是传授马来武术的场地，传统上是师父屋旁一片扫得干干净净的空地。练武多在凉快的傍晚，点着油灯进行；新徒弟要先行拜师礼，得到师父收纳，才学第一步。每一堂课都以行礼开始，也以行礼结束。",
			"A gelanggang is the ring where silat is taught, traditionally a swept yard beside the teacher's house. Training began in the cool of the evening and went on by lamplight, and a new student was formally accepted by the guru before learning a single step. Every lesson opens and closes with a salute of respect.",
			"Gelanggang ialah tempat silat diajar, lazimnya halaman yang disapu bersih di sisi rumah guru. Latihan bermula pada waktu petang yang redup dan bersambung di bawah cahaya pelita, dan murid baharu mesti diterima secara beradat oleh guru sebelum mempelajari langkah pertama. Setiap latihan dibuka dan ditutup dengan sembah hormat.",
		],
	},
	"menara": {
		"group": "building",
		"title": ["瞭望塔", "The Watchtower", "Menara Kawal"],
		"body": [
			"马欢记载，大明船队在满剌加立起的栅城设有四座城门和更鼓楼，夜里有人提着铃巡逻。甘榜里报警用的则是「梆子」——一段掏空的木头，用棍子一敲，声音挨家挨户传开，比人跑得还快。",
			"Ma Huan describes the Chinese fleet's stockade at Melaka as having four gates and towers for the watch-drums, with guards who patrolled at night carrying bells. In the kampung the alarm was a hollowed log struck with a stick, whose knocking carried from house to house faster than a runner.",
			"Ma Huan menggambarkan kubu armada China di Melaka mempunyai empat pintu serta menara genderang jaga, dengan pengawal yang meronda pada waktu malam sambil membawa loceng. Di kampung pula, tanda bahaya ialah ketuk-ketuk, iaitu batang kayu berongga yang dipalu sehingga bunyinya sampai dari rumah ke rumah lebih pantas daripada orang berlari.",
		],
	},
	"taman": {
		"group": "building",
		"title": ["大红花园", "The Hibiscus Garden", "Taman Bunga Raya"],
		"body": [
			"大红花（bunga raya）有五片花瓣，每一朵只开一天：清晨绽放，入夜就谢，后面的花苞又接着开。甘榜人家常把它种成一排当篱笆，花和叶也用来做家常草药。",
			"The red hibiscus, bunga raya, has five petals, and each flower lasts a single day: it opens in the morning and wilts by nightfall, while new buds wait behind it. Kampung families planted it as a living hedge, and used its leaves and flowers in home remedies.",
			"Bunga raya merah mempunyai lima kelopak dan setiap kuntum hanya mekar sehari: kembang pada waktu pagi, layu menjelang malam, lalu diganti kudup yang baharu. Orang kampung menanamnya sebagai pagar hidup, manakala daun dan bunganya dijadikan ubat di rumah.",
		],
		"era": [
			"大红花在1960年被选为马来西亚国花；在王朝时代，它只是人人喜爱的庭院花木。",
			"Bunga raya was chosen as Malaysia's national flower in 1960; in the sultanate's day it was simply a well-loved garden shrub.",
			"Bunga raya dipilih sebagai bunga kebangsaan Malaysia pada tahun 1960; pada zaman kesultanan ia sekadar pokok hiasan yang disayangi ramai.",
		],
	},
	"pelita": {
		"group": "building",
		"title": ["油灯", "The Oil Lamp", "Pelita"],
		"body": [
			"在玻璃灯出现以前，人们用陶碟盛椰油点灯，或者烧一种叫达玛（damar）的树脂——马欢就见过满剌加人拿它当灯点。到了斋戒月最后几个晚上，甘榜人家至今还会在小路和梯级两旁点起一排排小油灯，这个习俗叫 malam tujuh likur，意思是「第二十七夜」。",
			"Before glass lamps, light came from coconut oil in a clay dish or from damar, a tree resin that Ma Huan saw the people of Melaka burn in place of lamps. In the last nights of Ramadan, kampung folk still line their paths and stairs with rows of small lamps, a custom called malam tujuh likur, the twenty-seventh night.",
			"Sebelum adanya lampu kaca, cahaya datang daripada minyak kelapa di dalam piring tanah atau daripada damar, getah pokok yang menurut catatan Ma Huan dibakar oleh orang Melaka sebagai ganti pelita. Pada malam-malam akhir Ramadan, orang kampung masih menyusun pelita di sepanjang lorong dan tangga, suatu adat yang dipanggil malam tujuh likur.",
		],
	},
	"kelapa": {
		"group": "building",
		"title": ["椰树", "The Coconut Palm", "Pokok Kelapa"],
		"body": [
			"马来人把椰树叫作「千用之树」。椰肉可以榨椰浆、炼椰油，椰棕搓成绳子，椰壳做成勺子和杯子，椰叶编成屋顶和马来粽的外壳，叶梗扎成扫帚，花序流出的汁液还能熬成深色的椰糖。",
			"Malays call the coconut the tree of a thousand uses. The flesh gives milk and oil, the husk becomes rope, the shell a ladle or a cup, the fronds are woven into roofing and ketupat cases, the leaf ribs into brooms, and the sap is boiled down into dark palm sugar.",
			"Orang Melayu menggelar kelapa pokok seribu guna. Isinya menghasilkan santan dan minyak, sabutnya dipintal menjadi tali, tempurungnya dijadikan senduk atau cawan, daunnya dianyam menjadi atap dan sarung ketupat, lidinya diikat menjadi penyapu, dan niranya dimasak menjadi gula melaka yang pekat dan gelap.",
		],
	},
	"jalan": {
		"group": "building",
		"title": ["石板路", "The Path", "Jalan"],
		"body": [
			"在古时的满剌加，真正的大路是水路。屋子面向河流，货物靠小船运送，一座木桥把王宫所在的一岸和商人聚居的一岸连在一起。陆地上只有挨家挨户的小径，雨季泥泞的地方就垫上木板或夯实的泥土。",
			"In old Melaka the real highways were water. Houses faced the river, goods moved by boat, and a wooden bridge joined the ruler's side of town to the merchants' side. On land, footpaths wound from house to house, raised on planks or packed earth where the ground turned to mud in the rains.",
			"Di Melaka zaman dahulu, jalan raya yang sebenar ialah air. Rumah menghadap sungai, barang diangkut dengan perahu, dan sebuah jambatan kayu menghubungkan tebing istana dengan tebing para saudagar. Di darat hanya ada lorong dari rumah ke rumah, yang dialas papan atau tanah padat di tempat yang becak ketika hujan.",
		],
		"era": [
			"整齐的石板路是游戏添上的一笔；王朝时代的巷子是泥路和木板路。",
			"Neat stone paving is the game's own touch; the sultanate's lanes were earth and timber.",
			"Laluan batu yang kemas ialah tambahan permainan ini; lorong zaman kesultanan hanyalah tanah dan papan.",
		],
	},
	"masjid": {
		"group": "building",
		"title": ["清真寺", "The Mosque", "Masjid"],
		"body": [
			"马来世界的古老清真寺没有圆顶。屋顶像金字塔一样层层叠起，每层之间留着空隙，让热气散出去、让天光照进来。吉兰丹的甘榜劳勿清真寺（Kampung Laut）是现存最古老的清真寺之一，全用木料建成。许多老清真寺在唤拜之前，还会先敲响一面大鼓报时。",
			"The old mosques of the Malay world have no dome. Their roofs rise in tiers like a pyramid, with a gap between each tier to let hot air out and daylight in. Kampung Laut Mosque in Kelantan, among the oldest still standing, is all timber. A great drum, the beduk, was often beaten to mark the hour before the call to prayer.",
			"Masjid lama di alam Melayu tidak berkubah. Bumbungnya bertingkat-tingkat seperti piramid, dengan ruang di antara setiap tingkat untuk melepaskan udara panas dan memasukkan cahaya. Masjid Kampung Laut di Kelantan, antara yang tertua yang masih berdiri, dibina daripada kayu. Di banyak masjid lama, beduk dipalu terlebih dahulu untuk menandakan masuknya waktu solat sebelum azan dilaungkan.",
		],
		"era": [
			"马六甲的甘榜乌鲁清真寺也是这种重檐样式，但建于1720年代，比王朝晚了两百年。",
			"Kampung Hulu Mosque in Melaka, in the same tiered style, dates from the 1720s, two centuries after the sultanate.",
			"Masjid Kampung Hulu di Melaka, yang sama gaya bumbungnya, dibina sekitar tahun 1720-an, dua abad selepas zaman kesultanan.",
		],
	},
	"tokong": {
		"group": "building",
		"title": ["华人庙宇", "The Chinese Temple", "Tokong"],
		"body": [
			"马六甲的青云亭是马来西亚仍在使用的最古老华人庙宇。同一座庙里供奉着佛、道、儒三教，正殿主祀观音菩萨。屋脊上的人物花鸟，是工匠把彩瓷剪成小片，一片一片粘贴出来的，这门手艺叫「剪粘」。",
			"Cheng Hoon Teng in Melaka, the Temple of Green Clouds, is the oldest Chinese temple still in use in Malaysia. Under one roof it honours the three teachings of Buddhism, Taoism and Confucianism, with Guanyin, the Goddess of Mercy, at the main altar. The figures along its roof ridges are pieced together from cut porcelain.",
			"Cheng Hoon Teng di Melaka, iaitu Tokong Awan Hijau, ialah tokong Cina tertua yang masih digunakan di Malaysia. Di bawah satu bumbung, tokong ini memuliakan tiga ajaran, iaitu Buddha, Tao dan Konfusius, dengan Guanyin, Dewi Belas Kasihan, di altar utama. Hiasan pada perabung bumbungnya disusun daripada serpihan tembikar berwarna.",
		],
		"era": [
			"青云亭创建于十七世纪荷兰人统治时期；王朝时代的华商拜的应该是更简朴的神龛。",
			"Cheng Hoon Teng was founded in the 1600s under the Dutch; Chinese traders of the sultanate's time would have kept simpler shrines.",
			"Cheng Hoon Teng diasaskan pada abad ke-17 pada zaman Belanda; pedagang Cina zaman kesultanan mungkin hanya mempunyai tempat pemujaan yang lebih sederhana.",
		],
	},
	"kuil": {
		"group": "building",
		"title": ["兴都庙", "The Hindu Temple", "Kuil"],
		"body": [
			"马六甲的斯里柏雅达·维那雅加·慕迪兴都庙建于1781年，是马来西亚现存最古老的兴都庙。庙里供奉为人排除障碍的象头神，由仄迪族群世代照料。它与一座清真寺、一座华人庙宇同在一条街上，当地人把这条街叫作「和谐街」。",
			"Sri Poyyatha Vinayaga Moorthi Temple in Melaka, built in 1781, is the oldest Hindu temple still standing in Malaysia. It is dedicated to Vinayagar, the elephant-headed remover of obstacles, and is cared for by the Chitty community. It shares its street with a mosque and a Chinese temple, and locals call it Harmony Street.",
			"Kuil Sri Poyyatha Vinayaga Moorthi di Melaka, yang dibina pada tahun 1781, ialah kuil Hindu tertua yang masih berdiri di Malaysia. Kuil ini dikhaskan untuk Vinayagar, dewa berkepala gajah yang menyingkirkan halangan, dan dijaga oleh masyarakat Chetti. Letaknya sebaris dengan sebuah masjid dan sebuah tokong Cina, di jalan yang digelar Jalan Harmoni.",
		],
		"era": [
			"这座庙建于荷兰时期，不过早在苏丹年代，南印度的兴都教商人就已经在马六甲拜神了。",
			"The temple is from the Dutch period, though Hindu merchants from south India had been praying in Melaka since the days of the sultans.",
			"Kuil ini dibina pada zaman Belanda, namun saudagar Hindu dari India Selatan sudah bersembahyang di Melaka sejak zaman sultan lagi.",
		],
	},
	"bangsal": {
		"group": "building",
		"title": ["木工棚", "The Carpenters' Shed", "Bangsal Tukang Kayu"],
		"body": [
			"那个年代的村子里没有锯子。木匠先剥掉树皮，把木材截成合适的长度，再把硬木楔子一个个敲进去，让木材顺着纹理裂开，然后用手斧（beliung）把裂面削平。好房子和船都不用铁钉：榫头对上卯眼，敲进木钉，再用藤条扎紧。",
			"There was no saw in a village of this time. A carpenter stripped the bark, cut the log to length and drove hardwood wedges into it until it split along the grain, then dressed the rough face flat with the adze, the beliung. Good houses and boats used almost no iron: the joints were cut to fit, pinned with wooden pegs and bound with rattan.",
			"Kampung pada zaman itu tidak mengenal gergaji. Tukang kayu membuang kulit balak, memotongnya mengikut panjang, lalu memukul baji kayu keras sehingga balak itu terbelah mengikut ira, kemudian menarah permukaannya dengan beliung hingga rata. Rumah dan perahu yang baik hampir tidak memakai besi: tanggamnya dipadankan, dipasak dengan kayu dan diikat dengan rotan.",
		],
	},
	"busut": {
		"group": "building",
		"title": ["炭堆", "The Charcoal Mound", "Busut Arang"],
		"body": [
			"铁匠和炼锡的人都烧木炭。烧炭是很古老的办法：把木柴竖着堆好，盖上一层树叶，再盖上土，只在脚下留几个小气孔，顶上留一个出烟口。木柴在里面缺少空气，烧不成灰，慢慢闷成了炭。看火的人日夜守在旁边，哪里冒出火苗，就马上用土盖住。",
			"Smiths and tin smelters both burned charcoal. The way of making it is very old: wood is stacked on end, covered with a layer of leaves and then with earth, with a few small air holes at the foot and a smoke hole at the top. Starved of air, the wood does not burn to ash but slowly chars. A watcher stays by the mound day and night and stops with earth any place where flame breaks through.",
			"Tukang besi dan pelebur timah sama-sama membakar arang. Cara membuatnya sudah sangat lama: kayu disusun menegak, ditutup dengan selapis daun dan kemudian tanah, dengan beberapa lubang angin kecil di kaki dan satu lubang asap di puncak. Kerana kekurangan udara, kayu itu tidak menjadi abu tetapi perlahan-lahan menjadi arang. Seorang penjaga menunggu busut itu siang dan malam, dan menimbus dengan tanah mana-mana tempat api mula menjilat keluar.",
		],
	},
	"pondok_serat": {
		"group": "building",
		"title": ["树皮布", "Bark Cloth", "Kain Kulit Kayu"],
		"body": [
			"有些布不用织。原住民（Orang Asli）和乡间的人家，从面包树的亲戚 terap 或 ipoh 树上剥下长长的内皮，泡软以后放在圆木上，用刻了沟纹的木锤一下一下地捶。纤维互相缠紧，窄窄的一条会变成又宽又软的一片，可以做衣服、被子和袋子。山地里的野麻和芭蕉茎，也能刮出长长的细丝来搓绳织布。",
			"Some cloth is never woven at all. The Orang Asli, and people of the countryside, peeled long strips of inner bark from terap, a cousin of the breadfruit, or from the ipoh tree, soaked them, and beat them on a log with a wooden mallet cut with grooves. The fibres lock together and a narrow strip spreads into a wide, soft sheet for clothing, blankets and bags. Wild ramie and banana stems were scraped too, for long pale strands to twist into cord and yarn.",
			"Ada kain yang tidak ditenun langsung. Orang Asli dan penduduk desa mengupas kulit dalam pokok terap, saudara kepada pokok sukun, atau pokok ipoh, merendamnya, lalu memukulnya di atas sebatang kayu dengan pemukul kayu yang beralur. Seratnya saling mencengkam, dan jalur yang sempit menjadi helaian yang lebar dan lembut untuk pakaian, selimut dan beg. Rami liar dan batang pisang pula dikikis untuk mendapatkan serat panjang yang dipintal menjadi tali dan benang.",
		],
	},
	"tenun": {
		"group": "building",
		"title": ["腰机", "The Backstrap Loom", "Kek Tali Pinggang"],
		"body": [
			"这种织机没有架子。经线的一头绑在屋柱上，另一头连着织工腰后的一条带子：身子往后一靠，线就绷紧；往前一松，就能开口投梭，再用一把木刀把纬线打实。布幅只有两手能够到的宽度，所以一条纱笼常要用两幅缝起来。整个东南亚都这样织布，脚踏织机要到很久以后才传来。屋旁常种的木棉，絮太短，不能纺线，是用来塞枕头的。",
			"This loom has no frame. The threads are tied at one end to a post of the house and at the other to a strap behind the weaver's back. Leaning back pulls them tight; easing forward lets the shuttle through, and a wooden sword beats the thread home. The cloth can only be as wide as two arms reach, so a sarong was often two widths sewn together. All of Southeast Asia wove like this; looms worked with the feet came much later. The kapok tree beside the house gives a floss too short to spin: it stuffs the pillows.",
			"Kek ini tidak berangka. Sebelah hujung benang loseng diikat pada tiang rumah dan sebelah lagi pada tali di belakang pinggang penenun. Apabila penenun bersandar, benang menjadi tegang; apabila badan dicondongkan ke depan, torak dapat dilalukan, lalu benang pakan dirapatkan dengan belera kayu. Lebar kain hanya sejauh capaian dua tangan, jadi sehelai sarung sering dijahit daripada dua keping. Seluruh Asia Tenggara menenun begini; kek yang dikayuh dengan kaki datang lama kemudian. Kapas pokok kekabu di tepi rumah terlalu pendek untuk dipintal: ia dijadikan isi bantal.",
		],
	},
	"celup": {
		"group": "building",
		"title": ["由绿变蓝的蓝靛", "Indigo, from Green to Blue", "Tarum, dari Hijau ke Biru"],
		"body": [
			"蓝靛草（tarum）的叶子要在缸里泡上好几天，再加进贝壳烧成的灰，缸里的水却不是蓝的，而是黄绿色。布浸透了提出来，也是绿的；一遇到空气，就在眼前慢慢变成蓝色。浸得越多次，颜色越深，最后近乎黑色。红色来自苏木和檄树（mengkudu）的根，褐色来自红树皮和山竹壳。姜黄能染出黄色，但全身的黄是留给君王的。",
			"The leaves of tarum, the indigo plant, steep in the jar for days and are worked with lime burnt from shells, yet the liquid is not blue but a yellowish green. The cloth comes out green as well; then the air touches it, and it turns blue before your eyes. Each dip makes it deeper, until it is almost black. Reds came from sappanwood and the root of the mengkudu tree, browns from mangrove bark and mangosteen rind. Turmeric gives yellow, but to dress all in yellow was for the ruler alone.",
			"Daun tarum direndam berhari-hari di dalam tempayan dan dicampur kapur daripada kulit siput yang dibakar, tetapi airnya bukan biru, sebaliknya hijau kekuningan. Kain yang diangkat pun hijau; sebaik terkena udara, ia bertukar biru di depan mata. Semakin kerap dicelup, semakin tua warnanya, hingga hampir hitam. Warna merah datang daripada kayu sepang dan akar mengkudu, warna perang daripada kulit bakau dan kulit manggis. Kunyit memberi warna kuning, tetapi berpakaian serba kuning hanya untuk raja.",
		],
	},
	"relau": {
		"group": "building",
		"title": ["炼锡坊", "The Smelting House", "Rumah Relau"],
		"body": [
			"1433 年，随郑和船队到过满剌加的马欢写道：这里的人在山溪里淘洗锡砂，放进炉里熔炼，铸成斗状的小锡块，每块约重一斤多；十块用藤条扎成一小捆，四十块扎成一大捆，买卖东西都用这种锡块。炉子旁边立着两个竖筒风箱，一人坐在高处，左右手轮流往下推活塞，炉火就一口一口地亮起来。",
			"In 1433 Ma Huan, who came to Melaka with Zheng He's fleet, wrote that the people washed tin ore in the hill streams, smelted it in a furnace and cast it into small blocks shaped like a measure, each a little over a pound. Ten blocks were tied with rattan into a small bundle and forty into a large one, and all buying and selling was done with them. Beside the furnace stood two upright bellows; a man on a high seat pushed the pistons down by turns, and the fire brightened with every stroke.",
			"Pada tahun 1433 Ma Huan, yang singgah di Melaka bersama armada Zheng He, mencatat bahawa penduduknya mendulang bijih timah di anak sungai bukit, meleburnya di dalam relau dan menuangnya menjadi jongkong kecil berbentuk seperti sukatan, setiap satu lebih sedikit daripada sekati. Sepuluh jongkong diikat dengan rotan menjadi seberkas kecil dan empat puluh menjadi seberkas besar, dan segala jual beli memakai jongkong itu. Di sisi relau berdiri dua puputan tegak; seorang yang duduk di tempat tinggi menolak ombohnya silih berganti, dan api pun marak pada setiap hembusan.",
		],
		"era": [
			"动物形状的锡币（鳄鱼、乌龟、公鸡）多半是后来几百年的东西，所以这里的锡块只是朴素的小方块。",
			"The tin money in the shape of animals (crocodile, tortoise, cockerel) is mostly of later centuries, so the blocks here are plain tapered squares.",
			"Wang timah berbentuk haiwan (buaya, kura-kura, ayam jantan) kebanyakannya dari abad-abad kemudian, maka jongkong di sini hanya berbentuk empat segi yang ringkas.",
		],
	},
	"zirah": {
		"group": "building",
		"title": ["水牛皮的护甲", "Armour of Buffalo Hide", "Baju Zirah Kulit Kerbau"],
		"body": [
			"1521 年，麦哲伦船队的人在吕宋以北遇到一群从文莱流落来的人，他们穿着用水牛皮（也有人译作牛角）做的胸甲；第二年在帝汶附近，又见到人把皮块护在胸前、背后和两侧。这间作坊就照这些记载来做：牛皮绷在架上刮净，里面垫木棉，外面用藤条穿上几片牛角，再配一面藤编的圆盾。皮子来自甘榜自己的水牛和打猎所得。",
			"In 1521 men of Magellan's fleet met exiles from Brunei north of Luzon who wore cuirasses of buffalo hide (some translate it as horn); a year later, near Timor, they saw pieces of hide worn over the chest, the back and the sides. The shed works from those lines: a hide is scraped on its frame, padded inside with kapok, and a few plates of horn are laced on with rattan. A round shield of coiled rattan goes with it. The hides come from the kampung's own buffaloes and from the hunt.",
			"Pada tahun 1521 orang armada Magellan bertemu sekumpulan orang buangan dari Brunei di utara Luzon yang memakai baju pelindung daripada kulit kerbau (ada yang menterjemahkannya sebagai tanduk); setahun kemudian, dekat Timor, mereka melihat kepingan kulit dipakai di dada, belakang dan sisi. Bangsal ini berpandukan catatan itu: kulit dikikis pada bingkainya, dialas kekabu di dalam, lalu beberapa keping tanduk dijahit padanya dengan rotan. Pasangannya perisai bulat daripada rotan. Kulitnya datang dari kerbau kampung sendiri dan hasil buruan.",
		],
		"era": [
			"在满剌加，穿护甲的人很少。1511 年城破时的战利品里有“缀着甲片的衣服”，但没有人写下它们的样子，所以从海上来的那件甲衣只画成深色布上钉着小铁片，是想象出来的。",
			"Very few people in Melaka wore armour. Dresses \"plated with armour\" were among the spoils of 1511, but nobody wrote down what they looked like: the coat from across the sea, small iron plates on dark cloth, is therefore imagined.",
			"Amat sedikit orang Melaka memakai zirah. Antara rampasan tahun 1511 ada pakaian \"berlapis zirah\", tetapi tiada siapa mencatat rupanya: maka baju dari seberang laut itu, kepingan besi kecil pada kain gelap, hanyalah bayangan kami.",
		],
	},
	"gerai_kain": {
		"group": "building",
		"title": ["从手肘到指尖", "Elbow to Fingertip", "Dari Siku ke Hujung Jari"],
		"body": [
			"从前量布，用的是自己的身体：从手肘到指尖是一 hasta，两臂张开是一 depa。那时的马六甲，是这一带海上最大的布市。葡萄牙人皮雷斯在十六世纪初写道，古吉拉特和科罗曼德海岸的船，年年载着各种各样的布到这里来；《马来纪年》也说，韩那丁（Hang Nadim）奉苏丹马末之命渡海到印度，求取四十种花样的布。看一个人的头巾和纱笼，就知道他从哪里来。头是受人敬重的地方，所以头巾要用双手递上，由客人自己缠。",
			"Cloth used to be measured on one's own body: from the elbow to the fingertip is a hasta, and two arms held wide are a depa. Melaka was the great cloth market of these seas. Tomé Pires, a Portuguese who lived there in the 1510s, wrote of the ships from Gujarat and the Coromandel Coast that came year after year with cloth of every kind, and the Malay Annals tell how Sultan Mahmud sent Hang Nadim over the sea to Kalinga for cloth in forty patterns. A headcloth and a sarong told where somebody came from. The head is held in honour: a headcloth is handed over with both hands, and whoever has bought it winds it on.",
			"Dahulu kain diukur dengan badan sendiri: dari siku ke hujung jari ialah sehasta, dan dua tangan yang didepangkan ialah sedepa. Melaka ialah pasar kain yang terbesar di perairan ini. Tomé Pires, orang Portugis yang tinggal di Melaka pada tahun 1510-an, menulis tentang kapal dari Gujarat dan Pantai Koromandel yang datang saban tahun membawa pelbagai jenis kain, dan Sulalatus Salatin menceritakan bagaimana Sultan Mahmud mengutus Hang Nadim ke benua Keling untuk mendapatkan kain empat puluh ragam. Kain kepala dan sarung menunjukkan asal seseorang. Kepala itu dihormati: kain kepala dihulurkan dengan dua tangan, dan pembelinya sendiri yang melilitnya.",
		],
		"era": [
			"这里没有卖黄色的衣服：全身的黄，那时只有君王才能穿。",
			"No yellow clothes are sold here: in those days yellow was for the ruler alone.",
			"Tiada pakaian kuning dijual di sini: pada zaman itu warna kuning hanya untuk raja.",
		],
	},
	"tukang": {
		"group": "building",
		"title": ["铸剑铺", "The Keris Forge", "Bengkel Pandai Besi"],
		"body": [
			"打造一把马来短剑，要把不同的铁料反复折叠、锻接在一起，剑身成形后再经过浸洗，层层铁纹就显现成银亮的花纹，叫作「帕莫」（pamor）。铁匠（pandai besi）备受敬重，一把上好的短剑往往要花上几个月才打得成。",
			"A keris blade is made by folding and forge-welding different irons together many times, then washing the finished blade so that the layers show as a silvery pattern called pamor. The smith, the pandai besi, was a respected figure, and a fine keris could take months to complete.",
			"Bilah keris ditempa dengan melipat dan mengimpal beberapa jenis besi berulang kali, kemudian dicuci supaya lapisan-lapisannya timbul sebagai corak keperakan yang dipanggil pamor. Pandai besi dihormati dalam masyarakat, dan sebilah keris yang halus buatannya boleh mengambil masa berbulan-bulan untuk disiapkan.",
		],
	},
	"sinseh": {
		"group": "building",
		"title": ["中药铺", "The Herbal Medicine Hall", "Kedai Sinseh"],
		"body": [
			"中医师（本地人称「先生」sinseh）先把两手的脉，再看舌头，然后从一整面墙的小抽屉里抓出晒干的根、皮和种子，用小秤一一称好。药材的买卖是双向的：中国帆船回航时，也载走南洋的樟脑、沉香和燕窝，这些都是中药里的珍品。",
			"A sinseh reads the pulse at both wrists, looks at the tongue, and then weighs out dried roots, barks and seeds from a wall of small drawers. The trade in medicines ran both ways: Chinese junks carried home camphor, gaharu wood and edible birds' nests from Southeast Asia, all prized in Chinese medicine.",
			"Sinseh memeriksa nadi di kedua-dua pergelangan tangan, melihat lidah, kemudian menimbang akar, kulit kayu dan biji kering yang diambil dari deretan laci kecil di dinding. Perdagangan ubat berjalan dua hala: jong Cina turut membawa pulang kapur barus, gaharu dan sarang burung dari Asia Tenggara, semuanya bahan berharga dalam perubatan Cina.",
		],
	},
	"chetti": {
		"group": "building",
		"title": ["仄迪商人之家", "The Chitty Merchant's House", "Rumah Saudagar Chetti"],
		"body": [
			"仄迪人（Chitty，又称马六甲仄迪）是王朝时代来到马六甲的淡米尔商人与本地女子通婚的后代。他们保留兴都教信仰，母语却是马来话，穿纱笼和可峇雅，厨房里满是参峇和椰浆的香味。他们聚居的仄迪村，至今仍在马六甲。",
			"The Chitty, or Chetti Melaka, descend from Tamil traders who came to Melaka in the sultanate's time and married local women. They kept their Hindu faith but took up Malay as their mother tongue, along with the sarong, the kebaya and a kitchen full of sambal and coconut milk. Their village, Kampung Chitty, is still in Melaka.",
			"Orang Chetti Melaka berketurunan pedagang Tamil yang datang ke Melaka pada zaman kesultanan dan berkahwin dengan wanita tempatan. Mereka kekal beragama Hindu tetapi bertutur bahasa Melayu sebagai bahasa ibunda, memakai sarung dan kebaya, dan memasak dengan sambal serta santan. Kampung mereka, Kampung Chetti, masih ada di Melaka.",
		],
	},
	"lombong": {
		"group": "building",
		"title": ["锡矿", "The Tin Mine", "Lombong Timah"],
		"body": [
			"锡米藏在溪流和河谷的砂砾里。最古老的采锡办法是用「琉琅」（dulang）——一个又宽又浅的木盆，在流水中不停旋转，轻的砂子被冲走，沉甸甸的黑色锡米就留在盆底。满剌加的统治者从北边各河口属地收取锡作为贡品。",
			"Tin lay in the gravel of streams and valleys, and the oldest way to win it is the dulang: a wide, shallow wooden pan swirled in running water until the light sand washes away and the heavy black ore stays behind. Melaka's rulers drew tin as tribute from the river states to the north.",
			"Bijih timah terdapat di dalam kelikir sungai dan lembah. Cara paling tua mendapatkannya ialah mendulang: dulang kayu yang lebar dan cetek dipusing-pusingkan di dalam air mengalir sehingga pasir yang ringan hanyut dan bijih hitam yang berat tertinggal. Raja-raja Melaka menerima timah sebagai ufti dari negeri-negeri sungai di utara.",
		],
		"era": [
			"大规模的锡矿场，以及马来西亚闻名的锡镴工艺，都是十九世纪才出现的。",
			"Large mines and the pewter craft Malaysia is known for came in the 19th century.",
			"Lombong besar dan seni piuter yang terkenal di Malaysia hanya muncul pada abad ke-19.",
		],
	},
	"kaamatan": {
		"group": "building",
		"title": ["丰收堂", "The Harvest Hall", "Balai Kaamatan"],
		"body": [
			"对沙巴的卡达山杜顺族来说，稻米有稻神「班巴阿让」（Bambaazon），收割之后要感谢它、把它迎回家。仪式由女祭司「波波希赞」（bobohizan）主持，她们凭记忆吟诵很长的祷词。最后一束稻子收进来，铜锣敲响，全村人就聚到同一个屋檐下。",
			"For the Kadazan-Dusun of Sabah, rice has a spirit, Bambaazon, that must be thanked and called home after harvest. The rites are led by the bobohizan, priestesses who chant long sacred verses from memory. When the last sheaf is in, the gongs are struck and the whole village gathers under one roof.",
			"Bagi masyarakat Kadazan-Dusun di Sabah, padi mempunyai semangat bernama Bambaazon yang mesti disyukuri dan dijemput pulang selepas menuai. Upacaranya dipimpin oleh bobohizan, iaitu pendeta wanita yang melafazkan rinait yang panjang daripada ingatan. Apabila ikatan padi terakhir dibawa masuk, gong dipalu dan seluruh kampung berhimpun di bawah satu bumbung.",
		],
		"era": [
			"十五世纪时，卡达山杜顺族住在隔海的婆罗洲北部，离满剌加很远；游戏让马来西亚各族同住一个甘榜。",
			"In the 15th century the Kadazan-Dusun lived across the sea in northern Borneo, far from Melaka; the game brings Malaysia's peoples together in one kampung.",
			"Pada abad ke-15, orang Kadazan-Dusun tinggal di seberang laut di utara Borneo, jauh dari Melaka; permainan ini menghimpunkan kaum-kaum Malaysia dalam satu kampung.",
		],
	},
	"lihing": {
		"group": "building",
		"title": ["米酒坊", "The Rice-Wine House", "Rumah Lihing"],
		"body": [
			"丽兴（lihing）是卡达山杜顺族的米酒：把蒸熟的糯米拌上自家做的酒饼，封在瓮里发酵几个星期，倒出来色泽金黄，甜中带一点酸。丰收时喝它，招待客人用它，产妇坐月子时还会把它加进鸡汤里。",
			"Lihing is the Kadazan-Dusun rice wine, made by mixing steamed glutinous rice with cakes of home-made yeast and leaving it sealed in a jar for weeks. It pours out golden, sweet and a little sour. It is drunk at harvest, offered to guests, and stirred into chicken soup for mothers who have just given birth.",
			"Lihing ialah arak beras orang Kadazan-Dusun, dibuat dengan menggaul pulut kukus bersama ragi buatan sendiri lalu diperam di dalam tajau selama beberapa minggu. Warnanya keemasan, rasanya manis sedikit masam. Lihing diminum ketika menuai, dihidangkan kepada tetamu, dan dicampur ke dalam sup ayam untuk ibu yang baru bersalin.",
		],
	},
	"kedai_tuak": {
		"group": "building",
		"title": ["酒肆", "The Tavern", "Kedai Tuak"],
		"body": [
			"米酒（tuak）是婆罗洲许多民族自酿的酒，棕榈花序割取的汁液发酵后也能成酒；蒸馏过的烈酒叫亚力（arak）。满剌加是各国商人往来的港口，十五、十六世纪的中国和葡萄牙记载都提到当地有酒买卖。穆斯林依教规不饮酒，所以酒肆挂着「非清真」的牌子，让大家一看就明白。",
			"Tuak is the home-brewed rice wine of many peoples of Borneo; the sap of palm flowers ferments into a wine of its own, and the distilled spirit is called arak. Melaka was a port for traders of many nations, and Chinese and Portuguese accounts of the 15th and 16th centuries mention drink being made and sold there. Muslims abstain, as their faith asks, so the tavern hangs out a NON-HALAL board that everyone can read.",
			"Tuak ialah minuman beras yang dibuat sendiri oleh banyak kaum di Borneo; air nira daripada mayang palma juga boleh ditapai, dan minuman yang disuling dipanggil arak. Melaka ialah pelabuhan pedagang pelbagai bangsa, dan catatan Cina serta Portugis abad ke-15 dan ke-16 menyebut minuman seperti ini dibuat dan dijual di sana. Orang Islam tidak meminumnya, sebagaimana ajaran agama mereka, maka kedai ini menggantung papan TIDAK HALAL supaya semua orang tahu.",
		],
		"era": [
			"「清真」标示是现代才有的做法；游戏把它挂在酒肆上，是为了把今天马来西亚人的互相尊重放进老港口里。",
			"Halal signs are a modern custom; the game hangs one here to bring today's Malaysian courtesy into the old port.",
			"Papan tanda halal ialah amalan zaman moden; permainan ini menggantungnya di sini untuk membawa adab orang Malaysia hari ini ke pelabuhan lama.",
		],
	},
	"gawai": {
		"group": "building",
		"title": ["达雅节庆场", "The Gawai Ground", "Laman Gawai"],
		"body": [
			"伊班族收完稻子，就在这里跳舞、招待客人。场上的小树「兰雅伊」（ranyai）挂着食物和饮料，跳舞的人绕着它走，取下一样，再把位子让给下一个。高处的木雕犀鸟（kenyalang）是伊班人十分看重的鸟；为它而办的「犀鸟节」是另一种更隆重的庆典，不属于收成。",
			"When the rice is in, the Iban dance here and welcome their guests. Food and drink hang on the ranyai, a little tree; a dancer goes round it, takes something down and hands the turn to the next. The carved bird above is the kenyalang, the rhinoceros hornbill, which the Iban hold in high honour. The great festival named after it, Gawai Kenyalang, is a different one and not a harvest feast.",
			"Selepas padi disimpan, orang Iban menari dan menyambut tetamu di sini. Makanan dan minuman digantung pada ranyai, sebatang pokok kecil; penari mengelilinginya, mengambil sesuatu, lalu memberi giliran kepada orang seterusnya. Ukiran di atas ialah kenyalang, burung yang sangat dimuliakan oleh orang Iban. Gawai Kenyalang yang memakai namanya ialah perayaan besar yang lain, bukan pesta menuai.",
		],
		"era": [
			"十五世纪时，伊班族住在婆罗洲的大河两岸，离满剌加很远；游戏让马来西亚各族同住一个甘榜。",
			"In the 15th century the Iban lived along the great rivers of Borneo, far from Melaka; the game brings Malaysia's peoples together in one kampung.",
			"Pada abad ke-15, orang Iban tinggal di sepanjang sungai-sungai besar Borneo, jauh dari Melaka; permainan ini menghimpunkan kaum-kaum Malaysia dalam satu kampung.",
		],
	},
	"rumah_panjang": {
		"group": "building",
		"title": ["长屋", "The Longhouse", "Rumah Panjang"],
		"body": [
			"伊班族的长屋，就是整个村子同住一个屋檐下。每家有自己的房间（bilik），房门都朝向「鲁艾」（ruai）——一条贯穿全屋的有盖长廊，大家在这里干活、聊天、招待客人、举行庆典。屋外还有一道露天平台（tanju），用来晒稻谷。",
			"An Iban longhouse is a whole village under one roof. Each family has its own room, the bilik, opening onto the ruai, a covered gallery running the full length of the house where people work, talk, receive guests and hold their festivals. Outside lies the tanju, an open deck for drying rice.",
			"Rumah panjang Iban ialah sebuah kampung di bawah satu bumbung. Setiap keluarga mempunyai bilik sendiri yang pintunya menghadap ruai, iaitu serambi berbumbung sepanjang rumah, tempat orang bekerja, berbual, menyambut tetamu dan mengadakan gawai. Di luarnya terdapat tanju, pelantar terbuka untuk menjemur padi.",
		],
		"era": [
			"十五世纪时，伊班人多半还住在更南边的河流；他们搬到拉让江一带，是后来几个世纪的事。这座长屋是为了让大家认识他们的生活。",
			"In the 15th century most Iban still lived on rivers farther south; they moved to the Rajang in later centuries. The longhouse stands here so that you can come to know their way of life.",
			"Pada abad ke-15 kebanyakan orang Iban masih tinggal di sungai-sungai yang lebih ke selatan; mereka berpindah ke Batang Rajang pada abad-abad kemudian. Rumah panjang ini ada di sini supaya anda mengenali cara hidup mereka.",
		],
	},
	"tabib": {
		"group": "building",
		"title": ["医师之家", "The Healer's House", "Rumah Tabib"],
		"body": [
			"甘榜的医师把森林当成药柜。东革阿里的根、栳叶、黄姜、生姜和南姜，或舂碎、或煎煮、或调油涂抹；接生婆（bidan）在产妇生产后要照料足足四十四天。这些药方后来被抄录成册，称为《医书》（Kitab Tib）。",
			"The village healer knew the forest as a medicine chest. Roots of tongkat ali, leaves of sirih, turmeric, ginger and galangal were pounded, boiled or rubbed on with oil, and the midwife, the bidan, looked after a mother for forty-four days after a birth. Remedies were later written down in manuscripts called Kitab Tib.",
			"Tabib kampung mengenal hutan sebagai almari ubat. Akar tongkat ali, daun sirih, kunyit, halia dan lengkuas ditumbuk, direbus atau disapu bersama minyak, manakala bidan menjaga ibu selama empat puluh empat hari selepas bersalin. Petua dan ramuan ini kemudiannya dicatat dalam manuskrip yang dipanggil Kitab Tib.",
		],
	},
	"hospital": {
		"group": "building",
		"title": ["养病所", "The Infirmary", "Rumah Sakit"],
		"body": [
			"在甘榜，病人都留在家里照顾：屋里安静的一角、一张席子、草药浴、一碗稀粥，还有轮流来帮忙的邻居。马来、华人和印度的医师各有各的学问，在繁忙的港口里，他们也乐于互相借鉴。",
			"In the kampung the sick were nursed at home: a quiet corner, a mat, herbal baths, rice porridge and neighbours taking turns to help. Malay, Chinese and Indian healers each brought their own learning, and a busy port let them borrow freely from one another.",
			"Di kampung, orang sakit dijaga di rumah: sudut yang tenang, sehelai tikar, mandian herba, bubur nasi, dan jiran yang bergilir-gilir membantu. Tabib Melayu, Cina dan India masing-masing membawa ilmu sendiri, dan di pelabuhan yang sibuk mereka saling belajar antara satu sama lain.",
		],
		"era": [
			"专门收治病人的屋子是游戏的一番好意；满剌加要到王朝之后、在后来的统治者手中才有医院。",
			"A house set aside for the sick is the game's kindness; hospitals came to Melaka only after the sultanate, under later rulers.",
			"Rumah khas untuk orang sakit ialah rekaan permainan ini; hospital hanya wujud di Melaka selepas zaman kesultanan, di bawah pemerintah yang kemudian.",
		],
	},
	"sekolah": {
		"group": "building",
		"title": ["学堂", "The Hall of Learning", "Balai Ilmu"],
		"body": [
			"从前马来文用爪夷文（Jawi）书写，也就是在阿拉伯字母之外，再添上几个字母来拼写 ng、ny、p、g、c 这些音。马来西亚发现的最古老爪夷文，是刻于1303年的登嘉楼碑铭。孩子们在祈祷所跟着老师朗读认字；学生搭小屋寄宿的「茅舍学堂」（pondok）则是后来才兴起的。",
			"Malay was written in Jawi, the Arabic alphabet with a few extra letters added for sounds such as ng, ny, p, g and c. The oldest Jawi text found in Malaysia is the Terengganu Inscription Stone, dated 1303. Children learned their letters by reciting aloud to a teacher at the surau; boarding 'pondok' schools grew up later.",
			"Bahasa Melayu dahulu ditulis dalam Jawi, iaitu abjad Arab yang ditambah beberapa huruf untuk bunyi seperti ng, ny, p, g dan c. Tulisan Jawi tertua yang ditemukan di Malaysia ialah Batu Bersurat Terengganu, bertarikh 1303. Kanak-kanak belajar mengeja dengan membaca kuat-kuat di hadapan guru di surau; sekolah pondok pula berkembang kemudian.",
		],
	},
	"warung": {
		"group": "building",
		"title": ["嘛嘛档", "The Mamak Warung", "Warung Mamak"],
		"body": [
			"「嘛嘛」（mamak）是大家对马来西亚印度裔穆斯林的亲切称呼，他们当中不少人的祖先是从科罗曼德海岸渡海而来的淡米尔商人。在王朝时代，他们是满剌加最富有的商人之一，有的还在朝中身居要职。今天这个词指的是露天小食档——不分族群，人人都坐在一起，聊到深夜。",
			"Mamak is the affectionate name for Malaysia's Indian Muslims, many descended from Tamil traders who sailed from the Coromandel coast. In the sultanate's day they were among Melaka's wealthiest merchants, and some held high office at court. Today the word means the open-air stall where everyone, of every background, sits down together late into the night.",
			"Mamak ialah panggilan mesra bagi orang India Muslim di Malaysia, yang ramai antaranya berketurunan pedagang Tamil dari pantai Koromandel. Pada zaman kesultanan, mereka termasuk saudagar terkaya di Melaka dan ada yang memegang jawatan tinggi di istana. Hari ini perkataan itu merujuk kepada warung terbuka tempat semua orang, tanpa mengira kaum, duduk semeja hingga larut malam.",
		],
		"era": [
			"卖拉茶和印度煎饼的嘛嘛档是二十世纪才有的乐趣，游戏给它换上了古装。",
			"The mamak stall with its teh tarik and roti canai is a 20th-century pleasure, set here in older dress.",
			"Warung mamak dengan teh tarik dan roti canainya ialah nikmat abad ke-20 yang diberi wajah zaman lampau di sini.",
		],
	},
	"pasar": {
		"group": "building",
		"title": ["夜市", "The Night Bazaar", "Pasar Malam"],
		"body": [
			"马欢记载，满剌加国王在河上建了一座木桥，桥上造了二十多间桥亭，各种货物都在上面买卖。临水迎风、在桥上赶集——今天灯火通明、讨价还价声不绝的夜市（pasar malam），延续的正是同一股热闹劲儿。",
			"Ma Huan wrote that the ruler of Melaka had a wooden bridge built across the river with more than twenty pavilions on it, and that all kinds of goods were bought and sold there. A market on a bridge, in the breeze above the water: the pasar malam of today, lit by lamps and loud with bargaining, keeps the same spirit.",
			"Ma Huan menulis bahawa raja Melaka membina sebuah jambatan kayu merentasi sungai dengan lebih daripada dua puluh buah pondok di atasnya, dan di situlah segala jenis barang dijual beli. Pasar di atas jambatan, ditiup angin sungai: pasar malam hari ini yang terang-benderang dan riuh dengan tawar-menawar masih membawa semangat yang sama.",
		],
	},
	"kubur": {
		"group": "building",
		"title": ["墓园", "The Burial Ground", "Tanah Perkuburan"],
		"body": [
			"马六甲的三宝山据说是中国以外最古老、最大的华人义山之一，山上有些坟墓可追溯到明朝。每年清明，一家大小上山扫墓。马来家庭同样会去打扫亲人的坟墓、在墓前祈祷，尤其是在开斋节的时候。",
			"Bukit Cina in Melaka is said to be one of the oldest and largest Chinese burial grounds outside China, with graves going back to the Ming dynasty. Each spring, at Qingming, families climb the hill to sweep the tombs. Malay families likewise visit and clean their family graves and pray there, most of all at Hari Raya.",
			"Bukit Cina di Melaka dikatakan antara tanah perkuburan Cina yang tertua dan terbesar di luar China, dengan kubur dari zaman Dinasti Ming. Setiap musim bunga, pada hari Qingming, kaum keluarga mendaki bukit itu untuk membersihkan pusara. Keluarga Melayu juga menziarahi dan membersihkan kubur ahli keluarga serta berdoa di situ, terutamanya pada Hari Raya.",
		],
	},
	"balai": {
		"group": "building",
		"title": ["大会堂与广场", "The Great Hall and Square", "Balai Besar dan Dataran"],
		"body": [
			"「峇莱」（balai）就是厅堂的意思，每个马来聚落都有一座：四面敞开、立着柱子，人们在这里调解纠纷、宣布消息、摆设宴席。在宫廷里，象征君王威仪的御乐「诺巴」（nobat）也有专属的一座峇莱，鼓笛声一响，就表示君王驾临。在这个甘榜，每一场庆典都从这里开始。",
			"Balai simply means a hall, and every Malay settlement had one: an open, pillared building where disputes were heard, news was announced and feasts were laid out. At court, the royal drums and pipes of the nobat were played from a balai of their own to mark the ruler's presence. In this kampung it is where every festival begins.",
			"Balai ialah bangunan terbuka dan bertiang yang ada di setiap petempatan Melayu, tempat pertikaian didengar, berita diumumkan dan kenduri dihidangkan. Di istana, gendang dan serunai nobat diraja dimainkan dari balainya sendiri sebagai tanda kebesaran raja. Di kampung ini, di sinilah setiap perayaan bermula.",
		],
	},
	# ───────────────────────── festivals ─────────────────────────
	"raya": {
		"group": "festival",
		"title": ["开斋节", "Hari Raya Aidilfitri", "Hari Raya Aidilfitri"],
		"body": [
			"开斋节标志着斋戒月结束，要等看见新月才正式开始。清晨先到清真寺祈祷，接着晚辈向长辈请求宽恕，说一声「maaf zahir dan batin」（身心都请原谅）；家家户户摆出马来粽、仁当和竹筒饭，招待上门的亲友。",
			"Hari Raya Aidilfitri marks the end of Ramadan, the month of fasting, and begins when the new moon is sighted. The morning opens with prayers at the mosque; then the young ask forgiveness of their elders with the words 'maaf zahir dan batin', and every house lays out ketupat, rendang and lemang for visitors.",
			"Hari Raya Aidilfitri menandakan berakhirnya Ramadan, bulan berpuasa, dan bermula apabila anak bulan Syawal kelihatan. Pagi raya dimulakan dengan solat sunat di masjid; kemudian yang muda memohon ampun daripada yang tua dengan ucapan 'maaf zahir dan batin', dan setiap rumah menghidangkan ketupat, rendang dan lemang untuk tetamu.",
		],
		"era": [
			"烟花棒和竹筒炮要到十九、二十世纪才成为开斋节的玩意；那时照亮夜晚的是油灯和火把，报信的是大鼓。天上的烟花是游戏的小小想象。",
			"Sparklers and bamboo cannon came to Hari Raya only in the 19th and 20th centuries. In those days oil lamps and torches lit the night and the great drum carried the news; the fireworks in our sky are a small liberty.",
			"Bunga api tangan dan meriam buluh hanya menjadi kebiasaan raya pada abad ke-19 dan ke-20. Pada zaman itu pelita dan jamung menerangi malam dan beduk membawa berita; bunga api di langit kita sekadar rekaan kecil.",
		],
	},
	"cny": {
		"group": "festival",
		"title": ["农历新年", "Chinese New Year", "Tahun Baharu Cina"],
		"body": [
			"农历新年从初一过到十五，整整十五天。除夕夜一家人围炉吃团圆饭，穿红衣讨个吉利，舞狮在锣鼓声中挨家挨户贺岁。最后一晚是元宵，福建话叫「十五暝」（Chap Goh Mei），人们在花灯和圆月下送走这个新年。",
			"Chinese New Year lasts fifteen days, from the new moon to the full. Families gather for the reunion dinner on the eve, red is worn for luck, and the lion dances from door to door to the beat of drum and cymbals. The last night, Chap Goh Mei, ends the season under lanterns and a full moon.",
			"Tahun Baharu Cina disambut selama lima belas hari, dari anak bulan hingga bulan purnama. Pada malam sebelumnya seisi keluarga berkumpul untuk makan besar, pakaian merah dipakai sebagai tanda tuah, dan tarian singa bergerak dari pintu ke pintu diiringi gendang dan simbal. Malam terakhir, Chap Goh Mei, menutup perayaan di bawah tanglung dan bulan penuh.",
		],
		"era": [
			"在高桩上腾跃的舞狮是二十世纪后期在马来西亚发展出来的；从前的狮子都在地面上舞。",
			"The acrobatic lion dance on high poles was developed in Malaysia in the late 20th century; lions of earlier times danced on the ground.",
			"Tarian singa akrobatik di atas tiang tinggi dicipta di Malaysia pada akhir abad ke-20; singa zaman dahulu menari di atas tanah.",
		],
	},
	"qingming": {
		"group": "festival",
		"title": ["清明节", "Qingming", "Qingming"],
		"body": [
			"清明，取「天清地明」之意，在每年四月初。一家人到祖先坟前，拔掉杂草，把墓碑上褪色的字重新描上漆，再摆上茶、饭和先人生前爱吃的菜肴。祭拜过后，供品由在场的家人分着吃，扫墓也就像一次全家的野餐。",
			"Qingming, 'clear and bright', falls in early April. Families visit the graves of their ancestors, pull the weeds, repaint the faded characters on the headstone and lay out tea, rice and favourite dishes. After the prayers the food is shared among the living, so the visit ends rather like a family picnic.",
			"Qingming, yang bermaksud 'cerah dan terang', jatuh pada awal April. Kaum keluarga menziarahi kubur nenek moyang, mencabut rumput, mengecat semula tulisan yang pudar pada batu nisan, lalu menghidangkan teh, nasi dan lauk kegemaran arwah. Selepas sembahyang, makanan itu dikongsi bersama, maka ziarah itu berakhir seperti perkelahan sekeluarga.",
		],
	},
	"thaipusam": {
		"group": "festival",
		"title": ["大宝森节", "Thaipusam", "Thaipusam"],
		"body": [
			"大宝森节在淡米尔历「泰月」的月圆之日，正值宝森星当空。这一天纪念姆鲁甘神从母亲帕尔瓦蒂手中接过神矛「威尔」（vel）。信徒事先斋戒、准备好几个星期，然后扛着牛奶罐或卡瓦第（kavadi）列队步行，以此还愿谢恩。",
			"Thaipusam falls at the full moon of the Tamil month of Thai, when the star Pusam is high. It honours Lord Murugan and the day he received the vel, a divine spear, from his mother Parvati. Devotees fast and prepare for weeks, then walk in procession carrying pots of milk or a kavadi as an offering of thanks.",
			"Thaipusam jatuh pada bulan purnama dalam bulan Thai mengikut takwim Tamil, ketika bintang Pusam berada tinggi di langit. Perayaan ini memuliakan Dewa Murugan dan hari dewa itu menerima vel, lembing suci, daripada bondanya Parvati. Penganut berpuasa dan bersiap selama berminggu-minggu, kemudian berarak membawa belanga susu atau kavadi sebagai tanda menunaikan nazar.",
		],
		"era": [
			"黑风洞的盛大朝圣始于1892年；若在更早的马六甲，游行应该只是淡米尔商人的小队伍。",
			"The great pilgrimage to Batu Caves began in 1892; in an older Melaka the procession would have been a small one of Tamil merchants.",
			"Perarakan besar ke Batu Caves bermula pada tahun 1892; di Melaka zaman dahulu perarakannya tentu kecil sahaja, dalam kalangan saudagar Tamil.",
		],
	},
	"theemithi": {
		"group": "festival",
		"title": ["蹈火节", "Theemithi, the Fire-Walk", "Theemithi"],
		"body": [
			"蹈火节（Theemithi）是为了敬奉女神德劳帕蒂（Draupadi）而举行的。她是史诗《摩诃婆罗多》里的女主角，传说她赤足走过烈火而毫发无伤，证明了自己的清白。信徒经过多日斋戒祈祷，由庙里的祭司带领，赤脚走过一坑烧红的炭火，最后踏进尽头的牛奶里。",
			"Theemithi is the fire-walking festival, held in honour of the goddess Draupadi, heroine of the Mahabharata, who in the telling walked through fire unharmed to prove her innocence. After days of fasting and prayer, devotees cross a pit of glowing embers barefoot, led by the temple priest, and step into milk at the far end.",
			"Theemithi ialah upacara berjalan di atas bara api untuk memuliakan Dewi Draupadi, srikandi epik Mahabharata yang dikisahkan berjalan merentasi api tanpa cedera bagi membuktikan kesuciannya. Selepas berhari-hari berpuasa dan bersembahyang, penganut berkaki ayam merentasi lubang bara yang merah menyala, didahului oleh sami kuil, lalu memijak susu di hujungnya.",
		],
	},
	"deepavali": {
		"group": "festival",
		"title": ["屠妖节", "Deepavali", "Deepavali"],
		"body": [
			"屠妖节又称排灯节，庆祝光明战胜黑暗；在淡米尔人的说法里，这一天黑天神克里希那打败了魔王纳拉卡苏拉，中文的「屠妖」之名就由此而来。当天天还没亮就要抹油沐浴，换上新衣、祈祷。屋前点起一排排小陶灯，门口用彩色米粒铺成的古拉姆（kolam）迎接客人。",
			"Deepavali, the festival of lights, celebrates the victory of light over darkness; in the Tamil telling, Lord Krishna's defeat of the demon Narakasura. The day begins before sunrise with an oil bath, new clothes and prayers. Rows of small clay lamps are lit, and a kolam of coloured rice welcomes guests at the door.",
			"Deepavali, pesta cahaya, meraikan kemenangan cahaya atas kegelapan; dalam riwayat Tamil, inilah hari Dewa Krishna menewaskan Narakasura. Hari itu dimulakan sebelum subuh dengan mandi minyak, memakai pakaian baharu dan bersembahyang. Deretan pelita tanah liat dinyalakan, dan kolam daripada beras berwarna menyambut tetamu di muka pintu.",
		],
	},
	"kaamatan_fest": {
		"group": "festival",
		"title": ["丰收节", "Pesta Kaamatan", "Pesta Kaamatan"],
		"body": [
			"丰收节（Pesta Kaamatan）是卡达山杜顺族庆祝稻米收成的节日。传说在一场大饥荒中，造物神基诺因安的女儿胡米诺顿甘愿牺牲自己，让稻米从她的身体里长出来。今天，庆典上还选出「丰收皇后」（Unduk Ngadau）来纪念她。大家随着锣声张开双臂像飞鸟一样跳起苏玛绍舞。",
			"Pesta Kaamatan is the Kadazan-Dusun harvest festival. Legend says that in a time of famine Huminodun, daughter of the creator Kinoingan, gave up her life so that rice could grow from her body. To the sound of gongs people dance the sumazau with arms spread like soaring birds. Today she is also remembered in the Unduk Ngadau pageant.",
			"Pesta Kaamatan ialah perayaan menuai masyarakat Kadazan-Dusun. Menurut legenda, pada suatu musim kebuluran, Huminodun, puteri Kinoingan sang pencipta, mengorbankan dirinya supaya padi tumbuh daripada jasadnya. Mengikut paluan gong, orang ramai menari sumazau dengan tangan terbuka seperti burung yang melayang. Pada masa kini pengorbanannya turut dikenang dalam pertandingan Unduk Ngadau.",
		],
		"era": [
			"全州性的丰收节庆典是1960年才开始、每年五月举行的；收成的祭仪本身则古老得多。",
			"Kaamatan has been held as a state-wide festival each May since 1960; the harvest rites themselves are far older.",
			"Kaamatan disambut sebagai pesta peringkat negeri setiap bulan Mei sejak tahun 1960; upacara menuai itu sendiri jauh lebih tua.",
		],
	},
	"gawai_fest": {
		"group": "festival",
		"title": ["达雅节", "Gawai Dayak", "Gawai Dayak"],
		"body": [
			"达雅节（Gawai Dayak）是砂拉越伊班族、比达友族等达雅各族在稻米收成后的感恩节庆。前一晚，席子在长廊上一张接一张铺成一条；一只篮子拖过每家门前，大家把破旧的东西连同贪心丢进去；接着在一盘盘「米令」（miring）里放上食物，敬神灵和祖先；夜深时一声锣响，长寿水传过整排人，互祝平安。当天跳雅吉舞、招待客人；席子卷起来，节日就结束了。大家见面互道「Gayu guru, gerai nyamai」，意思是长命百岁、健康安乐。",
			"Gawai Dayak is the thanksgiving of Sarawak's Iban, Bidayuh and other Dayak peoples at the end of the rice harvest. On the eve mats are joined into one along the gallery; a basket is dragged past every door, and worn-out things go into it together with greed; then plates of food, miring, are filled for the gods and ancestors; and late at night a gong sounds, and the water of long life goes along the row. On the day there is the ngajat dance and an open door for guests, and when the mat is rolled up, the feast is over. The greeting is 'Gayu guru, gerai nyamai': long life, health and comfort.",
			"Gawai Dayak ialah perayaan kesyukuran kaum Iban, Bidayuh dan suku Dayak lain di Sarawak selepas musim menuai. Pada malam sebelumnya tikar disambung menjadi satu di sepanjang ruai; sebuah bakul diheret melalui setiap pintu, dan barang buruk dibuang ke dalamnya bersama sifat tamak; kemudian piring-piring miring diisi dengan makanan untuk para dewa dan nenek moyang; lewat malam gong berbunyi, dan air panjang umur berpindah tangan sepanjang barisan. Pada harinya ada tarian ngajat dan tetamu disambut; apabila tikar digulung, tamatlah perayaan. Ucapannya 'Gayu guru, gerai nyamai': panjang umur, sihat dan senang.",
		],
		"era": [
			"达雅节自1965年起定在每年6月1日公开庆祝；在那之前，各座长屋早就各自举行丰收祭了。这里把几条河的习俗合在一个晚上，各地的做法不尽相同。",
			"Gawai Dayak has been a public festival on 1 June since 1965; each longhouse held its own harvest gawai long before. The evening shown here brings customs of several rivers together; every house has its own way.",
			"Gawai Dayak disambut secara rasmi pada 1 Jun sejak tahun 1965; sebelum itu setiap rumah panjang mengadakan gawai menuainya sendiri. Malam yang ditunjukkan di sini menghimpunkan adat beberapa batang sungai; setiap rumah ada caranya sendiri.",
		],
	},
	"open_house": {
		"group": "festival",
		"title": ["开放门户", "Open House", "Rumah Terbuka"],
		"body": [
			"一到佳节，马来西亚人就敞开大门「开放门户」。不论信仰，朋友、邻居甚至路过的陌生人，都可以进来坐下吃一顿；等到客人自己的节日来临，主人也会登门回访。一年下来，开斋节、农历新年、屠妖节、丰收节和达雅节的宴席，可以一场接一场。",
			"At festival time Malaysians throw their doors open. Friends, neighbours and passing strangers of every faith are welcome to walk in, sit down and eat, and the hosts will return the visit when the guests' own festival comes round. A year can hold a Raya, a Chinese New Year, a Deepavali, a Kaamatan and a Gawai open house.",
			"Pada musim perayaan, rakyat Malaysia membuka pintu rumah seluas-luasnya. Sahabat, jiran malah orang yang lalu, tanpa mengira agama, dijemput masuk, duduk dan makan, dan tuan rumah akan membalas kunjungan apabila tiba perayaan tetamunya pula. Dalam setahun ada rumah terbuka Raya, Tahun Baharu Cina, Deepavali, Kaamatan dan Gawai.",
		],
		"era": [
			"「开放门户」这个说法是现代才有的，但在一座人人都曾是客人的港城里，热情待客本来就是规矩。",
			"The name 'rumah terbuka' is modern, but hospitality to all comers was the rule in a port where every people was someone's guest.",
			"Istilah 'rumah terbuka' memang baharu, tetapi memuliakan tetamu sudah menjadi adat di pelabuhan tempat setiap bangsa pernah menjadi tetamu.",
		],
	},
	"wedding": {
		"group": "festival",
		"title": ["马来婚礼", "A Malay Wedding", "Majlis Perkahwinan"],
		"body": [
			"在马来婚礼上，新郎新娘是「一日君王」（raja sehari）。新郎在弓邦鼓的鼓声中列队而来，前头有人高举「椰花杆」（bunga manggar）——一根根顶端缀满亮丽花穗的长杆。接着新人并坐在装饰华丽的礼台上，这叫「并坐礼」（bersanding），长辈上前洒香水为他们祝福。今天有些人家不洒香水，只送上祝福的话。",
			"At a Malay wedding the bride and groom are 'raja sehari', king and queen for a day. The groom arrives in procession to the beat of kompang drums, behind bearers carrying bunga manggar, tall poles of glittering palm blossom. The couple then sit in state on a decorated dais, the bersanding, while elders sprinkle them with scented water in blessing. Some families today leave out the sprinkling and give their good wishes in words.",
			"Dalam perkahwinan Melayu, pengantin ialah raja sehari. Pengantin lelaki tiba berarak diiringi paluan kompang, didahului pembawa bunga manggar yang tinggi dan berkilauan. Kedua-dua mempelai kemudian bersanding di atas pelamin yang dihias indah, sementara orang tua-tua merenjis air mawar sebagai tanda restu. Sesetengah keluarga kini tidak merenjis dan memberi restu dengan kata-kata sahaja.",
		],
	},
	"national": {
		"group": "festival",
		"title": ["开埠日", "Founding Day", "Hari Pembukaan Kampung"],
		"body": [
			"一年里有一天属于所有人——这个甘榜的开埠日。这天大家放下工作，各族带着自己的音乐和美食来到广场，全村人围着同一张长席吃饭。今天的马来西亚也有两个这样的日子：8月31日的国庆日（独立日）和9月16日的马来西亚日。",
			"One day each year belongs to everyone: the day this kampung was founded. Work stops, every community brings its own music and food to the square, and the whole village eats from the same long mat. Malaysia today keeps two such days, Merdeka on 31 August and Malaysia Day on 16 September.",
			"Ada satu hari dalam setahun yang menjadi milik semua: hari kampung ini dibuka. Kerja dihentikan, setiap kaum membawa muzik dan juadah masing-masing ke dataran, dan seluruh kampung makan sehidangan di atas tikar yang panjang. Malaysia hari ini mempunyai dua hari seumpama itu, iaitu Hari Merdeka pada 31 Ogos dan Hari Malaysia pada 16 September.",
		],
	},
	# ───────────────────────── legends ─────────────────────────
	"kancil": {
		"group": "legend",
		"title": ["白鼠鹿与马六甲", "The Mouse-Deer and the Founding of Melaka", "Pelanduk Putih dan Pembukaan Melaka"],
		"body": [
			"《马来纪年》记载，拜里米苏拉王子打猎时在一棵树下歇息，忽然看见一只小小的白鼠鹿转身把他的猎犬踢进了河里。王子心想，连这里最弱小的动物都如此勇敢，便决定在此建城，并以遮荫的马六甲树为它命名。今天马六甲州的州徽上，仍立着两只鼠鹿。",
			"According to the Malay Annals, Prince Parameswara was resting under a tree on a hunt when a tiny white mouse-deer turned and kicked one of his hounds into the river. Struck by such courage in so small a creature, he built his city there and named it after the melaka tree that shaded him. Two mouse-deer still stand on Melaka's coat of arms.",
			"Menurut Sejarah Melayu, Parameswara sedang berehat di bawah sebatang pokok ketika berburu apabila seekor pelanduk putih yang kecil berpaling lalu menendang anjing perburuannya ke dalam sungai. Kagum melihat binatang sekecil itu pun berani, baginda membuka negeri di situ dan menamakannya sempena pokok melaka tempat baginda berteduh. Dua ekor kancil masih menghiasi jata negeri Melaka.",
		],
	},
	"hang_tuah": {
		"group": "legend",
		"title": ["汉都亚与达明沙里宝剑", "Hang Tuah and the Keris Taming Sari", "Hang Tuah dan Keris Taming Sari"],
		"body": [
			"汉都亚是满剌加的水师提督（Laksamana），在马来传说里是忠诚的典范。《汉都亚传》说，他在满者伯夷的一场决斗中赢得宝剑「达明沙里」（Taming Sari），相传佩带它的人刀枪不入。他最悲伤的故事，是奉命与最亲密的结义兄弟决斗——在《汉都亚传》里是汉惹拔，在《马来纪年》里却是汉卡斯杜里。",
			"Hang Tuah, Laksamana (admiral) of Melaka, is the model of loyalty in Malay legend. In the Hikayat Hang Tuah he wins the keris Taming Sari in a duel in Majapahit; it was said to make its bearer impossible to wound. His saddest tale is the duel with his closest friend: Hang Jebat in the Hikayat, Hang Kasturi in the Malay Annals.",
			"Hang Tuah, Laksamana Melaka, ialah lambang kesetiaan dalam hikayat Melayu. Dalam Hikayat Hang Tuah, beliau memperoleh keris Taming Sari setelah menang bertikam di Majapahit; keris itu dikatakan menjadikan pemakainya kebal. Kisahnya yang paling menyayat hati ialah pertarungan dengan sahabat karibnya sendiri: Hang Jebat menurut Hikayat, Hang Kasturi menurut Sejarah Melayu.",
		],
	},
	"ledang": {
		"group": "legend",
		"title": ["金山公主", "The Princess of Mount Ledang", "Puteri Gunung Ledang"],
		"body": [
			"《马来纪年》讲述，满剌加苏丹想迎娶金山（Gunung Ledang）上的仙女公主。公主开出的聘礼包括：从满剌加通到山上的金桥和银桥各一座、七盘蚊子的心、一大缸眼泪，还有一碗苏丹幼子的鲜血。听到最后一项，苏丹终于打消了念头。",
			"The Malay Annals tell how the Sultan of Melaka sought to marry the fairy princess of Mount Ledang. Among her demands were bridges of gold and of silver from Melaka to the mountain, seven trays of mosquitoes' hearts, a jar of tears, and a bowl of his young son's blood. At that last demand he gave up.",
			"Sejarah Melayu mengisahkan Sultan Melaka yang ingin meminang Puteri Gunung Ledang. Antara hantaran yang diminta puteri itu ialah sebuah jambatan emas dan sebuah jambatan perak dari Melaka ke gunung, tujuh dulang hati nyamuk, setempayan air mata, dan semangkuk darah putera baginda. Mendengar permintaan yang terakhir itu, baginda pun membatalkan hasratnya.",
		],
	},
	"badang": {
		"group": "legend",
		"title": ["大力士巴当", "Badang the Strong", "Badang"],
		"body": [
			"巴当是个穷苦人，他设在河里的鱼笼夜夜被掏空。他埋伏起来，抓住了偷鱼的水妖；水妖为了活命，赐给他无穷的力气。《马来纪年》说，他后来为古新加坡拉的国王效力，还把一块巨石一直抛到了河口。",
			"Badang was a poor man whose fish traps kept being emptied in the night. He lay in wait, caught the river spirit that was robbing him, and in return for its life was granted enormous strength. The Malay Annals say he served the king of old Singapura and hurled a great rock all the way to the river mouth.",
			"Badang seorang miskin yang lukahnya sering dikosongkan pada waktu malam. Dia mengintai, lalu menangkap hantu air yang mencuri ikannya; sebagai tebusan nyawa, hantu itu mengurniakannya kekuatan yang luar biasa. Menurut Sejarah Melayu, Badang berkhidmat kepada raja Singapura lama dan melontar sebongkah batu besar hingga ke kuala sungai.",
		],
		"era": [
			"巴当的故事发生在满剌加建国前一百年左右的新加坡拉；对甘榜的说书人来说，这是一则老故事。",
			"Badang's story is set in Singapura, about a century before Melaka was founded; kampung storytellers would have known it as an old tale.",
			"Kisah Badang berlaku di Singapura, kira-kira seratus tahun sebelum Melaka dibuka; bagi tukang cerita kampung, ini cerita orang dahulu kala.",
		],
	},
	"mahsuri": {
		"group": "legend",
		"title": ["玛苏丽", "Mahsuri", "Mahsuri"],
		"body": [
			"浮罗交怡岛上流传着玛苏丽的故事：这位年轻的妻子被人诬告不贞，含冤处死。传说她流出的血是白色的，证明了她的清白；临终前她诅咒这座岛七代不得安宁。她的陵墓至今仍有人前去凭吊。",
			"On the island of Langkawi they tell of Mahsuri, a young wife falsely accused of adultery and put to death. Legend says her blood ran white, proof of her innocence, and that with her last breath she laid a curse of seven generations of misfortune on the island. Her tomb is still visited today.",
			"Di Pulau Langkawi dikisahkan tentang Mahsuri, seorang isteri muda yang difitnah berlaku curang lalu dihukum bunuh. Menurut legenda, darahnya mengalir putih sebagai tanda dia tidak bersalah, dan dengan nafas terakhir dia menyumpah pulau itu supaya tidak aman selama tujuh keturunan. Makamnya masih diziarahi hingga hari ini.",
		],
		"era": [
			"玛苏丽的故事发生在十八世纪末或十九世纪初，比马六甲王朝晚得多。",
			"Mahsuri's story belongs to the late 18th or early 19th century, long after the Melaka sultanate.",
			"Kisah Mahsuri berlaku pada hujung abad ke-18 atau awal abad ke-19, lama selepas Kesultanan Melaka.",
		],
	},
	"sang_kancil_buaya": {
		"group": "legend",
		"title": ["鼠鹿智斗鳄鱼", "Sang Kancil and the Crocodiles", "Sang Kancil dengan Buaya"],
		"body": [
			"在最受喜爱的马来民间故事里，鼠鹿「桑甘吉」想吃对岸熟透的果子，河里却满是鳄鱼。它宣称奉国王之命来清点鳄鱼的数目，叫它们从此岸到彼岸排成一列，然后踩着鳄鱼的背一路蹦过河，嘴里还大声数着数。",
			"In the best-loved Malay folk tale, Sang Kancil the mouse-deer wants the ripe fruit on the far bank of a river full of crocodiles. He announces that the king has ordered him to count them, has them line up from shore to shore, and skips across their backs, counting aloud all the way.",
			"Dalam cerita rakyat Melayu yang paling digemari, Sang Kancil teringin akan buah yang masak ranum di seberang sungai yang penuh dengan buaya. Dia mengumumkan bahawa raja menitahkannya membilang semua buaya, menyuruh mereka berbaris dari tebing ke tebing, lalu melompat di atas belakang mereka sambil mengira dengan suara lantang hingga ke seberang.",
		],
	},
	# ───────────────────────── history ─────────────────────────
	"monsoon": {
		"group": "history",
		"title": ["季候风", "The Trade Winds", "Angin Monsun"],
		"body": [
			"水手们把马来群岛一带称为「风下之地」。大约从十一月起，东北季候风把中国的帆船送到南方；大约从五月起，西南季候风又把印度和阿拉伯的船吹过大洋。满剌加正好位于两个航海季节交会、又有陆地遮挡风浪的海峡里，所以每一艘船都在这里靠岸、做买卖、修船，等待风向转换。",
			"Sailors called the Malay lands 'the lands below the wind'. From about November the north-east monsoon carried junks down from China; from about May the south-west monsoon brought ships across from India and Arabia. Melaka lay in the sheltered straits where the two sailing seasons met, so every crew stopped here, traded, repaired its ship and waited for the wind to turn.",
			"Para pelaut menggelar alam Melayu 'negeri di bawah angin'. Mulai sekitar bulan November, monsun timur laut membawa jong turun dari China; mulai sekitar bulan Mei, monsun barat daya pula menghantar kapal dari India dan Tanah Arab. Melaka terletak di selat yang terlindung, tempat kedua-dua musim pelayaran itu bertemu, maka setiap kapal singgah di sini, berdagang, membaiki kapal dan menunggu angin bertukar.",
		],
	},
	"zheng_he": {
		"group": "history",
		"title": ["郑和宝船", "Zheng He's Treasure Fleets", "Armada Laksamana Cheng Ho"],
		"body": [
			"1405年至1433年间，明朝的郑和七次率领庞大的船队下西洋，并把满剌加当作中途的集结站。随行通事马欢记载，船队在这里立栅筑城、存放货物，等到南风吹起才扬帆回国。1411年，满剌加国王还随船队前往中国，朝见永乐皇帝。",
			"Between 1405 and 1433 the Ming admiral Zheng He led seven great fleets into the Indian Ocean and used Melaka as a staging post. His interpreter Ma Huan records that the fleet built a stockade here to store its goods and waited for the south wind to sail home. In 1411 Melaka's ruler travelled to China with the fleet to visit the emperor.",
			"Antara tahun 1405 dan 1433, Laksamana Cheng Ho dari Dinasti Ming mengetuai tujuh armada besar ke Lautan Hindi dan menjadikan Melaka tempat persinggahan. Jurubahasanya, Ma Huan, mencatat bahawa armada itu membina kubu kayu di sini untuk menyimpan barang dan menunggu angin selatan untuk belayar pulang. Pada tahun 1411, raja Melaka turut belayar ke China bersama armada itu untuk menghadap maharaja.",
		],
	},
	"tin_money": {
		"group": "history",
		"title": ["锡钱", "Tin Money", "Wang Timah"],
		"body": [
			"满剌加的零钱是锡做的。马欢看见当地人把锡铸成小块，用藤条捆成一把一把，买卖时就拿来付账。后来苏丹铸造了刻有自己名号的圆形锡币；在马来各邦，人们甚至把锡锭铸成鳄鱼、乌龟、大象和公鸡的模样。",
			"Melaka's small change was tin. Ma Huan saw tin cast into little blocks and tied in bundles with rattan, to be used in buying and selling. The sultans later struck round tin coins bearing their names, and in the Malay states tin ingots were even cast in the shapes of crocodiles, tortoises, elephants and cockerels.",
			"Wang kecil di Melaka diperbuat daripada timah. Ma Huan melihat timah dituang menjadi ketulan kecil dan diikat berberkas dengan rotan untuk digunakan dalam jual beli. Kemudian para sultan menempa duit timah bulat yang tertera nama mereka, dan di negeri-negeri Melayu jongkong timah turut dituang dalam bentuk buaya, kura-kura, gajah dan ayam jantan.",
		],
	},
	"languages": {
		"group": "history",
		"title": ["八十四种语言", "Eighty-Four Languages", "Lapan Puluh Empat Bahasa"],
		"body": [
			"1511年之后不久住在马六甲的葡萄牙药剂师多默·皮雷斯写道，在这座港口可以听到八十四种语言。古吉拉特人、淡米尔人、孟加拉人、爪哇人、华人、波斯人、阿拉伯人等等，肩并肩做生意，而大家共用的语言就是马来语——整个群岛通行的贸易语言。",
			"Tomé Pires, a Portuguese apothecary who lived in Melaka soon after 1511, wrote that eighty-four languages could be heard in its port. Gujaratis, Tamils, Bengalis, Javanese, Chinese, Persians, Arabs and many more did business side by side, and the tongue they shared was Malay, the trade language of the whole archipelago.",
			"Tomé Pires, ahli ubat Portugis yang tinggal di Melaka tidak lama selepas 1511, menulis bahawa lapan puluh empat bahasa dapat didengar di pelabuhannya. Orang Gujarat, Tamil, Benggala, Jawa, Cina, Parsi, Arab dan ramai lagi berniaga sebelah-menyebelah, dan bahasa yang mereka kongsi ialah bahasa Melayu, lingua franca seluruh Nusantara.",
		],
	},
	"shahbandar": {
		"group": "history",
		"title": ["港务官", "The Harbour Masters", "Syahbandar"],
		"body": [
			"「沙班达尔」（Shahbandar）是波斯语，意思是「港口之主」。满剌加设有四位港务官，各自照管来自一方的商人：古吉拉特；南印度、孟加拉、勃固和巴赛；东南亚各岛；以及中国和它的邻邦。船一靠岸，港务官就上前迎接，替商人安排货仓和住处，再带他们进宫谒见。",
			"Shahbandar is Persian for 'lord of the harbour'. Melaka had four, each looking after traders from one part of the world: Gujarat; southern India, Bengal, Pegu and Pasai; the islands of Southeast Asia; and China and its neighbours. A shahbandar met each ship, found its merchants a warehouse and lodging, and presented them at court.",
			"Syahbandar berasal daripada bahasa Parsi yang bermaksud 'penguasa pelabuhan'. Melaka mempunyai empat orang syahbandar, masing-masing menjaga pedagang dari satu rantau: Gujarat; India Selatan, Benggala, Pegu dan Pasai; pulau-pulau Asia Tenggara; serta China dan negeri jirannya. Syahbandar menyambut setiap kapal, mencarikan gudang dan tempat tinggal untuk saudagarnya, lalu membawa mereka menghadap pembesar.",
		],
	},
	"orang_laut": {
		"group": "history",
		"title": ["海人", "The Orang Laut", "Orang Laut"],
		"body": [
			"「海人」（Orang Laut）以船为家，生活在海峡的岛屿和红树林之间，对每一道水流、每一处沙洲都了如指掌。他们是满剌加王室的忠实追随者：为水师划桨作战，驱赶航道上的海盗，还把过往的商船引向满剌加的港口。",
			"The Orang Laut, the sea people, lived aboard their boats among the islands and mangroves of the straits and knew every current and sandbank. They were loyal followers of Melaka's ruling house: they crewed its war fleet, kept pirates off the sea lanes, and steered passing merchant ships toward its harbour.",
			"Orang Laut tinggal di dalam perahu di celah pulau dan hutan bakau di Selat, dan arif akan setiap arus serta beting pasir. Mereka pengikut setia raja-raja Melaka: mendayung angkatan perang baginda, menghalau lanun dari laluan kapal, dan memandu kapal dagang yang lalu supaya singgah di pelabuhan Melaka.",
		],
	},
	"undang": {
		"group": "history",
		"title": ["马六甲法典", "The Laws of Melaka", "Undang-Undang Melaka"],
		"body": [
			"满剌加把规矩都写成了文字。《马六甲法典》管的是陆上的事，从买卖、债务到官员的职责；另外还有一部《马六甲海事法典》专门管船。法典说，在海上船长就如同君王，舵手的地位相当于宰相，每个水手也各有各的位置。",
			"Melaka wrote its rules down. The Undang-Undang Melaka dealt with life on land, from trade and debts to the duties of officials, and a separate sea code, the Undang-Undang Laut, governed ships. At sea, it says, the captain is as a king: his helmsman ranks like the chief minister, and every sailor has a set place.",
			"Melaka mencatat peraturannya secara bertulis. Undang-Undang Melaka mengatur kehidupan di darat, daripada perniagaan dan hutang hingga tugas para pembesar, manakala Undang-Undang Laut Melaka mengatur kapal. Di laut, menurut undang-undang itu, nakhoda umpama raja, jurumudi setaraf dengan Bendahara, dan setiap anak kapal mempunyai tempat yang tetap.",
		],
	},
	"gotong_royong": {
		"group": "history",
		"title": ["哥东罗勇", "Gotong-Royong", "Gotong-Royong"],
		"body": [
			"「哥东罗勇」（gotong-royong）的意思是大家一起挑起重担。最有名的一幕是「抬屋子」（usung rumah）：有人家要搬迁，几十位邻居把长杆穿到木屋底下，齐声一喊，把整间屋子扛上肩头，一步一步抬到新的地点。没有人拿工钱，主人家只办一场宴席答谢大家。",
			"Gotong-royong means shouldering a load together. Its most famous sight is the usung rumah: when a family must move, dozens of neighbours slide poles under their timber house, lift it whole onto their shoulders and walk it to its new site. No one is paid; the family thanks them with a feast.",
			"Gotong-royong bermaksud sama-sama memikul beban. Pemandangannya yang paling terkenal ialah usung rumah: apabila sebuah keluarga perlu berpindah, berpuluh-puluh jiran menyorong kayu galang di bawah rumah papan itu, mengangkatnya ke bahu dan mengusungnya ke tapak baharu. Tiada upah diminta; tuan rumah membalas budi dengan kenduri.",
		],
	},
	# ───────────────────────── people ─────────────────────────
	"melayu": {
		"group": "people",
		"title": ["马来人", "The Malays", "Orang Melayu"],
		"body": [
			"马来人是甘榜、河流与大海的子民，他们的语言是群岛上每一个港口通用的话。他们最看重「礼貌和教养」（budi bahasa），许多智慧都藏在班顿（pantun）里——这种四行诗的前两行起兴，暗暗呼应后两行的真意。",
			"The Malays are the people of the kampung, the river and the sea, and their language was the common tongue of every port in the archipelago. Their ideal is budi bahasa, courtesy in word and deed, and much of their wisdom is carried in pantun, four-line verses in which the first two lines hint at the meaning of the last two.",
			"Orang Melayu ialah anak kampung, sungai dan laut, dan bahasa mereka menjadi bahasa perantaraan di setiap pelabuhan Nusantara. Mereka menjunjung budi bahasa, iaitu kesantunan dalam tutur kata dan perbuatan, dan banyak kebijaksanaan mereka tersimpan dalam pantun, rangkap empat baris yang dua baris pertamanya menjadi pembayang bagi maksud dua baris akhir.",
		],
	},
	"cina": {
		"group": "people",
		"title": ["华人", "The Chinese", "Orang Cina"],
		"body": [
			"早在满剌加建国以前，华人商贾就已经往来于海峡；随郑和下西洋的人留下的记载里，已经提到这里住着华人的后裔。他们多半来自南方沿海的福建和广东，乘着东北季候风南下，带来丝绸、瓷器和铁器，再把胡椒、锡和香木运回家乡。",
			"Chinese traders were visiting the Straits long before Melaka existed, and the records of Zheng He's voyages already mention people of Chinese descent living here. Most came from the southern coast, from Fujian and Guangdong, sailing down with the north-east monsoon. They brought silk, porcelain and ironware, and carried home pepper, tin and fragrant woods.",
			"Pedagang Cina sudah berulang-alik di Selat lama sebelum Melaka wujud, dan catatan pelayaran Cheng Ho sudah pun menyebut adanya orang berketurunan Cina yang menetap di sini. Kebanyakannya datang dari pantai selatan, iaitu Fujian dan Guangdong, belayar turun mengikut monsun timur laut. Mereka membawa sutera, tembikar dan barang besi, lalu membawa pulang lada, timah dan kayu wangi.",
		],
	},
	"baba_nyonya": {
		"group": "people",
		"title": ["峇峇娘惹", "The Baba Nyonya", "Baba Nyonya"],
		"body": [
			"「峇峇」指男子，「娘惹」指女子，他们是世代定居马六甲的土生华人。他们保留华人的祭祖和婚嫁礼俗，说的却是自成一格的峇峇马来话，还创造出别处吃不到的娘惹菜。据说从前的婆婆挑媳妇，只要听她舂香料的节奏，就知道她厨艺如何。",
			"Baba is the word for the men and Nyonya for the women of the Peranakan Chinese, families who have lived in Melaka for many generations. They kept Chinese ancestor rites and weddings, spoke a Malay of their own, and created a cuisine found nowhere else. A Nyonya was judged, it is said, by the rhythm of her pounding at the mortar.",
			"Baba ialah panggilan bagi lelaki dan Nyonya bagi wanita Cina Peranakan, iaitu keluarga yang sudah turun-temurun menetap di Melaka. Mereka mengekalkan adat menyembah nenek moyang dan adat perkahwinan Cina, bertutur dalam bahasa Melayu Baba yang tersendiri, dan mencipta masakan yang tiada di tempat lain. Kata orang, seorang Nyonya dinilai daripada rentak tumbukan lesungnya.",
		],
		"era": [
			"我们今天认识的峇峇娘惹文化，是在王朝之后的几百年间慢慢成形的，不过它的故事要从最早落脚的那批人说起。",
			"The Baba Nyonya culture we know took shape over the centuries after the sultanate, though its story begins with those first settlers.",
			"Budaya Baba Nyonya yang kita kenali terbentuk sepanjang beberapa abad selepas zaman kesultanan, namun kisahnya bermula dengan peneroka terawal itu.",
		],
	},
	"india": {
		"group": "people",
		"title": ["印度人", "The Indians", "Orang India"],
		"body": [
			"早在满剌加建国一千多年前，印度的船只就已横渡孟加拉湾来到马来海岸。西岸的古吉拉特人和科罗曼德海岸的淡米尔人，运来了全东南亚都在穿的棉布。马来语里至今留着他们的印记，比如 kapal（船）和 kedai（店铺）这两个词就来自淡米尔语。",
			"Ships from India had been crossing the Bay of Bengal to the Malay coast for more than a thousand years before Melaka. Gujaratis from the west coast and Tamils from the Coromandel coast brought the cotton cloth that all Southeast Asia wore. Malay keeps their mark in words such as kapal, ship, and kedai, shop, both from Tamil.",
			"Kapal dari India sudah menyeberangi Teluk Benggala ke pantai Tanah Melayu lebih seribu tahun sebelum Melaka dibuka. Orang Gujarat dari pantai barat dan orang Tamil dari pantai Koromandel membawa kain kapas yang dipakai di seluruh Asia Tenggara. Bahasa Melayu masih menyimpan kesan mereka dalam perkataan seperti kapal dan kedai, yang berasal daripada bahasa Tamil.",
		],
	},
	"chitty": {
		"group": "people",
		"title": ["仄迪人", "The Chitty", "Orang Chetti"],
		"body": [
			"马六甲的仄迪人有时也被称为「土生印度人」。仄迪人的家里设有兴都教的祈祷室，厨房里则汇集了淡米尔、马来和娘惹的烹调手法。每年他们都举行「巴祖」祭祖仪式（Parchu），把丰盛的菜肴摆在香蕉叶上供奉祖先；他们最古老的庙宇，从1781年起就屹立在城里。",
			"The Chitty of Melaka are sometimes called Peranakan Indians. A Chitty home has a Hindu prayer room and a kitchen where Tamil, Malay and Nyonya cooking meet. Each year the family holds Parchu, laying out a feast on banana leaves for their ancestors, and their oldest temple has stood in the town since 1781.",
			"Orang Chetti Melaka kadangkala digelar India Peranakan. Di rumah orang Chetti ada bilik sembahyang Hindu dan dapur tempat masakan Tamil, Melayu dan Nyonya bertemu. Setiap tahun mereka mengadakan Parchu, iaitu jamuan di atas daun pisang untuk roh nenek moyang, dan kuil tertua mereka sudah berdiri di bandar itu sejak tahun 1781.",
		],
	},
	"mamak": {
		"group": "people",
		"title": ["嘛嘛", "The Mamak", "Mamak"],
		"body": [
			"印度裔穆斯林商人大多说淡米尔语，他们把满剌加与南印度各港口、乃至更广大的伊斯兰世界连接起来。有些人与马来贵族联姻，后代还当上了宰相和港务官。「嘛嘛」这个称呼来自淡米尔语的「舅舅」，是对年长男子的尊称。",
			"Indian Muslim traders, mostly Tamil-speaking, linked Melaka to the ports of south India and to the wider Muslim world. Some married into Malay noble families, and their descendants rose to be chief ministers and harbour masters. The name mamak comes from the Tamil word for a maternal uncle, a respectful way to address an older man.",
			"Pedagang India Muslim, yang kebanyakannya berbahasa Tamil, menghubungkan Melaka dengan pelabuhan India Selatan dan dunia Islam yang lebih luas. Ada yang berkahwin dengan keluarga pembesar Melayu, dan keturunan mereka menjadi Bendahara serta syahbandar. Nama mamak berasal daripada kata Tamil untuk bapa saudara sebelah ibu, panggilan hormat bagi lelaki yang lebih tua.",
		],
	},
	"kadazan": {
		"group": "people",
		"title": ["卡达山杜顺族", "The Kadazan-Dusun", "Kadazan-Dusun"],
		"body": [
			"卡达山杜顺族是沙巴最大的原住民族群，在平原和京那巴鲁山周围的山坡上种稻为生。他们把神山奉为圣地，相信祖先的灵魂在那里安息。铜锣是他们珍视的传家宝，一整套铜锣此起彼落、交错敲击，就是他们的音乐。",
			"The Kadazan-Dusun are the largest indigenous group of Sabah, farmers of rice on the plains and on the hill slopes around Mount Kinabalu. They hold the mountain sacred as the resting place of their ancestors' spirits. Bronze gongs are their treasured heirlooms, and their music is a set of gongs played in interlocking rhythm.",
			"Kadazan-Dusun ialah kumpulan peribumi terbesar di Sabah, penanam padi di dataran dan di lereng bukit sekitar Gunung Kinabalu. Mereka memuliakan gunung itu sebagai tempat bersemadinya roh nenek moyang. Gong gangsa ialah pusaka yang disayangi, dan muzik mereka ialah seperangkat gong yang dipalu bersahut-sahutan.",
		],
		"era": [
			"十五世纪时，婆罗洲北部与汶莱的关系比与满剌加密切得多；在这个游戏里，马来西亚各族同住一个甘榜。",
			"In the 15th century northern Borneo looked to Brunei rather than Melaka; in this game all of Malaysia's peoples share one kampung.",
			"Pada abad ke-15, utara Borneo lebih rapat dengan Brunei daripada Melaka; dalam permainan ini semua kaum Malaysia berkongsi satu kampung.",
		],
	},
	"iban": {
		"group": "people",
		"title": ["伊班族", "The Iban", "Orang Iban"],
		"body": [
			"伊班族是砂拉越人口最多的民族，他们沿河而居，乘长舟出行，在山坡上种旱稻。播种或出远门之前，他们会细听七种预兆之鸟的叫声来定吉凶。伊班男子以善于远行闻名：出门「游历」（bejalai），长途跋涉去增广见闻、赢得名声，是成长的必经之路。",
			"The Iban are the largest people of Sarawak, a river people who travel by longboat and plant hill rice on the slopes. Before planting or setting out on a journey they listened for the calls of seven omen birds. Iban men were famed as travellers; to go on bejalai, a long journey to win experience and renown, was part of growing up.",
			"Iban ialah kaum terbesar di Sarawak, orang sungai yang berperahu panjang dan menanam padi bukit di lereng. Sebelum menanam atau memulakan perjalanan, mereka mendengar bunyi tujuh jenis burung petanda. Lelaki Iban terkenal sebagai pengembara; pergi bejalai, iaitu merantau jauh untuk menimba pengalaman dan mencari nama, ialah sebahagian daripada proses menjadi dewasa.",
		],
		"era": [
			"十五世纪时，伊班族住在婆罗洲的大河两岸，离满剌加很远；在这个游戏里，马来西亚各族同住一个甘榜。",
			"In the 15th century the Iban lived along the rivers of Borneo, far from Melaka; in this game all of Malaysia's peoples share one kampung.",
			"Pada abad ke-15, orang Iban tinggal di sepanjang sungai Borneo, jauh dari Melaka; dalam permainan ini semua kaum Malaysia berkongsi satu kampung.",
		],
	},
	"bobohizan": {
		"group": "people",
		"title": ["女祭司波波希赞", "The Bobohizan", "Bobohizan"],
		"body": [
			"波波希赞（bobohizan）是卡达山杜顺族的女祭司，掌管播种、收成、治病和祈福的种种仪式。她的学问都在「里奈」（rinait）里——那是用古老祭祀语言吟诵的长篇祷词，要跟随年长的祭司花许多年背熟。收成时把稻神迎回家的「玛加瓦」仪式（Magavau），就由她主持。",
			"A bobohizan is a Kadazan-Dusun priestess, the keeper of rites for planting, harvest, healing and blessing. Her knowledge lies in the rinait, long chants in an old ritual language, learned by heart over years from an older priestess. It is she who calls the rice spirit home at harvest, in the ceremony called Magavau.",
			"Bobohizan ialah pendeta wanita Kadazan-Dusun yang menjaga upacara menanam, menuai, berubat dan memberkati. Ilmunya tersimpan dalam rinait, iaitu mantera panjang dalam bahasa ritual lama yang dihafal bertahun-tahun daripada bobohizan yang lebih tua. Dialah yang menjemput semangat padi pulang pada musim menuai, dalam upacara yang dipanggil Magavau.",
		],
	},
	"lemambang": {
		"group": "people",
		"title": ["吟唱诗人勒曼邦", "The Lemambang", "Lemambang"],
		"body": [
			"勒曼邦（lemambang）是伊班族的吟唱诗人。在盛大的庆典上，他手持长杖，带着和声的同伴在长屋的长廊上来回踱步，吟唱「迪芒」（timang）——用诗歌邀请众神前来赴宴，并一步一步述说神灵来到长屋的旅程。一场吟唱可以从黄昏唱到天亮，全凭记忆。",
			"A lemambang is an Iban bard. At the great festivals he and his chorus pace the length of the longhouse gallery, staff in hand, chanting the timang: sung poetry that invites the gods to the feast and follows their journey to the house step by step. A chant can last from dusk until dawn, entirely from memory.",
			"Lemambang ialah penyair dan pengucap mantera Iban. Dalam gawai besar, dia dan para pengiringnya berjalan mundar-mandir di sepanjang ruai sambil memegang tongkat dan melagukan timang: puisi yang menjemput para dewa ke majlis serta mengisahkan perjalanan mereka ke rumah panjang, selangkah demi selangkah. Timang boleh berlarutan dari senja hingga subuh, semuanya daripada ingatan.",
		],
	},
	"pendekar": {
		"group": "people",
		"title": ["武士", "The Pendekar", "Pendekar"],
		"body": [
			"「本德卡」（pendekar）是马来武术的高手，但这个称号不只代表武艺高强。人们期望他谦逊、不轻易动怒、忠心耿耿，只为保护君主、甘榜和弱小才出手。马来俗语用稻子比喻真正的学问：稻穗越饱满，头垂得越低。",
			"A pendekar is a master of silat, but the title means more than a skilled fighter. He was expected to be humble, slow to anger and loyal, and to use his art only in defence of his ruler, his village and the weak. A Malay saying likens true knowledge to rice: the fuller the ear, the lower it bows.",
			"Pendekar ialah orang yang mahir bersilat, tetapi gelaran itu membawa makna lebih daripada sekadar handal bertarung. Dia diharapkan merendah diri, tidak cepat marah dan setia, serta menggunakan ilmunya hanya untuk mempertahankan raja, kampung dan orang yang lemah. Kata pepatah, ikutlah resmi padi: semakin berisi, semakin tunduk.",
		],
	},
	"nelayan": {
		"group": "people",
		"title": ["渔夫", "The Fisherman", "Nelayan"],
		"body": [
			"渔夫读海就像读书：看水色、看盘旋的海鸟、闻风里的气味。在东海岸，有些渔船上还有一位「听鱼人」（juru selam），他滑下船去，把头埋进水里聆听鱼群，单凭声音就能说出是哪一种鱼。渔获怎样在船员和船主之间分配，也自有一套老规矩。",
			"A fisherman reads the sea like a book: the colour of the water, the wheeling of birds, the smell of the wind. On the east coast some crews had a juru selam, a fish listener who held his head under water to hear the shoals and name the fish by sound. The catch was shared among crew and boat-owner by fixed custom.",
			"Nelayan membaca laut seperti membaca kitab: warna air, burung yang berlegar, dan bau angin. Di pantai timur, sesetengah perahu mempunyai juru selam, yang turun ke air dan membenamkan kepala untuk mendengar kawanan ikan lalu menamakan jenisnya daripada bunyi sahaja. Hasil tangkapan dibahagi antara awak-awak dengan tuan perahu mengikut adat yang tetap.",
		],
	},
	"petani": {
		"group": "people",
		"title": ["稻农", "The Rice Farmer", "Pesawah"],
		"body": [
			"稻农的一年跟着雨水走。秧苗先在苗床里育好，再拔起来一株一株插进灌了水的田里——这是弯腰弓背的苦活，邻里轮流互相帮忙。稻子快熟的时候，孩子们拉动绳子，让一串串稻草人和响器哗啦作响来赶鸟；到了收割，全村人一起下田。",
			"The rice farmer's year follows the rain. Seedlings are raised in a nursery bed, then pulled and replanted by hand in the flooded field, a back-bending job that neighbours share in turns. While the grain ripens, children pull strings of rattling scarecrows to keep the birds off, and the whole village joins the harvest.",
			"Tahun seorang pesawah mengikut hujan. Anak padi disemai di tapak semaian, kemudian dicabut dan ditanam semula dengan tangan di petak yang digenangi air, kerja membongkok yang dikongsi jiran secara berderau. Ketika padi menguning, kanak-kanak menarik tali orang-orang yang berkerincing untuk menghalau burung, dan seluruh kampung turun menuai.",
		],
	},
	# ───────────────────────── food ─────────────────────────
	"ketupat": {
		"group": "food",
		"title": ["马来粽", "Ketupat", "Ketupat"],
		"body": [
			"马来粽（ketupat）是把米装进用两条嫩椰叶编成的小篓里煮熟的。米粒吸水膨胀，紧紧挤在叶篓里，凝成一块结实的饭糕，切开后配仁当或沙爹酱吃。开斋节前夕编叶篓，是一门在家里代代相传的手艺。",
			"Ketupat is rice boiled inside a little basket woven from two strips of young coconut leaf. As the grains swell they press against the weave and set into a firm cake, which is cut open and eaten with rendang or satay sauce. Weaving the cases on the eve of Hari Raya is a skill handed down within the family.",
			"Ketupat ialah nasi yang direbus di dalam sarung kecil yang dianyam daripada dua helai daun kelapa muda. Apabila beras mengembang, butirnya memadat di dalam anyaman menjadi nasi himpit yang pejal, lalu dibelah dan dimakan dengan rendang atau kuah kacang. Menganyam sarung ketupat pada malam raya ialah kemahiran yang diwarisi dalam keluarga.",
		],
		"era": [
			"花生来自美洲，十六世纪以后才传到这里，沙爹也是后来的事；那时的马来粽是配用椰浆和香料煮的肉吃的。",
			"Peanuts came from the Americas after 1500, and satay is later still; in those days ketupat was eaten with meat stewed in coconut milk and spices.",
			"Kacang tanah datang dari benua Amerika selepas tahun 1500, dan satay lebih lewat lagi; pada zaman itu ketupat dimakan dengan daging yang dimasak bersama santan dan rempah.",
		],
	},
	"lemang": {
		"group": "food",
		"title": ["竹筒饭", "Lemang", "Lemang"],
		"body": [
			"竹筒饭（lemang）是把糯米和椰浆装进衬了香蕉叶的青竹筒里烤熟的。竹筒斜靠在慢火旁的横杆上，要用手不停转动好几个小时，米才熟得均匀。把竹筒劈开，一条带着烟火香、油润的糯米饭就滑了出来，切片就能吃。",
			"Lemang is glutinous rice and coconut milk cooked inside a length of green bamboo lined with banana leaf. The tubes are leaned against a rail beside a slow fire and turned by hand for hours so the rice cooks evenly. Split the bamboo and out slides a smoky, rich cylinder, ready to slice.",
			"Lemang ialah pulut dan santan yang dimasak di dalam buluh muda beralas daun pisang. Buluh disandarkan pada palang di tepi api yang perlahan dan dipusing dengan tangan selama berjam-jam supaya masaknya sekata. Belah buluh itu, maka keluarlah lemang yang berlemak dan berbau asap, sedia untuk dipotong.",
		],
	},
	"rendang": {
		"group": "food",
		"title": ["仁当", "Rendang", "Rendang"],
		"body": [
			"仁当（rendang）源自苏门答腊的米南加保人，随着他们渡过海峡传开。肉放在椰浆和香料里慢熬几个小时，直到汤汁收干，析出的椰油把肉煎成深褐色。这样煮是为了耐放：做得好的仁当带上路，几个星期都不会坏。",
			"Rendang began among the Minangkabau of Sumatra and travelled with them across the straits. Meat is simmered in coconut milk and spices for hours until the liquid is gone and the oil fries the meat dark. It was cooked this way to keep: a well-made rendang could last for weeks on a journey without spoiling.",
			"Rendang berasal daripada orang Minangkabau di Sumatera dan merentas Selat bersama mereka. Daging direneh di dalam santan dan rempah selama berjam-jam sehingga kuahnya kering dan minyaknya menggoreng daging menjadi gelap. Cara ini dipilih supaya tahan lama: rendang yang elok boleh dibawa berjalan berminggu-minggu tanpa basi.",
		],
		"era": [
			"今天的仁当少不了辣椒，而辣椒在1511年之后才传到这里；更早的厨子应该是用胡椒和姜来提辣。",
			"Today's rendang is hot with chilli, which reached these shores only after 1511; earlier cooks would have used pepper and ginger for heat.",
			"Rendang hari ini pedas dengan cili, yang hanya sampai ke sini selepas 1511; tukang masak sebelum itu tentu memakai lada hitam dan halia.",
		],
	},
	"nasi_lemak": {
		"group": "food",
		"title": ["椰浆饭", "Nasi Lemak", "Nasi Lemak"],
		"body": [
			"椰浆饭（nasi lemak）的意思是「油润的饭」：米加椰浆和一小束打结的班兰叶蒸熟，配上酥脆的江鱼仔、花生、黄瓜、鸡蛋和一勺参峇辣酱。用香蕉叶包好，就是农夫带下田的早餐，放到肚子饿了也不会变味。许多马来西亚人把它视为国菜。",
			"Nasi lemak means 'rich rice': rice steamed with coconut milk and a knot of pandan leaf, served with crisp anchovies, peanuts, cucumber, egg and a spoonful of sambal. Wrapped in a banana leaf, it was a farmer's breakfast that stayed fresh in the field until hunger called. Many Malaysians call it the national dish.",
			"Nasi lemak ialah nasi yang ditanak dengan santan dan sehelai daun pandan bersimpul, dihidangkan dengan ikan bilis rangup, kacang, timun, telur dan sesudu sambal. Dibungkus dengan daun pisang, ia menjadi bekal sarapan petani yang tahan di sawah sehingga lapar menjelma. Ramai rakyat Malaysia menganggapnya hidangan kebangsaan.",
		],
		"era": [
			"参峇里的辣椒和配菜的花生都是后来才从美洲传入的；至于椰浆饭本身，当年任何一个甘榜都煮得出来。",
			"The chilli in the sambal and the peanuts on the side both arrived later, from the Americas; the coconut rice itself could have been cooked in any kampung of the time.",
			"Cili dalam sambal dan kacang tanahnya tiba kemudian dari benua Amerika; nasi santannya sendiri boleh ditanak di mana-mana kampung pada zaman itu.",
		],
	},
	"satay": {
		"group": "food",
		"title": ["沙爹", "Satay", "Sate"],
		"body": [
			"沙爹（satay）是把小块的肉用黄姜和香料腌过，串在椰叶梗削成的细签上，放在炭火上烤，师傅一边烤一边摇扇子。吃的时候蘸花生酱，配黄瓜、生洋葱和切块的马来粽。加影（Kajang）这座小镇就以沙爹闻名。",
			"Satay is small pieces of meat, marinated in turmeric and spices, threaded on a thin skewer cut from the rib of a coconut leaf and grilled over charcoal while the cook fans the flames. It is eaten with peanut sauce, cucumber, raw onion and cubes of ketupat. The town of Kajang is famous for it.",
			"Sate ialah ketulan kecil daging yang diperap dengan kunyit dan rempah, dicucuk pada lidi kelapa, lalu dibakar di atas bara arang sambil dikipas. Sate dimakan dengan kuah kacang, timun, bawang dan ketupat yang dipotong dadu. Pekan Kajang terkenal kerana satenya.",
		],
		"era": [
			"一般认为沙爹是十九世纪从爪哇传开的，花生酱用的花生也来自美洲；游戏让它提早上桌了。",
			"Satay is thought to have spread from Java in the 19th century, and its peanut sauce uses a nut from the Americas; we serve it early.",
			"Sate dipercayai tersebar dari Jawa pada abad ke-19, dan kacang tanah untuk kuahnya berasal dari benua Amerika; di sini kami menghidangkannya lebih awal.",
		],
	},
	"roti_canai": {
		"group": "food",
		"title": ["印度煎饼", "Roti Canai", "Roti Canai"],
		"body": [
			"印度煎饼（roti canai）是用面粉、水和酥油做的薄饼。师傅把面团又摔又甩，在半空中旋成薄得像布一样的一大片，再层层折起、把空气包在里面，放到热铁板上煎得外酥内软。吃的时候用手撕开，蘸豆泥咖喱或咖喱汁。",
			"Roti canai is a flatbread of flour, water and ghee. The cook slaps and spins the dough in the air until it is as thin as cloth, folds it over itself to trap layers of air, and fries it on a hot griddle. It is torn by hand and dipped in dhal or curry.",
			"Roti canai ialah roti leper daripada tepung, air dan minyak sapi. Tukang roti menebar dan melibas doh di udara sehingga senipis kain, melipatnya berlapis-lapis supaya udara terperangkap, lalu memasaknya di atas kuali leper yang panas. Roti dicarik dengan tangan dan dicicah ke dalam kuah dal atau kari.",
		],
		"era": [
			"印度煎饼是十九、二十世纪随印度裔穆斯林厨师传来的；在王朝时代，面粉还是稀罕的奢侈品。",
			"Roti canai came with Indian Muslim cooks in the 19th and 20th centuries; wheat flour was a rare luxury in the sultanate.",
			"Roti canai dibawa oleh tukang masak India Muslim pada abad ke-19 dan ke-20; tepung gandum barang mewah yang jarang ada pada zaman kesultanan.",
		],
	},
	"teh_tarik": {
		"group": "food",
		"title": ["拉茶", "Teh Tarik", "Teh Tarik"],
		"body": [
			"拉茶（teh tarik）的意思就是「拉出来的茶」。浓红茶加上甜炼奶，从一个杯子高高倒进另一个杯子，一来一回，拉出一道长长的茶色水带。这样一拉，茶凉了、匀了，还冒出厚厚的泡沫，而好手是一滴也不会洒的。",
			"Teh tarik means 'pulled tea'. Strong black tea with sweet milk is poured from one mug to another at arm's length, back and forth, in a long brown ribbon. The pulling cools the tea, mixes it and raises a thick froth, and a good tea-puller never spills a drop.",
			"Teh tarik ialah teh pekat bersusu manis yang dituang dari satu kole ke satu kole lain sejauh sedepa, berulang-alik, hingga membentuk juraian panjang berwarna perang. Tarikan itu menyejukkan dan menyebatikan teh serta menaikkan buih yang tebal, dan penarik teh yang mahir tidak menumpahkan walau setitik.",
		],
		"era": [
			"喝奶茶是二十世纪才在马来西亚形成的习惯；王朝时代的人喝的是清水、椰子水和棕榈酒。",
			"Tea with milk became a Malaysian habit only in the 20th century; people of the sultanate drank water, coconut water and palm toddy.",
			"Minum teh susu hanya menjadi kebiasaan di Malaysia pada abad ke-20; orang zaman kesultanan minum air, air kelapa dan nira.",
		],
	},
	"cili": {
		"group": "food",
		"title": ["辣椒", "Chilli", "Cili"],
		"body": [
			"很难想象没有辣椒的马来西亚菜，可是马六甲王朝的厨子其实从没见过辣椒。辣椒原产美洲，十六世纪才由葡萄牙人带到亚洲。在那之前，辣味来自黑胡椒、荜拔（长胡椒）和姜，而马来语里的「lada」指的只是胡椒。",
			"It is hard to imagine Malaysian food without chilli, yet no cook in the Melaka sultanate ever saw one. Chillies are native to the Americas and were carried to Asia by the Portuguese in the 1500s. Before that, heat came from black pepper, long pepper and ginger, and 'lada' meant pepper alone.",
			"Sukar membayangkan masakan Malaysia tanpa cili, namun tukang masak zaman Kesultanan Melaka tidak pernah melihatnya. Cili berasal dari benua Amerika dan dibawa ke Asia oleh orang Portugis pada abad ke-16. Sebelum itu, rasa pedas datang daripada lada hitam, cabai jawa dan halia, dan perkataan 'lada' hanya bermaksud lada hitam.",
		],
		"era": [
			"这个甘榜里种着辣椒，算是一点时代错置——因为少了它，马来西亚人的饭桌总觉得不完整。",
			"The chilli plants in this kampung are a small anachronism, kept because no Malaysian table feels complete without them.",
			"Pokok cili di kampung ini melangkaui zamannya, dikekalkan kerana hidangan orang Malaysia terasa tidak lengkap tanpanya.",
		],
	},
	"kuih": {
		"group": "food",
		"title": ["娘惹糕", "Nyonya Kuih", "Kuih Nyonya"],
		"body": [
			"娘惹糕是用米粉、椰浆和椰糖做成的小糕点，颜色都来自庭院：班兰叶染出绿色，蝶豆花染出蓝色。椰丝球（onde-onde）是裹着椰丝的绿色软团子，一口咬下去，里头融化的马六甲椰糖就流了出来。要做得好，得有耐心，手也要轻巧。",
			"Nyonya kuih are small cakes of rice flour, coconut milk and palm sugar, coloured by the garden: green from pandan leaf, blue from the butterfly-pea flower. Onde-onde are soft green balls rolled in grated coconut that burst with melted gula melaka when bitten. Making them well takes patience and a light hand.",
			"Kuih Nyonya ialah kuih kecil daripada tepung beras, santan dan gula melaka, diwarnakan oleh hasil laman sendiri: hijau daripada daun pandan, biru daripada bunga telang. Onde-onde ialah bebola hijau lembut bersalut kelapa parut yang memancutkan gula melaka cair apabila digigit. Membuatnya dengan elok menuntut kesabaran dan tangan yang ringan.",
		],
	},
	"hinava": {
		"group": "food",
		"title": ["希纳瓦生鱼", "Hinava", "Hinava"],
		"body": [
			"希纳瓦（hinava）是卡达山杜顺族吃鲜鱼的方法：把生马鲛鱼切成薄片，拌上酸柑汁、红葱头丝、姜丝，再加上磨碎的「邦邦岸」果核——那是婆罗洲的一种野芒果。酸汁让鱼肉变白、变紧实，就像煮熟了一样，却完全不用生火。",
			"Hinava is the Kadazan-Dusun way with fresh fish: thin slices of raw mackerel are tossed with lime juice, sliced shallots, ginger and the grated seed of the bambangan, a wild Bornean mango. The sour juice firms and whitens the flesh as though it had been cooked, with no fire at all.",
			"Hinava ialah cara orang Kadazan-Dusun menikmati ikan segar: hirisan nipis ikan tenggiri mentah digaul dengan air limau, bawang merah, halia dan biji bambangan yang diparut, iaitu sejenis mangga hutan Borneo. Air limau yang masam memutihkan dan memejalkan isi ikan seolah-olah sudah dimasak, tanpa api sedikit pun.",
		],
	},
	"pansoh": {
		"group": "food",
		"title": ["竹筒鸡", "Manok Pansoh", "Manok Pansoh"],
		"body": [
			"竹筒鸡（manok pansoh）是伊班族节庆时的佳肴：把鸡肉、香茅、姜和山野香草塞进一截青竹筒，筒口用叶子堵上，再把竹筒斜架在明火上烤。鸡肉在自己的汁水里焖熟，还带着竹子清甜的香气。",
			"Manok pansoh is the Iban festival dish: chicken, lemongrass, ginger and wild herbs are packed into a tube of green bamboo, the mouth is plugged with leaves, and the tube is propped over an open fire. The meat steams in its own juices and takes on the sweet scent of the bamboo.",
			"Manok pansoh ialah hidangan perayaan orang Iban: ayam, serai, halia dan herba hutan dipadatkan ke dalam ruas buluh muda, mulut buluh disumbat dengan daun, lalu buluh disandarkan di atas api terbuka. Daging masak di dalam airnya sendiri dan menyerap bau harum buluh.",
		],
	},
	"tuak_lihing": {
		"group": "food",
		"title": ["米酒：杜阿克与丽兴", "Tuak and Lihing", "Tuak dan Lihing"],
		"body": [
			"婆罗洲的米酒做法大同小异：煮熟的糯米拌上酒饼（ragi）——各家都有自己配方的干酵母饼——再装进瓮里发酵。伊班族把这种甜而微浊的酒叫作「杜阿克」（tuak），客人一登上长屋的梯级，主人就先敬上一杯。卡达山杜顺族则把自己的米酒叫作「丽兴」（lihing）。",
			"Borneo's rice wines begin the same way: cooked glutinous rice is mixed with ragi, a dry yeast cake made to a family recipe, and left in a jar. The Iban call the sweet, cloudy result tuak, and offer the first cup to a guest at the top of the longhouse steps. The Kadazan-Dusun call theirs lihing.",
			"Arak beras Borneo bermula dengan cara yang sama: pulut yang dimasak digaul dengan ragi, yang dibuat mengikut petua keluarga, lalu diperam di dalam tajau. Orang Iban memanggil hasilnya yang manis dan keruh itu tuak, dan menghulurkan cawan pertama kepada tetamu di kepala tangga rumah panjang. Orang Kadazan-Dusun pula menamakan arak beras mereka lihing.",
		],
	},
	"durian": {
		"group": "food",
		"title": ["榴梿", "Durian", "Durian"],
		"body": [
			"榴梿的名字来自马来语的「duri」，意思是刺。它的气味浓烈得能传遍整片森林，把大象、老虎和人猿都引到落果旁边。带刺的硬壳里，是一瓣瓣像奶冻一样绵软的果肉。爱吃榴梿的人都等它自己从树上掉下来，因为那时才算真正熟透。",
			"The durian takes its name from duri, the Malay word for thorn. Its smell is so strong that it carries through the forest, drawing elephants, tigers and orang-utans to the fallen fruit. Inside the spiked shell lie soft, custard-like segments. Lovers of durian wait for it to drop on its own, for only then is it truly ripe.",
			"Nama durian datang daripada perkataan duri. Baunya begitu kuat sehingga merebak ke seluruh hutan dan menarik gajah, harimau dan orang utan ke buah yang gugur. Di dalam kulitnya yang berduri terdapat ulas-ulas lembut seperti kastard. Penggemar durian menunggu buah itu gugur sendiri, kerana ketika itulah durian benar-benar masak.",
		],
	},
	"rempah": {
		"group": "food",
		"title": ["香料", "The Spices of the Trade", "Rempah Dagangan"],
		"body": [
			"香料之所以值得远渡重洋去买，是因为每一种都只长在少数几个地方。胡椒来自印度和苏门答腊，肉桂来自斯里兰卡，丁香只产于摩鹿加的几座小岛，肉豆蔻更是只有小小的班达群岛才有。它们全都经过满剌加转运，所以皮雷斯写道：谁做了马六甲的主人，谁就扼住了威尼斯的咽喉。",
			"Spices were worth the long voyage because each grew in only a few places. Pepper came from India and Sumatra, cinnamon from Sri Lanka, cloves from a handful of small islands in Maluku, and nutmeg from the tiny Banda islands alone. All passed through Melaka; Tomé Pires wrote that whoever was lord of Melaka had his hand on the throat of Venice.",
			"Rempah berbaloi dicari merentas lautan kerana setiap jenisnya hanya tumbuh di beberapa tempat. Lada datang dari India dan Sumatera, kayu manis dari Sri Lanka, cengkih dari beberapa pulau kecil di Maluku, dan buah pala hanya dari Kepulauan Banda. Semuanya melalui Melaka; kerana itulah Tomé Pires menulis bahawa sesiapa yang menguasai Melaka, tangannya mencekak leher Venice.",
		],
	},
	# ───────────────────────── crafts and arts ─────────────────────────
	"keris": {
		"group": "craft",
		"title": ["马来短剑", "The Keris", "Keris"],
		"body": [
			"马来短剑（keris）的剑身靠近剑柄处向外展开，许多还弯弯曲曲，像一条游动的蛇。弯的数目有讲究，一定是单数。它不只是武器，更是一件有自己「脾性」的传家宝，男子穿正式礼服时就把它佩在腰间。",
			"The keris is a dagger with a blade that widens at the base and is often wavy, like a snake in motion. The curves are counted and are always an odd number. A keris was more than a weapon: it was an heirloom with a character of its own, worn at the waist as part of a man's formal dress.",
			"Keris ialah senjata pendek yang bilahnya melebar di pangkal dan sering berlok-lok seperti ular yang menjalar. Bilangan loknya dikira dan sentiasa ganjil. Keris bukan sekadar senjata: keris ialah pusaka yang dipercayai mempunyai tuah sendiri, dan disisip di pinggang sebagai pelengkap pakaian istiadat lelaki.",
		],
	},
	"batik": {
		"group": "craft",
		"title": ["峇迪蜡染", "Batik", "Batik"],
		"body": [
			"峇迪（batik）蜡染是用蜡来画花纹的布。师傅拿着「蜡壶笔」（canting）——一个带细嘴的小铜杯——用热蜡描出花和叶，再把布染色；蜡盖住的地方，颜色就染不上去。马来西亚的峇迪以大朵、鲜艳、线条流畅的花卉图案著称。",
			"Batik is cloth patterned with wax. The maker draws flowers and leaves in hot wax with a canting, a small copper cup with a spout, then dyes the cloth; where the wax lies, the colour cannot reach. Malaysian batik is known for large, bright, free-flowing floral designs.",
			"Batik ialah kain yang dicorakkan dengan lilin. Pembatik melukis bunga dan daun dengan lilin panas menggunakan canting, iaitu bekas tembaga kecil yang bermuncung, kemudian mencelup kain itu; di tempat yang berlilin, warna tidak dapat meresap. Batik Malaysia terkenal dengan corak bunga yang besar, cerah dan bebas.",
		],
		"era": [
			"马来西亚本土的峇迪作坊是二十世纪初在东海岸兴起的；王朝时代的精美花布，是用船从印度和爪哇运来的。",
			"Malaysia's own batik workshops began on the east coast in the early 20th century; in the sultanate's day fine patterned cloth came by ship from India and Java.",
			"Bengkel batik Malaysia sendiri bermula di pantai timur pada awal abad ke-20; pada zaman kesultanan, kain bercorak halus dibawa dengan kapal dari India dan Jawa.",
		],
	},
	"songket": {
		"group": "craft",
		"title": ["宋吉锦", "Songket", "Songket"],
		"body": [
			"宋吉锦（songket）是织入金线或银线花纹的丝织或棉织锦缎。它的名字来自「sungkit」，意思是挑起——织工用细棍挑起经线，把金属线一根根穿过去。织成一幅往往要好几个月，从前只有王室才能穿用。",
			"Songket is silk or cotton brocade with patterns picked out in gold or silver thread. The name comes from sungkit, to hook or lift, because the weaver raises the warp threads with a fine stick to slip the metal thread beneath. A single length can take months, and it was once reserved for royalty.",
			"Songket ialah kain tenun sutera atau kapas yang bercorak benang emas atau perak. Namanya berasal daripada perkataan sungkit, kerana penenun menyungkit benang loseng dengan lidi halus untuk menyelitkan benang emas di bawahnya. Sehelai kain boleh mengambil masa berbulan-bulan, dan dahulu songket hanya dipakai oleh kerabat diraja.",
		],
	},
	"pua_kumbu": {
		"group": "craft",
		"title": ["普阿昆布织毯", "Pua Kumbu", "Pua Kumbu"],
		"body": [
			"普阿昆布（pua kumbu）是伊班族的神圣织毯，由妇女织成。织之前，先用纤维把一束束纱线紧紧扎起来，扎住的地方染不上颜色，等到解开扎结，图案才显现出来。据说最有灵力的图案，是织布人在梦里得到的。",
			"Pua kumbu is the sacred blanket of the Iban, woven by women. Before weaving, bundles of thread are tied tightly with fibre so that those parts resist the dye, and the pattern appears only when the knots come off. The most powerful designs are said to come to a weaver in a dream.",
			"Pua kumbu ialah kain tenun keramat orang Iban yang ditenun oleh kaum wanita. Sebelum ditenun, berkas benang diikat ketat dengan serat supaya bahagian itu tidak dimasuki pewarna, dan coraknya hanya muncul apabila ikatan dibuka. Corak yang paling berkuasa dikatakan datang kepada penenun melalui mimpi.",
		],
	},
	"labu_sayong": {
		"group": "craft",
		"title": ["沙容葫芦壶", "Labu Sayong", "Labu Sayong"],
		"body": [
			"沙容葫芦壶（labu sayong）是霹雳州沙容出产的黑色陶水壶，形状像葫芦：圆圆的肚子、细细的颈。陶土不上釉，少许水会渗出壶壁蒸发，壶里的水就一直清凉。那一身黑色，是趁陶壶还烫的时候埋进稻壳里熏出来的。",
			"Labu sayong is a black water jar from Sayong in Perak, shaped like a bottle gourd with a round belly and a narrow neck. The clay is left unglazed, so a little water seeps through and evaporates, keeping what is inside cool. Its black colour comes from plunging the hot jar into rice husks.",
			"Labu sayong ialah bekas air hitam dari Sayong, Perak, berbentuk seperti buah labu air dengan perut yang bulat dan leher yang tirus. Tanah liatnya tidak disepuh, maka sedikit air meresap keluar lalu menyejat dan menyejukkan air di dalamnya. Warna hitamnya terhasil apabila labu yang masih panas dibenamkan ke dalam sekam padi.",
		],
		"era": [
			"沙容的陶匠已经传承了好几百年；至于葫芦本身，则是甘榜最早的水壶。",
			"Sayong's potters have worked for a few hundred years; the gourd itself was the kampung's first water bottle.",
			"Tukang labu di Sayong sudah bertukang selama beberapa ratus tahun; buah labu itu sendiri ialah bekas air pertama orang kampung.",
		],
	},
	"wayang_kulit": {
		"group": "craft",
		"title": ["皮影戏", "Wayang Kulit", "Wayang Kulit"],
		"body": [
			"在皮影戏（wayang kulit）里，一位「皮影师傅」（tok dalang）坐在白布幕后，凭着一盏灯，就让一整部史诗活了起来。每一个皮偶都由他操纵，每一个角色都由他配音，身后的乐师也听他指挥。吉兰丹的皮影戏演的是罗摩王子的故事，往往一演就到深夜。",
			"In wayang kulit one man, the tok dalang, sits behind a white cloth screen with a single lamp and brings a whole epic to life. He moves every flat leather puppet, speaks in every voice and directs the musicians behind him. Kelantan's shadow play tells the story of Prince Rama, and a performance can run late into the night.",
			"Dalam wayang kulit, seorang tok dalang duduk di belakang kelir putih dengan sebuah pelita dan menghidupkan seluruh hikayat. Dialah yang menggerakkan setiap patung kulit, melakonkan setiap suara dan memimpin pemuzik di belakangnya. Wayang kulit Kelantan membawa kisah Seri Rama, dan persembahannya boleh berlarutan hingga jauh malam.",
		],
	},
	"dondang_sayang": {
		"group": "craft",
		"title": ["咚当沙央", "Dondang Sayang", "Dondang Sayang"],
		"body": [
			"咚当沙央（dondang sayang）意思是「情歌」，是马六甲独有的对唱艺术。两位歌手你来我往地对唱班顿，每一首四行诗都是即兴编出来回应对方的，俏皮又机智，小乐队则在一旁奏着悠缓摇曳的曲调。马六甲的马来人、峇峇娘惹、仄迪人和葡裔欧亚人这四个族群都唱它。",
			"Dondang sayang, 'love ballad', is Melaka's own art of sung repartee. Two singers trade pantun, each quatrain made up on the spot to answer the last, teasing and witty, while a small band keeps a slow, swaying tune. It is shared by four Melaka communities: Malay, Baba Nyonya, Chitty and Portuguese-Eurasian.",
			"Dondang sayang ialah seni berbalas pantun dalam lagu yang lahir di Melaka. Dua orang penyanyi berjual beli pantun, setiap rangkap digubah serta-merta untuk menjawab rangkap sebelumnya, penuh usikan dan kebijaksanaan, sementara sekumpulan kecil pemuzik mengalunkan irama yang perlahan dan mendayu. Seni ini dikongsi oleh empat masyarakat Melaka: Melayu, Baba Nyonya, Chetti dan Serani Portugis.",
		],
		"era": [
			"领奏的乐器是随葡萄牙人传来的小提琴；用歌声对唱班顿的传统则更为古老。",
			"Its lead instrument is the violin, which arrived with the Portuguese; exchanging pantun in song is older.",
			"Alat utamanya ialah biola yang datang bersama orang Portugis; berbalas pantun dalam nyanyian sudah ada lebih awal.",
		],
	},
	"kompang": {
		"group": "craft",
		"title": ["弓邦鼓", "The Kompang", "Kompang"],
		"body": [
			"弓邦鼓（kompang）是一种蒙着羊皮的浅身手鼓，一手拿着，一手拍打。它从不单独演奏：一队鼓手分成几组，每组拍打一种简单的节奏，几种节奏互相扣合，汇成一片滚滚的鼓声——老远就让人知道，迎亲的队伍来了。",
			"The kompang is a shallow hand drum with a goatskin head, held in one hand and struck with the other. It is never played alone. A group splits into parts that each beat a different simple pattern, and the patterns lock together into one rolling rhythm that announces a wedding procession from far down the road.",
			"Kompang ialah gendang leper bermuka kulit kambing yang dipegang dengan sebelah tangan dan dipalu dengan tangan yang sebelah lagi. Kompang tidak pernah dimainkan seorang diri. Sekumpulan pemain berpecah kepada beberapa bahagian yang masing-masing memalu rentak mudah yang berlainan, dan rentak itu bertingkah menjadi satu paluan gemuruh yang mengumumkan perarakan pengantin dari jauh.",
		],
	},
	"gamelan_gong": {
		"group": "craft",
		"title": ["铜锣", "The Gong", "Gong"],
		"body": [
			"铜锣的声音，在这个甘榜的每一个族群里都听得到。马来宫廷音乐用它打拍子，华人舞狮的锣鼓钹里少不了它，沙巴的苏玛绍舞随它摇摆，砂拉越的雅吉舞踩着它的节奏。在婆罗洲，铜锣还是财富：它算在一家的家产里，也是聘礼的一部分。",
			"The bronze gong sounds in every community of this kampung. It marks time in Malay court music, joins the drum and cymbals of the Chinese lion dance, sets the sumazau swaying in Sabah and the ngajat stepping in Sarawak. In Borneo, gongs were also wealth: they were counted in a family's fortune and given in marriage settlements.",
			"Bunyi gong gangsa kedengaran dalam setiap masyarakat di kampung ini. Gong menjadi penanda rentak dalam muzik istana Melayu, mengiringi gendang dan simbal tarian singa Cina, mengayunkan sumazau di Sabah dan menggerakkan langkah ngajat di Sarawak. Di Borneo, gong juga harta: ia dikira sebagai kekayaan keluarga dan dijadikan berian perkahwinan.",
		],
	},
	"kavadi": {
		"group": "craft",
		"title": ["卡瓦第", "The Kavadi", "Kavadi"],
		"body": [
			"卡瓦第（kavadi）意为「担子」，是信徒扛在肩上、献给姆鲁甘神的供奉。最简单的卡瓦第是一座拱形木架，饰以孔雀羽毛，因为孔雀是姆鲁甘神的坐骑。这个习俗源自伊顿班的传说：他用一根扁担，把两座山挑在肩上。",
			"A kavadi is a 'burden' carried on the shoulders as an act of devotion to Lord Murugan. The simplest is an arched wooden frame decorated with peacock feathers, the peacock being Murugan's mount. The custom recalls Idumban, who in legend carried two hills hung from a pole across his shoulders.",
			"Kavadi bermaksud 'beban', yang dipikul di bahu sebagai tanda bakti kepada Dewa Murugan. Kavadi yang paling ringkas ialah rangka kayu melengkung berhias bulu merak, kerana merak ialah tunggangan Dewa Murugan. Adat ini mengenang Idumban, yang menurut legenda memikul dua buah bukit yang digantung pada sebatang kayu kandar.",
		],
	},
	"kolam": {
		"group": "craft",
		"title": ["古拉姆", "Kolam", "Kolam"],
		"body": [
			"古拉姆（kolam）是画在门口地面上的图案，传统上是用手指捏着米粉，一点一点撒出来的。它迎接客人，也迎来好运；又因为是米做的，蚂蚁和小鸟也能分到一口吃的。它只留一天，第二天早晨扫掉，再重新画过。",
			"A kolam is a pattern drawn on the ground at the doorstep, traditionally with rice flour trickled between finger and thumb. It welcomes guests and good fortune, and because it is made of rice, it also feeds the ants and birds. It lasts a day; in the morning it is swept away and drawn afresh.",
			"Kolam ialah corak yang dilukis di atas tanah di muka pintu, yang secara tradisinya dibuat dengan menabur tepung beras dari celah jari. Kolam menyambut tetamu dan tuah, dan kerana dibuat daripada beras, semut dan burung turut mendapat rezeki. Kolam hanya bertahan sehari; esok paginya ia disapu dan dilukis semula.",
		],
	},
	# ───────────────────────── games, sports and dances ─────────────────────────
	"silat": {
		"group": "game",
		"title": ["马来武术", "Silat", "Silat"],
		"body": [
			"马来武术「希拉」（silat）是马来人的防身之术。低沉的马步、扫腿和掌击，入门时先学「花」（bunga）——缓慢优美、看来像舞蹈的套路，婚礼上常配着鼓和锣表演。藏在「花」里面的是「果」（buah），也就是真正克敌的招式。",
			"Silat is the Malay art of self-defence. Its low stances, sweeps and open-hand strikes are learned first as the bunga, 'flower': slow, graceful movements that look like a dance and are performed to drums and gong at weddings. Hidden inside the flower is the buah, 'fruit', the fighting application.",
			"Silat ialah seni mempertahankan diri orang Melayu. Kuda-kuda rendah, sapuan dan pukulan tangan terbuka dipelajari dahulu sebagai bunga, iaitu gerak lemah gemalai yang kelihatan seperti tarian dan dipersembahkan dengan iringan gendang dan gong di majlis perkahwinan. Di sebalik bunga itu tersembunyi buah, iaitu jurus tempur yang sebenar.",
		],
	},
	"sepak_raga": {
		"group": "game",
		"title": ["踢藤球", "Sepak Raga", "Sepak Raga"],
		"body": [
			"踢藤球（sepak raga）时，大家围成一圈，用脚、膝盖、肩膀和头把一个藤条编成的空心球顶在空中，就是不许用手。满剌加宫廷里也玩这个游戏：《马来纪年》就讲到一位王子被飞来的藤球碰落了头巾，结果闯下大祸。",
			"In sepak raga, players stand in a circle and keep a hollow ball of woven rattan in the air using feet, knees, shoulders and head, but never hands. The game was played at the Melaka court: the Malay Annals tell of a prince whose headcloth was knocked off by a stray ball, with grave consequences.",
			"Dalam sepak raga, pemain berdiri membulat dan menimang bola rotan yang berongga dengan kaki, lutut, bahu dan kepala, tetapi tidak sekali-kali dengan tangan. Permainan ini dimainkan di istana Melaka: Sejarah Melayu mengisahkan seorang putera raja yang destarnya jatuh terkena bola raga, lalu membawa akibat yang besar.",
		],
		"era": [
			"球网、场地和「藤球」（sepak takraw）这个名称，都是二十世纪才加上的。",
			"The net, the court and the name sepak takraw were added in the 20th century.",
			"Jaring, gelanggang dan nama sepak takraw hanya ditambah pada abad ke-20.",
		],
	},
	"congkak": {
		"group": "game",
		"title": ["播棋", "Congkak", "Congkak"],
		"body": [
			"播棋（congkak）的棋盘是船形的木板，上面有两排各七个小洞，两端各有一个大洞，叫作「家」。玩的人抓起一把贝壳或种子，沿着棋盘一洞一颗地撒下去，比谁先把自己的「家」填满。从非洲到菲律宾，都有这一类数子游戏。",
			"Congkak is played on a boat-shaped wooden board with two rows of seven small hollows and a larger 'house' at each end. Players scoop up shells or seeds and drop them one by one around the board, racing to fill their own house. It belongs to a family of counting games played from Africa to the Philippines.",
			"Congkak dimainkan di atas papan kayu berbentuk perahu yang mempunyai dua baris tujuh lubang kecil dan sebuah 'rumah' yang lebih besar di setiap hujung. Pemain meraup kulit siput atau biji-bijian lalu menjatuhkannya sebiji demi sebiji mengelilingi papan, berlumba mengisi rumah sendiri. Congkak tergolong dalam keluarga permainan membilang yang dimainkan dari Afrika hingga ke Filipina.",
		],
	},
	"gasing": {
		"group": "game",
		"title": ["陀螺", "Gasing", "Gasing"],
		"body": [
			"吉兰丹的陀螺（gasing）可不是小孩的玩具。大陀螺用硬木车成，外圈箍着金属，有好几公斤重；一个人用粗绳把它甩出去，另一个人用木铲把它铲起来，放到小柱子上——好的陀螺能转上一个多小时。",
			"A Kelantan gasing is no child's toy. The big spinning tops are turned from hardwood, rimmed with metal and weigh several kilograms; one man launches a top with a thick rope, and a second scoops it up on a wooden paddle and sets it on a post, where a good top can spin for more than an hour.",
			"Gasing Kelantan bukan mainan budak-budak. Gasing besar itu dilarik daripada kayu keras, dililit logam di tepinya dan beratnya beberapa kilogram; seorang melemparnya dengan tali yang tebal, seorang lagi mencedoknya dengan cokok kayu lalu meletakkannya di atas tiang kecil, dan gasing yang baik boleh berpusing lebih daripada sejam.",
		],
	},
	"wau": {
		"group": "game",
		"title": ["月亮风筝", "The Wau", "Wau"],
		"body": [
			"「瓦乌」（wau）是东海岸的大风筝，比放它的人还要高。竹骨架上糊着纸，纸上层层叠叠地剪贴出花卉和藤蔓图案；风筝头上横绑着一张弓，迎风就会嗡嗡作响。最有名的是月亮风筝（wau bulan），它的尾部形状像一弯新月。",
			"The wau is the great kite of the east coast, taller than the man who flies it. Its bamboo frame is covered with paper cut into layered flower and vine patterns, and a bow fixed across its head hums in the wind. The best known, the wau bulan, has a tail shaped like a crescent moon.",
			"Wau ialah layang-layang besar pantai timur, lebih tinggi daripada orang yang menerbangkannya. Rangka buluhnya disalut kertas yang ditebuk berlapis-lapis dengan corak bunga dan sulur, dan busur yang dipasang di kepalanya berdengung apabila ditiup angin. Yang paling terkenal ialah wau bulan, yang ekornya berbentuk bulan sabit.",
		],
	},
	"lion_dance": {
		"group": "game",
		"title": ["舞狮", "The Lion Dance", "Tarian Singa"],
		"body": [
			"一头狮子由两个人合舞：前面的人举狮头，让它眨眼睛、扇耳朵；后面的人弯着腰当后腿和尾巴。在大鼓、铜锣和钹声中，狮子巡行、抓痒、嬉戏，然后挺身「采青」——咬下高高挂起、系着红包的生菜，再把菜叶撒开，给主人家带来好运。",
			"Two dancers share one lion: the front works the head, blinking its eyes and flapping its ears, while the rear is the hind legs and tail. To a big drum, gong and cymbals the lion prowls, scratches and plays, then stretches up to 'pluck the green', a lettuce hung high with a red packet, and scatters the leaves for luck.",
			"Seekor singa ditarikan oleh dua orang: yang di depan menggerakkan kepala, mengerdipkan mata dan mengibaskan telinganya, manakala yang di belakang menjadi kaki belakang dan ekor. Diiringi gendang besar, gong dan simbal, singa itu merayau, menggaru dan bergurau, kemudian menjulang untuk 'memetik sayur', iaitu daun salad yang digantung tinggi bersama angpau, lalu menaburkan daunnya sebagai tanda tuah.",
		],
		"era": [
			"二十世纪后期，马来西亚的狮队把舞狮搬上了高桩，此后多次在世界大赛中夺冠。",
			"Malaysian troupes took the lion onto tall poles in the late 20th century and have won many world titles since.",
			"Kumpulan dari Malaysia membawa tarian singa ke atas tiang tinggi pada akhir abad ke-20 dan sejak itu banyak kali menjuarai pertandingan dunia.",
		],
	},
	"sumazau": {
		"group": "game",
		"title": ["苏玛绍舞", "Sumazau", "Sumazau"],
		"body": [
			"苏玛绍（sumazau）是卡达山杜顺族的舞蹈。男女相对排成两行，随着铜锣的节拍轻轻踮起脚跟，双臂在身旁摆动。一声信号，双臂抬起、向两边张开，舞者便像乘风滑翔的飞鸟一样移动，彼此始终不相碰，直到锣声把他们唤回原位。",
			"Sumazau is the dance of the Kadazan-Dusun. Men and women face each other in rows, heels lifting gently to the beat of the gongs, arms swinging at their sides. At a signal the arms rise and spread, and the dancers glide like birds riding the wind, never touching, until the gongs call them back.",
			"Sumazau ialah tarian masyarakat Kadazan-Dusun. Lelaki dan wanita berbaris berhadapan, tumit diangkat perlahan mengikut paluan gong, tangan dihayun di sisi. Apabila isyarat diberi, tangan diangkat dan didepangkan, lalu penari melayang seperti burung yang menunggang angin tanpa bersentuhan, sehingga gong memanggil mereka kembali.",
		],
	},
	"ngajat": {
		"group": "game",
		"title": ["雅吉舞", "Ngajat", "Ngajat"],
		"body": [
			"雅吉舞（ngajat）是伊班族的舞蹈。男舞者头戴羽冠，步伐缓慢而警觉，又忽然纵身一跃；据说舞步学的是林中的大鸟（burung ruai）和八哥。女舞者则在一旁踏着细碎流畅的舞步。在「舂臼舞」（ngajat lesong）里，舞者还要用牙齿咬起一个沉重的木制舂米臼。",
			"Ngajat is the dance of the Iban. A man in a feathered headdress moves in slow, watchful steps that suddenly break into leaps; the steps are said to come from the great argus and the hill myna of the forest. Gongs and a drum lead him. Women dance with small, flowing steps beside him. In ngajat lesong a dancer lifts a heavy wooden rice mortar with his teeth.",
			"Ngajat ialah tarian orang Iban. Penari lelaki yang bertopi bulu burung melangkah perlahan dan berwaspada, kemudian tiba-tiba melompat; langkahnya dikatakan meniru burung ruai dan burung tiong di rimba. Gong dan gendang mengiringinya. Penari wanita pula menari dengan langkah halus dan lembut di sisinya. Dalam ngajat lesong, penari mengangkat lesung kayu yang berat dengan giginya.",
		],
	},
	# ───────────────────────── wildlife ─────────────────────────
	"harimau": {
		"group": "wildlife",
		"title": ["马来亚虎", "The Malayan Tiger", "Harimau Malaya"],
		"body": [
			"马来亚虎只生活在马来半岛的森林里，马来西亚国徽上扶着盾牌的就是两只老虎。马欢在满剌加听说，有的老虎能化成人形，混在市集的人群里行走——马来人把这叫作「虎人」（harimau jadian）。今天野外的马来亚虎估计已不到150只。",
			"The Malayan tiger lives only in the forests of the Malay Peninsula, and two of them hold up the shield on Malaysia's coat of arms. Ma Huan heard in Melaka of tigers that could take human form and walk among people in the market, a belief Malays call harimau jadian. Fewer than 150 are thought to remain in the wild.",
			"Harimau Malaya hanya hidup di hutan Semenanjung Tanah Melayu, dan dua ekor daripadanya memegang perisai pada jata negara Malaysia. Di Melaka, Ma Huan mendengar cerita tentang harimau yang boleh menjelma menjadi manusia dan berjalan di tengah-tengah orang ramai di pasar, iaitu kepercayaan yang dipanggil harimau jadian. Kini dianggarkan kurang daripada 150 ekor yang masih tinggal di hutan.",
		],
	},
	"rusa": {
		"group": "wildlife",
		"title": ["水鹿", "The Sambar Deer", "Rusa Sambar"],
		"body": [
			"水鹿是马来西亚森林里体型最大的鹿，生性怕羞，黄昏才出来觅食，夜里到盐碱泉边舔盐。只有雄鹿长角，鹿角会脱落，再长出一副新的。水鹿是老虎的主要猎物之一，所以鹿群兴旺的地方，老虎才活得下去。",
			"The sambar is the largest deer of the Malaysian forest, a shy animal that feeds at dusk and comes to salt licks in the night. Only the stags carry antlers, and they shed them and grow a new pair. The sambar is one of the tiger's chief prey animals, so where deer thrive, tigers can too.",
			"Rusa sambar ialah rusa terbesar di hutan Malaysia, haiwan pemalu yang keluar makan pada waktu senja dan mengunjungi jenut pada waktu malam. Hanya rusa jantan yang bertanduk, dan tanduk itu gugur lalu tumbuh semula. Rusa sambar ialah antara mangsa utama harimau, maka di mana rusa membiak, di situlah harimau dapat hidup.",
		],
	},
	"kerbau": {
		"group": "wildlife",
		"title": ["水牛", "The Water Buffalo", "Kerbau"],
		"body": [
			"水牛的蹄子又宽又叉开，走在稻田的烂泥里不会陷下去，换了黄牛就寸步难行。它能把整个身子泡在水里，只露出鼻孔和牛角。森美兰州米南加保式屋子的屋顶两端高高翘起，样子就像一对水牛角。",
			"A water buffalo's wide, splayed hooves keep it from sinking in the mud of a paddy field, where an ox would flounder. It can stay almost under water with only its nostrils and horns showing. The roofs of Minangkabau houses in Negeri Sembilan sweep up at each end like a pair of buffalo horns.",
			"Kuku kerbau yang lebar dan terkangkang menghalangnya daripada terbenam di dalam lumpur sawah, tempat lembu akan terkial-kial. Kerbau boleh berendam hampir tenggelam, hanya lubang hidung dan tanduknya yang kelihatan. Bumbung rumah Minangkabau di Negeri Sembilan melentik di kedua-dua hujungnya seperti sepasang tanduk kerbau.",
		],
	},
	"enggang": {
		"group": "wildlife",
		"title": ["马来犀鸟", "The Rhinoceros Hornbill", "Burung Kenyalang"],
		"body": [
			"马来犀鸟是马来西亚的国鸟，巨大的喙上顶着一个向上翘起的橙红色盔突。筑巢时，雌鸟钻进树洞，用泥把洞口封起来，只留一道窄缝。接下来几个月，雄鸟天天把食物从缝里递给雌鸟和雏鸟；它们飞过时拍翅的声音，在林下老远就能听见。",
			"The rhinoceros hornbill, Malaysia's national bird, wears an upturned orange casque on its great bill. To nest, the female seals herself inside a tree hollow with a wall of mud, leaving only a slit. For months the male brings food to her and the chick through the gap, and their wingbeats can be heard from far below.",
			"Burung enggang badak atau kenyalang, burung kebangsaan Malaysia, mempunyai balung jingga yang melentik di atas paruhnya yang besar. Untuk bersarang, enggang betina mengurung diri di dalam lubang pokok dan menutup pintunya dengan lumpur, hanya meninggalkan celah sempit. Berbulan-bulan lamanya enggang jantan menyuapkan makanan kepada betina dan anaknya melalui celah itu, dan kepakan sayapnya kedengaran dari jauh di bawah.",
		],
	},
	"tapir": {
		"group": "wildlife",
		"title": ["马来貘", "The Malayan Tapir", "Tapir Malaya"],
		"body": [
			"马来貘看起来就像有半截身子浸过白漆：头尾是黑的，中间是白的。在幽暗的森林里，这身颜色打散了它的轮廓，趴着休息的貘常被当成一块石头。幼貘出生时是棕色的，身上有浅色的条纹和斑点，像个小西瓜，几个月后才慢慢褪去。",
			"The Malayan tapir looks as if it were dipped halfway in white paint: black at both ends, white in the middle. In the dark forest this breaks up its outline, so a resting tapir is mistaken for a rock. Calves are born brown with pale stripes and spots, like a watermelon, and lose them within months.",
			"Tapir Malaya kelihatan seolah-olah separuh badannya dicelup cat putih: hitam di depan dan di belakang, putih di tengah. Di dalam hutan yang gelap, warna ini mengaburkan bentuk badannya sehingga tapir yang berbaring disangka batu. Anaknya lahir berwarna perang dengan belang dan tompok pucat seperti buah tembikai, yang hilang dalam beberapa bulan.",
		],
	},
	"rafflesia": {
		"group": "wildlife",
		"title": ["大王花", "Rafflesia", "Bunga Pakma"],
		"body": [
			"大王花（莱佛士花）是一种没有叶、没有茎、也没有自己的根的植物。它寄生在一种森林藤蔓的体内，直到一个像褐色包菜的花苞钻出来，胀大好几个月，才开出世界上最大的花之一。花朵散发腐肉般的气味来吸引苍蝇，开不到一个星期就凋谢了。",
			"Rafflesia is a plant with no leaves, no stem and no roots of its own. It lives hidden inside a jungle vine until a bud like a brown cabbage pushes out, swells for months and opens into one of the largest flowers on earth. The bloom smells of rotting meat to attract flies, and lasts less than a week.",
			"Rafflesia, atau bunga pakma, ialah tumbuhan yang tidak berdaun, tidak berbatang dan tidak mempunyai akar sendiri. Ia hidup tersembunyi di dalam sejenis pokok menjalar hutan sehingga kudup seperti kubis perang tersembul keluar, membesar berbulan-bulan, lalu kembang menjadi antara bunga terbesar di dunia. Bunganya berbau seperti daging busuk untuk memikat lalat, dan layu dalam masa kurang seminggu.",
		],
	},
	"kelip": {
		"group": "wildlife",
		"title": ["萤火虫", "Fireflies", "Kelip-Kelip"],
		"body": [
			"在马来西亚的几条河边，天黑以后，成千上万只萤火虫聚在水边的海桑树（berembang）上，整齐地一同闪、一同灭，整棵树就像一盏忽明忽暗的灯。它们其实是小小的甲虫，闪光是雄虫在呼唤伴侣。雪兰莪河畔的甘榜关丹，就以萤火虫闻名。",
			"Along a few Malaysian rivers, thousands of fireflies gather after dark on berembang trees at the water's edge and flash together in time, on and off, so that each tree blinks like one lamp. They are tiny beetles, and the flashing is the males calling for mates. Kampung Kuantan on the Selangor River is famous for them.",
			"Di tebing beberapa batang sungai di Malaysia, beribu-ribu ekor kelip-kelip berkumpul selepas gelap di pokok berembang dan berkelip serentak, menyala dan padam bersama-sama, sehingga setiap pokok berkerdip seperti sebuah pelita. Kelip-kelip sebenarnya kumbang kecil, dan kerdipan itu ialah cara si jantan memanggil pasangan. Kampung Kuantan di tepi Sungai Selangor terkenal kerananya.",
		],
	},
	"penyu": {
		"group": "wildlife",
		"title": ["海龟", "Sea Turtles", "Penyu"],
		"body": [
			"母海龟会在夜里回到自己当年出生的那段海岸，用鳍状肢挖一个坑，产下一百颗左右的蛋。沙子的温度决定小海龟的性别：巢越暖，孵出的雌龟越多。马六甲的沙滩，是马来半岛上玳瑁（鹰嘴海龟）最重要的产卵地。",
			"A sea turtle comes ashore at night on the same stretch of coast where she herself hatched, digs a pit with her flippers and lays about a hundred eggs. The warmth of the sand decides the hatchlings' sex: warmer nests give more females. Melaka's beaches are the peninsula's most important nesting ground for the hawksbill turtle.",
			"Penyu betina naik ke darat pada waktu malam di pantai tempat ia sendiri menetas dahulu, menggali lubang dengan siripnya dan bertelur kira-kira seratus biji. Kepanasan pasir menentukan jantina anak penyu: sarang yang lebih panas menghasilkan lebih banyak betina. Pantai Melaka ialah tempat bertelur terpenting bagi penyu karah di Semenanjung.",
		],
	},
	"bekantan": {
		"group": "wildlife",
		"title": ["长鼻猴", "The Proboscis Monkey", "Monyet Belanda"],
		"body": [
			"长鼻猴只生活在婆罗洲岛上的红树林和河岸森林里。雄猴那条又长又垂的大鼻子，能让它的叫声更响亮；雌雄都挺着大肚子，方便消化树叶。它们的脚趾间有部分蹼，是游泳好手，整群猴子会从树枝上纵身跳进河里游到对岸。",
			"The proboscis monkey lives only on the island of Borneo, in mangroves and riverside forest. The male's long, drooping nose makes his honking call louder, and both sexes have big pot bellies for digesting leaves. Partly webbed feet make them strong swimmers, and whole troops leap from the branches into the river to cross it.",
			"Monyet belanda atau bekantan hanya hidup di pulau Borneo, di hutan bakau dan hutan tepi sungai. Hidung jantan yang panjang dan labuh menguatkan bunyi panggilannya, dan jantan serta betina sama-sama berperut buncit untuk mencernakan daun. Kakinya yang separa berselaput menjadikannya perenang yang cekap, dan sekawan bekantan sanggup terjun dari dahan ke sungai untuk menyeberang.",
		],
	},
	"orangutan": {
		"group": "wildlife",
		"title": ["人猿", "The Orang-Utan", "Orang Utan"],
		"body": [
			"人猿（orangutan）的名字来自马来语「orang hutan」，意思是「森林里的人」。在马来西亚，只有婆罗洲才有野生的人猿。每到傍晚，人猿都会在高高的树上折弯树枝，搭一个新的睡窝；母亲会把孩子带在身边七八年，教它在几百种植物中分辨哪些能吃。",
			"Orang-utan comes from the Malay words orang hutan, 'person of the forest'. In Malaysia they live wild only in Borneo. Each evening an orang-utan bends branches into a fresh sleeping nest high in the trees, and a mother keeps her young one with her for seven or eight years, teaching it which of hundreds of plants are good to eat.",
			"Nama orang utan berasal daripada perkataan Melayu orang hutan. Di Malaysia, orang utan liar hanya terdapat di Borneo. Setiap petang, orang utan melentur dahan untuk membuat sarang tidur yang baharu tinggi di atas pokok, dan si ibu menjaga anaknya selama tujuh atau lapan tahun sambil mengajarnya mengenal tumbuhan yang boleh dimakan daripada ratusan jenis.",
		],
	},
	"durian_tree": {
		"group": "wildlife",
		"title": ["榴梿树", "The Durian Tree", "Pokok Durian"],
		"body": [
			"一棵榴梿树可以长得比十层楼还高，往往要等上十年甚至更久才第一次结果。它淡色的花只在夜里开放，主要靠吸食花蜜的蝙蝠传粉，所以好几里外一个住满蝙蝠的山洞，就能决定一个甘榜有没有榴梿吃。到了榴梿季节，谁也不敢在树下打盹。",
			"A durian tree can stand taller than a ten-storey building and may wait ten years or more before its first fruit. Its pale flowers open only at night and are pollinated mainly by nectar-drinking bats, so a cave full of bats miles away can decide whether a kampung has durians. No one naps under the tree in season.",
			"Pokok durian boleh menjulang lebih tinggi daripada bangunan sepuluh tingkat dan mungkin menunggu sepuluh tahun atau lebih sebelum berbuah buat kali pertama. Bunganya yang pucat hanya kembang pada waktu malam dan didebungakan terutamanya oleh kelawar pemakan madu bunga, maka sebuah gua kelawar yang jauhnya berbatu-batu boleh menentukan sama ada sesebuah kampung berdurian. Pada musimnya, tiada siapa berani terlelap di bawah pokok itu.",
		],
	},
}

static func has(id: String) -> bool:
	return CARDS.has(id)

static func title(id: String, lang: int) -> String:
	return _text(id, "title", lang)

static func body(id: String, lang: int) -> String:
	return _text(id, "body", lang)

## A one-line note on where the game bends history; "" when the card has none.
static func era(id: String, lang: int) -> String:
	return _text(id, "era", lang)

static func group(id: String) -> String:
	if not CARDS.has(id):
		return ""
	return (CARDS[id] as Dictionary).get("group", "")

## Card ids of a group, in display order (the order they are written above).
static func ids(group_name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in CARDS:
		if (CARDS[id] as Dictionary).get("group", "") == group_name:
			out.append(id)
	return out

static func _text(id: String, field: String, lang: int) -> String:
	if not CARDS.has(id):
		return ""
	var card: Dictionary = CARDS[id]
	if not card.has(field):
		return ""
	var arr: Array = card[field]
	if arr.is_empty():
		return ""
	return str(arr[clampi(lang, 0, arr.size() - 1)])
