class_name SaysFest
extends RefCounted
## What people say round the feasts of the calendar (Says chooses; this is only the words).
##
## For every feast of Festival.CAL four small sets:  f_<id>_eve    its own people on the afternoon and evening before
##                                                    f_<id>_day    its own people on the day
##                                                    f_<id>_guest  neighbours of the other communities on the day
##                                                    f_<id>_after  its own people on the morning after
## (a feast of the whole kampung has no guests). Below them the plain sets a new feast falls back on, what somebody
## says of their own part in a scene (part_*), and the greeting of the day (GREET) that takes the place of the
## everyday one, from hosts and from guests alike.
##
## Every line is [中文, English, Bahasa Melayu] and short enough for two lines of the bubble. Small talk only:
## preparing, visiting, eating, looking on, tidying up. Nothing here quotes scripture, imitates a prayer or a rite,
## or makes fun of anybody's observance; the days of remembrance (Qingming, the walk of Thaipusam, Theemithi, the
## Hungry Ghost month) are spoken of quietly. For a native reader of each community to go over, like talk.gd.
##
## These are the plain lines. WHY a thing is done is told in the small conversations of SaysWhy.

## The greeting of the day, in the tongue of those whose feast it is, whatever language the game is in.
const GREET := {
	"raya": ["Selamat Hari Raya!", "Selamat Hari Raya!", "Selamat Hari Raya!"],
	"haji": ["Selamat Hari Raya Haji!", "Selamat Hari Raya Haji!", "Selamat Hari Raya Haji!"],
	"cny": ["恭喜发财！", "Keong hee huat chai!", "Keong hee huat chai!"],
	"ponggal": ["Pongalo Pongal!", "Pongalo Pongal!", "Pongalo Pongal!"],
	"deepavali": ["Deepavali Nalvazhthukkal!", "Deepavali Nalvazhthukkal!", "Deepavali Nalvazhthukkal!"],
	"kaamatan": ["Kotobian Tadau Kaamatan!", "Kotobian Tadau Kaamatan!", "Kotobian Tadau Kaamatan!"],
	"gawai": ["Gayu guru, gerai nyamai!", "Gayu guru, gerai nyamai!", "Gayu guru, gerai nyamai!"],
	"sultan": ["Daulat Tuanku!", "Daulat Tuanku!", "Daulat Tuanku!"],
}

const LINES := {
	# ---------- Hari Raya Aidilfitri ----------
	"f_raya_eve": [
		["编粽叶饭，手指都酸了。", "My fingers ache from weaving ketupat.", "Lenguh jari menganyam ketupat."],
		["今晚把油灯都点上。", "Every lamp gets lit tonight.", "Malam ni semua pelita dipasang."],
		["新衣裳缝好了，明天穿。", "My new clothes are sewn for tomorrow.", "Baju baru dah siap dijahit."],
		["仁当要慢火煮一整夜。", "The rendang simmers all night.", "Rendang direnih semalaman."],
	],
	"f_raya_day": [
		["开斋节快乐，多多包涵！", "Selamat Hari Raya! Forgive me my faults.", "Selamat Hari Raya, maaf zahir dan batin!"],
		["来来来，上屋吃饭！", "Come up, come up and eat!", "Mari naik, makan dulu!"],
		["这是我吃的第五家了。", "This is the fifth house I've eaten at.", "Ini rumah kelima saya makan."],
		["仁当再添一勺？", "Another spoon of rendang?", "Tambah rendang sesudu lagi?"],
		["孩子们排着队给长辈请安。", "The children line up to greet their elders.", "Budak-budak beratur bersalam."],
	],
	"f_raya_guest": [
		["开斋节快乐！糕点真香。", "Selamat Hari Raya! Your kuih smells lovely.", "Selamat Hari Raya! Wangi kuih kamu."],
		["家家开门请客，真热闹。", "Every door is open today. How merry!", "Semua rumah terbuka. Meriah!"],
		["我带了些水果来拜访。", "I've brought some fruit for the house.", "Saya bawa buah sikit untuk tuan rumah."],
	],
	"f_raya_after": [
		["糕点还剩半罐，来吃。", "Half a jar of kuih left. Come and help.", "Kuih tinggal setengah balang. Mari."],
		["昨天笑得脸都酸了。", "My face still aches from smiling.", "Lenguh pipi senyum semalam."],
		["油灯收起来，明年再点。", "The lamps are put away till next year.", "Pelita disimpan sampai tahun depan."],
	],
	# ---------- Hari Raya Haji ----------
	"f_haji_eve": [
		["明天分肉，篮子备好了。", "Meat is shared out tomorrow. Baskets ready.", "Esok daging diagih. Bakul dah sedia."],
		["明早要早起。", "An early start tomorrow.", "Esok kena bangun awal."],
	],
	"f_haji_day": [
		["每一家都有一份。", "There's a share for every house.", "Setiap rumah dapat bahagian."],
		["这一份送去给邻居。", "This share goes to the neighbours.", "Bahagian ini untuk jiran."],
		["哈芝节快乐！", "Selamat Hari Raya Haji!", "Selamat Hari Raya Haji!"],
		["今晚有热汤喝了。", "Hot soup on the fire tonight.", "Malam ni ada sup panas."],
	],
	"f_haji_guest": [
		["来道个喜，祝你们佳节平安。", "We came to wish you a blessed feast.", "Kami datang mengucap selamat hari raya."],
		["你们天没亮就忙开了。", "You were all up before the sun.", "Awal benar kamu semua bangun."],
		["分得真公道。", "A fair hand at the sharing, I see.", "Adil sungguh pembahagiannya."],
	],
	"f_haji_after": [
		["锅还没凉呢。", "The pot is still warm.", "Periuk masih suam."],
		["有分有享，日子才甜。", "What is shared tastes sweeter.", "Yang dikongsi lebih manis rasanya."],
	],
	# ---------- Maulidur Rasul ----------
	"f_maulid_eve": [
		["手鼓的皮要绷紧些。", "The kompang skins want tightening.", "Kulit kompang kena tegangkan."],
		["明晚提着灯游村。", "We walk with lanterns tomorrow night.", "Esok malam berarak bawa tanglung."],
	],
	"f_maulid_day": [
		["今晚打着手鼓游村。", "We walk with the kompang tonight.", "Malam ni berarak dengan kompang."],
		["旗子举高一点！", "Hold the banner higher!", "Tinggikan panji tu!"],
		["鼓点要齐，别抢拍。", "Keep together. Don't rush the beat.", "Biar sama rentak, jangan gopoh."],
		["孩子们提灯走在前头。", "The children go in front with lanterns.", "Budak-budak di depan bawa tanglung."],
	],
	"f_maulid_guest": [
		["鼓声一响，脚就想跟着走。", "When the drums start, my feet follow.", "Bunyi kompang, kaki pun nak ikut."],
		["一长串灯笼，真好看。", "What a fine line of lanterns.", "Cantik barisan tanglung tu."],
		["我们站路边，看你们走过。", "We'll stand aside and watch you pass.", "Kami ke tepi, tengok kamu lalu."],
	],
	"f_maulid_after": [
		["手掌还麻着，昨晚打太久。", "My palms still tingle from the drum.", "Tapak tangan masih kebas."],
		["旗子卷好，收进屋里。", "The banners are rolled and put away.", "Panji digulung dan disimpan."],
	],
	# ---------- Chinese New Year ----------
	"f_cny_eve": [
		["今晚团圆饭，一个都不能少。", "Reunion dinner tonight. Nobody's missing.", "Malam ni makan besar. Semua ada."],
		["门上的红纸贴歪了没有？", "Is the red paper straight on the door?", "Kertas merah di pintu tu senget tak?"],
		["屋子扫干净，好迎新年。", "Sweep the house clean for the new year.", "Sapu rumah bersih, sambut tahun baru."],
		["今晚守岁，谁也别早睡。", "We sit up tonight to see the year in.", "Malam ni berjaga sambut tahun baru."],
	],
	"f_cny_day": [
		["恭喜发财！", "Keong hee huat chai!", "Keong hee huat chai!"],
		["给阿公阿婆拜年了吗？", "Have you greeted Ah Kong and Ah Ma?", "Dah ucap selamat pada Ah Kong, Ah Ma?"],
		["红包拿好，别弄丢。", "Hold on to that red packet.", "Pegang elok-elok angpau tu."],
		["舞狮来了，快让路！", "The lions are coming. Make way!", "Singa datang, beri laluan!"],
	],
	"f_cny_guest": [
		["新年好！我们来拜年了。", "A good new year! We've come to call.", "Selamat tahun baru! Kami datang ziarah."],
		["鞭炮吓了我一跳，哈哈！", "Those crackers made me jump!", "Terkejut saya dengan mercun tu!"],
		["舞狮跳得真高。", "How high those lions leap!", "Tinggi sungguh singa tu melompat!"],
		["谢谢你们的柑，真甜。", "Thank you for the oranges. So sweet.", "Terima kasih limaunya. Manis."],
	],
	"f_cny_after": [
		["满地红纸屑，慢慢扫。", "Red paper everywhere. Sweep it slowly.", "Kertas merah bersepah. Sapu perlahan."],
		["年糕还多，吃到元宵。", "Nian gao enough to last till Chap Goh Mei.", "Kuih bakul cukup sampai Chap Goh Mei."],
	],
	# ---------- Chap Goh Mei ----------
	"f_chapgoh_eve": [
		["明晚去水边抛柑。", "Tomorrow we toss oranges by the water.", "Esok malam melontar limau di tepi air."],
		["灯笼糊好了吗？", "Is your lantern pasted yet?", "Tanglung dah siap ditampal?"],
	],
	"f_chapgoh_day": [
		["抛个好柑，求个好姻缘。", "A good orange for a good match.", "Limau elok, jodoh pun elok."],
		["别偷看人家抛柑啦。", "Stop peeking at who's tossing!", "Jangan mengintai orang melontar limau!"],
		["年过完了，明天开工。", "The new year ends tonight. Work tomorrow.", "Malam ni habis tahun baru. Esok kerja."],
		["灯笼提稳，小心烛火。", "Hold the lantern steady. Mind the flame.", "Pegang tanglung elok-elok, jaga api."],
	],
	"f_chapgoh_guest": [
		["水面上漂着好多柑。", "Look at all the oranges on the water!", "Banyaknya limau terapung di air!"],
		["谁的柑漂得最远？", "Whose orange floats the farthest?", "Limau siapa hanyut paling jauh?"],
		["孩子们的灯笼真亮。", "The children's lanterns are so bright.", "Terang sungguh tanglung budak-budak."],
	],
	"f_chapgoh_after": [
		["昨晚的柑，不知谁捞走了。", "I wonder who fished out those oranges.", "Entah siapa kutip limau malam tadi."],
		["灯笼挂回屋檐下。", "The lanterns go back under the eaves.", "Tanglung digantung semula di cucur atap."],
	],
	# ---------- Qingming (quietly) ----------
	"f_qingming_eve": [
		["明天一早去扫墓。", "We sweep the graves at first light.", "Esok awal pagi kami bersihkan kubur."],
		["茶和柑都备好了。", "The tea and oranges are ready.", "Teh dan limau sudah sedia."],
	],
	"f_qingming_day": [
		["给阿公的墓拔了草。", "We weeded Grandfather's grave.", "Kami cabut rumput di kubur datuk."],
		["一家人都到齐了。", "The whole family came.", "Seisi keluarga datang."],
		["记着先人，心里踏实。", "It is good to remember them.", "Elok mengenang mereka yang dahulu."],
		["回家吧，路上慢慢走。", "Let us go home. Slowly now.", "Mari pulang. Perlahan-lahan."],
	],
	"f_qingming_guest": [
		["今天他们扫墓，别去打扰。", "They tend their graves today. Let them be.", "Hari ini mereka ke kubur. Biarlah."],
		["这家人很念旧。", "A family that remembers its elders.", "Keluarga yang mengenang orang tua."],
		["我们说话轻一点。", "We'll keep our voices low.", "Kita cakap perlahan sedikit."],
	],
	"f_qingming_after": [
		["墓地干干净净，心也安了。", "The graves are neat. My heart is easy.", "Kubur sudah kemas. Hati pun lapang."],
		["明年再去。", "We will go again next year.", "Tahun depan kita pergi lagi."],
	],
	# ---------- Duanwu ----------
	"f_duanwu_eve": [
		["粽子包了一大锅。", "A whole pot of dumplings is wrapped.", "Seperiuk besar kuih chang dah dibalut."],
		["明天划龙舟，手臂先歇歇。", "Dragon boats tomorrow. Rest your arms.", "Esok lumba perahu naga. Rehatkan lengan."],
	],
	"f_duanwu_day": [
		["听鼓声，一起划！", "Pull with the drum, all together!", "Ikut gendang, dayung serentak!"],
		["我们的船一定赢。", "Our boat will win, you'll see.", "Perahu kita mesti menang."],
		["粽子趁热吃。", "Eat the dumplings while they're hot.", "Makan kuih chang selagi panas."],
		["端午安康！", "A peaceful Duanwu to you!", "Selamat menyambut Duanwu!"],
		["划得满头大汗，痛快！", "Soaked with sweat, and happy!", "Basah berpeluh, tapi puas!"],
	],
	"f_duanwu_guest": [
		["龙舟划得像飞一样。", "Those boats fairly fly.", "Laju sungguh perahu naga tu."],
		["加油！快到岸了！", "Pull! Nearly there!", "Dayung! Dah nak sampai!"],
		["鼓手的手臂真有劲。", "That drummer has arms like a smith.", "Kuat betul lengan pemukul gendang tu."],
	],
	"f_duanwu_after": [
		["手臂酸得抬不起来。", "I can hardly lift my arms today.", "Lengan lenguh, tak terangkat."],
		["龙舟抬上岸晾着。", "The boats are up on the bank to dry.", "Perahu naga dinaikkan ke tebing."],
	],
	# ---------- Hungry Ghost month (quietly) ----------
	"f_ghost_eve": [
		["明晚有布袋戏。", "Puppets on the stage tomorrow night.", "Esok malam ada wayang boneka."],
		["香烛都买齐了。", "The joss sticks and candles are bought.", "Colok dan lilin dah dibeli."],
	],
	"f_ghost_day": [
		["天黑了，孩子别乱跑。", "It's dark. Children, stay close.", "Dah gelap. Budak-budak jangan merayau."],
		["今晚的戏，演给大家看。", "Tonight's play is for everyone.", "Wayang malam ni untuk semua."],
		["门前的香点上了。", "The joss is lit before the door.", "Colok dah dinyalakan di depan pintu."],
		["一张一张放，慢慢来。", "One sheet at a time. No hurry.", "Sehelai demi sehelai, jangan gopoh."],
		["孩子站后面一点，火热。", "Stand back a little, child. It's hot.", "Undur sikit, nak. Api panas."],
	],
	"f_ghost_guest": [
		["布袋戏的小人儿真灵活。", "How nimble those little puppets are.", "Lincah sungguh boneka kecil tu."],
		["今晚安安静静地看。", "We'll watch quietly tonight.", "Malam ni kita tengok diam-diam."],
		["小人儿那一摔，真好笑。", "How that little puppet tumbled!", "Lucunya boneka tu jatuh!"],
	],
	"f_ghost_after": [
		["纸灰扫干净了。", "The ashes are swept away.", "Abu kertas dah disapu."],
		["戏台拆了，明年再搭。", "The little stage comes down till next year.", "Pentas kecil dibuka sampai tahun depan."],
	],
	# ---------- Mid-Autumn ----------
	"f_autumn_eve": [
		["月饼做好了，明晚吃。", "The mooncakes are made for tomorrow.", "Kuih bulan dah siap untuk esok."],
		["给孩子糊了个兔子灯。", "I made the little one a rabbit lantern.", "Saya buatkan si kecil tanglung arnab."],
	],
	"f_autumn_day": [
		["今晚的月亮最圆。", "The moon is at its roundest tonight.", "Bulan paling bulat malam ni."],
		["月饼切开，一人一块。", "Cut the mooncake. A piece for each.", "Potong kuih bulan, seorang sepotong."],
		["提灯笼去啦！", "Off we go with the lanterns!", "Jom berarak bawa tanglung!"],
		["喝口茶，看看月亮。", "A sip of tea and a look at the moon.", "Hirup teh sambil pandang bulan."],
	],
	"f_autumn_guest": [
		["月饼真甜，谢谢。", "The mooncake is lovely. Thank you.", "Sedap kuih bulan ni. Terima kasih."],
		["灯笼像一条小河。", "The lanterns go by like a little river.", "Tanglung beriring macam anak sungai."],
		["月亮也出来凑热闹。", "Even the moon has come out to watch.", "Bulan pun keluar menonton."],
	],
	"f_autumn_after": [
		["灯笼收好，蜡烛头留着。", "Lanterns away. Keep the candle ends.", "Simpan tanglung dan puntung lilin."],
		["月饼还剩一块，谁要？", "One mooncake left. Who wants it?", "Tinggal sebiji kuih bulan. Siapa nak?"],
	],
	# ---------- Winter Solstice ----------
	"f_solstice_eve": [
		["糯米粉磨好了。", "The rice flour is ground.", "Tepung pulut dah dikisar."],
		["明天搓汤圆，都来帮手。", "We roll tangyuan tomorrow. Come and help.", "Esok menggentel tangyuan. Mari tolong."],
	],
	"f_solstice_day": [
		["汤圆要搓得圆圆的。", "Roll them nice and round.", "Gentel biar bulat-bulat."],
		["红的白的，各吃一颗。", "One red and one white for everybody.", "Satu merah satu putih untuk semua."],
		["你搓的那颗像石头！", "Yours looks like a pebble!", "Yang kamu gentel tu macam batu!"],
	],
	"f_solstice_guest": [
		["我也来搓一颗试试。", "Let me try rolling one.", "Biar saya cuba gentel sebiji."],
		["甜汤暖到心里去。", "That sweet soup warms right through.", "Kuah manis ni menghangatkan badan."],
		["谢谢你们请我们吃。", "Thank you for sharing with us.", "Terima kasih menjamu kami."],
	],
	"f_solstice_after": [
		["昨晚吃了八颗，太饱了。", "Eight tangyuan last night. Too many!", "Lapan biji tangyuan malam tadi. Kenyang!"],
		["竹筛洗好，晒起来了。", "The trays are washed and out to dry.", "Dulang dah dibasuh dan dijemur."],
	],
	# ---------- Ponggal ----------
	"f_ponggal_eve": [
		["米粉图要画到门口。", "The kolam goes right up to the door.", "Kolam dilukis sampai ke muka pintu."],
		["新锅备好了，明早用。", "The new pot is ready for the morning.", "Periuk baru dah sedia untuk esok pagi."],
		["明早看奶饭溢出来。", "Tomorrow we watch the pot boil over.", "Esok kita tengok periuk melimpah."],
	],
	"f_ponggal_day": [
		["Pongalo Pongal！溢出来了！", "Pongalo Pongal! It's boiling over!", "Pongalo Pongal! Dah melimpah!"],
		["溢得越多，年头越好。", "The more it spills, the better the year.", "Makin melimpah, makin murah rezeki."],
		["甜米饭，人人有份。", "Sweet rice for everyone.", "Nasi manis untuk semua."],
		["火要旺，奶才滚得快。", "Keep the fire high and the milk will rise.", "Api biar marak, cepat susu naik."],
	],
	"f_ponggal_guest": [
		["锅一溢，大家都拍手！", "The pot spilled and everybody clapped!", "Periuk melimpah, semua bertepuk!"],
		["门口的图案真精细。", "What fine patterns at your door.", "Halus sungguh corak di pintu kamu."],
		["甜米饭真香，谢谢。", "The sweet rice smells lovely. Thank you.", "Wangi nasi manis ni. Terima kasih."],
	],
	"f_ponggal_after": [
		["锅刷干净，收起来了。", "The pot is scrubbed and put away.", "Periuk dah digosok dan disimpan."],
		["米粉图，让雨慢慢冲走吧。", "Let the rain take the kolam in its own time.", "Biar hujan basuh kolam perlahan-lahan."],
	],
	# ---------- Thaipusam (quietly) ----------
	"f_thaipusam_eve": [
		["家家门前的灯都点上了。", "The lamps are lit at every door.", "Pelita dinyalakan di setiap pintu."],
		["明早天不亮就出发。", "We set out before first light.", "Esok kita bertolak sebelum subuh."],
		["牛奶罐擦得发亮。", "The milk pots are polished bright.", "Belanga susu digilap berkilat."],
	],
	"f_thaipusam_day": [
		["一步一步，慢慢走。", "One step at a time. No hurry.", "Selangkah demi selangkah. Perlahan."],
		["给走路的人让让道。", "Make way for those who walk.", "Beri laluan kepada yang berjalan."],
		["庙前摔了好多椰子。", "So many coconuts broken before the temple.", "Banyak kelapa dipecahkan di depan kuil."],
		["鼓声一路送到庙前。", "The drums go with us all the way.", "Gendang mengiringi sampai ke kuil."],
		["走完了，心里很平静。", "The walk is done. I feel at peace.", "Selesai berjalan. Hati tenang."],
	],
	"f_thaipusam_guest": [
		["他们走得真稳。", "How steadily they walk.", "Tekun sungguh mereka berjalan."],
		["我给他们送点水去。", "I'll take them some water.", "Saya hantar air untuk mereka."],
		["我们站边上，别挡路。", "Let's stand back and leave the road clear.", "Kita ke tepi, jangan halang jalan."],
	],
	"f_thaipusam_after": [
		["脚还酸，心里却轻快。", "Sore feet and a light heart.", "Kaki lenguh, hati lapang."],
		["椰子壳扫成一堆了。", "The coconut shells are swept into a heap.", "Tempurung kelapa dah disapu selonggok."],
	],
	# ---------- Theemithi (quietly) ----------
	"f_theemithi_eve": [
		["柴火已经堆好了。", "The wood is stacked for the fire.", "Kayu api dah disusun."],
		["明天下午，早点去庙前。", "Come early to the temple tomorrow.", "Esok petang, datang awal ke kuil."],
	],
	"f_theemithi_day": [
		["炭火烧得通红。", "The embers are glowing red.", "Bara dah merah menyala."],
		["别靠太近，很烫。", "Not too close. It is very hot.", "Jangan dekat sangat. Panas."],
		["鼓声一停，大家都屏住气。", "The drums stop. We hold our breath.", "Bila gendang berhenti, semua menahan nafas."],
		["走过去了，稳稳的。", "Across, and as steady as you like.", "Dah lepas. Tenang sahaja."],
	],
	"f_theemithi_guest": [
		["我光是看，手心都出汗。", "My hands sweat just watching.", "Tengok pun tangan saya berpeluh."],
		["好大的胆量。", "That takes a brave heart.", "Besar sungguh hati mereka."],
		["我们安静地看。", "We'll watch quietly.", "Kita tengok diam-diam."],
	],
	"f_theemithi_after": [
		["炭灰凉了，扫干净了。", "The ashes are cold and swept.", "Abu dah sejuk dan disapu."],
		["昨晚睡得特别沉。", "I slept deep last night.", "Lena sungguh tidur malam tadi."],
	],
	# ---------- Deepavali ----------
	"f_deepavali_eve": [
		["油灯摆成一排，真好看。", "A row of lamps. How pretty.", "Sebaris pelita. Cantik."],
		["米粉图画到半夜也甘愿。", "I'd draw kolam till midnight, gladly.", "Lukis kolam sampai tengah malam pun rela."],
		["甜点做了三大盘。", "Three trays of sweets are made.", "Tiga dulang manisan dah siap."],
	],
	"f_deepavali_day": [
		["Deepavali Nalvazhthukkal！", "Deepavali Nalvazhthukkal!", "Deepavali Nalvazhthukkal!"],
		["来，尝尝我做的甜点。", "Come, try the sweets I made.", "Mari rasa manisan buatan saya."],
		["灯一亮，黑暗就走了。", "Light a lamp and the dark goes.", "Nyalakan pelita, gelap pun pergi."],
		["棍子舞，跟上拍子！", "Kolattam! Keep up with the beat!", "Kolattam! Ikut rentak!"],
		["姆鲁古脆脆的，再来一个。", "The murukku is crisp. Have another.", "Muruku rangup. Ambil lagi."],
	],
	"f_deepavali_guest": [
		["屠妖节快乐！灯真多。", "Happy Deepavali! So many lamps!", "Selamat Deepavali! Banyaknya pelita!"],
		["姆鲁古好脆，停不了口。", "I can't stop eating this murukku.", "Muruku ni rangup, tak boleh berhenti."],
		["你们的棍子舞真齐。", "Your stick dance is so neat.", "Kemas sungguh tarian kolattam kamu."],
		["门口的图案，我不敢踩。", "I dare not step on that kolam.", "Tak berani saya pijak kolam tu."],
	],
	"f_deepavali_after": [
		["油灯收进篮子里了。", "The lamps go back in the basket.", "Pelita disimpan dalam bakul."],
		["甜点还有，带些回去。", "There are sweets left. Take some home.", "Manisan masih ada. Bawa balik sikit."],
	],
	# ---------- Kaamatan ----------
	"f_kaamatan_eve": [
		["锣擦亮了，明天敲。", "The gongs are polished for tomorrow.", "Gong dah digilap untuk esok."],
		["新米留着，明天煮。", "The new rice is kept for tomorrow.", "Beras baru disimpan untuk esok."],
		["米酒缸开封了。", "The lihing jar is opened.", "Tempayan lihing dah dibuka."],
	],
	"f_kaamatan_day": [
		["Kotobian Tadau Kaamatan！", "Kotobian Tadau Kaamatan!", "Kotobian Tadau Kaamatan!"],
		["锣声一响，就跳苏玛绍。", "When the gongs sound, we dance sumazau.", "Gong berbunyi, kita menari sumazau."],
		["手臂张开，像鸟儿飞。", "Arms out, like a bird on the wind.", "Depakan tangan, macam burung terbang."],
		["听，又醒了一面锣！", "Listen, there's another gong awake!", "Dengar, sebuah gong lagi dah bangun!"],
		["今年的谷子，粒粒饱满。", "Every grain is full this year.", "Padi tahun ini berisi semuanya."],
		["Aramaiti！大家一起来！", "Aramaiti! Everyone, all together!", "Aramaiti! Mari ramai-ramai!"],
	],
	"f_kaamatan_guest": [
		["锣声真好听。", "How sweet those gongs sound.", "Merdu sungguh bunyi gong."],
		["教我跳苏玛绍好吗？", "Will you teach me the sumazau?", "Boleh ajar saya menari sumazau?"],
		["丰收了，替你们高兴。", "A good harvest. I'm glad for you.", "Tuaian menjadi. Saya tumpang gembira."],
	],
	"f_kaamatan_after": [
		["锣挂回墙上了。", "The gongs hang on the wall again.", "Gong digantung semula di dinding."],
		["昨晚的火，还有一点余温。", "Last night's fire is still a little warm.", "Unggun api malam tadi masih hangat sikit."],
	],
	# ---------- Gawai Dayak ----------
	"f_gawai_eve": [
		["长廊的席子铺好了。", "The mats are laid along the ruai.", "Tikar dah dibentang di ruai."],
		["糯米饭蒸好了，满屋都是香。", "The sticky rice is done. Smell that!", "Pulut dah masak, harum satu rumah."],
		["半夜敲锣，迎接达雅节。", "At midnight the gong brings in Gawai.", "Tengah malam gong dipalu sambut Gawai."],
	],
	"f_gawai_day": [
		["Gayu guru, gerai nyamai！", "Gayu guru, gerai nyamai!", "Gayu guru, gerai nyamai!"],
		["客人来了，请上长廊坐。", "A guest! Come up and sit on the ruai.", "Tetamu sampai! Naiklah, duduk di ruai."],
		["看我跳雅吉舞。", "Watch me dance the ngajat.", "Tengok saya menari ngajat."],
		["锣鼓一响，脚就痒了。", "Gongs and drum, and my feet won't keep still.", "Gong berbunyi, kaki pun nak menari."],
		["Oo-ha！", "Oo-ha!", "Oo-ha!"],
	],
	"f_gawai_guest": [
		["雅吉舞像林子里的大鸟张开翅膀。", "The ngajat is like an argus opening its wings.", "Ngajat tu macam burung ruai membuka sayap."],
		["长廊上真热闹。", "What a merry crowd on the ruai.", "Meriah sungguh di ruai."],
		["谢谢招待，我喝水就好。", "Thank you kindly. Water will do for me.", "Terima kasih. Air kosong pun cukup."],
	],
	"f_gawai_after": [
		["席子卷起来晒一晒。", "Roll up the mats and air them.", "Gulung tikar, jemur sekejap."],
		["昨晚的锣声，还在耳边响。", "I can still hear last night's gongs.", "Bunyi gong malam tadi masih terngiang."],
	],
	# the night of the long mat, and the day it is rolled up; the fire on the harvest evening
	"mat": [
		["坐过来一点，还有位子。", "Move up, there's room for one more.", "Rapat sikit, masih ada tempat."],
		["今晚全屋都坐在一张席子上。", "The whole house on one mat tonight.", "Malam ni seisi rumah setikar."],
		["小心，膝盖收一收，让他们走过去。", "Knees in, let them walk by.", "Lipat lutut sikit, bagi mereka lalu."],
	],
	"mat_after": [
		["卷紧一点，明年还要用。", "Roll it tight, we'll want it next year.", "Gulung ketat-ketat, tahun depan guna lagi."],
		["哎，谁还坐在席子上？", "Now who is still sitting on it?", "Eh, siapa masih duduk atas tikar?"],
	],
	"harvest_fire": [
		["来，手伸过来烤一烤。", "Come, hold your hands out to the fire.", "Mari, hangatkan tangan dekat api."],
		["再讲一个故事吧！", "One more story, please!", "Cerita lagi satu, boleh?"],
		["米进仓了，心也暖了。", "The rice is in, and all is well.", "Padi dah disimpan, hati pun senang."],
	],
	"gawai_guests": [
		["慢慢上来，小心脚下。", "Come on up, and mind the steps.", "Naik perlahan-lahan, jaga langkah."],
		["往里坐，席子还宽着呢。", "Come further in, there's plenty of mat.", "Masuk ke dalam sikit, tikar masih luas."],
		["酒还是水？都是欢迎你的。", "Wine or water? Either way, welcome!", "Tuak atau air? Selamat datang!"],
	],
	"gawai_ring": [
		["该你了，别害羞！", "Your turn. Don't be shy!", "Giliran awak. Jangan malu!"],
		["看他的手，多像翅膀。", "Look at those hands. Just like wings.", "Tengok tangannya, macam sayap."],
		["我还没准备好呢。", "Oh, I'm not ready yet.", "Alamak, saya belum sedia."],
	],
	"gawai_band": [
		["听，大锣一响，心就定了。", "Hear the big gong? It settles the heart.", "Dengar gong besar tu? Tenang rasa hati."],
		["吃饱了再跳一支！", "Eat first, then one more dance!", "Makan dulu, lepas tu menari lagi!"],
	],
	# ---------- the Harvest Fair (everybody's) ----------
	"f_fair_eve": [
		["明天市集，摊子搭好了。", "Fair tomorrow. The stalls are up.", "Esok pesta. Gerai dah didirikan."],
		["最好的瓜果留到明天。", "Keep the best fruit for tomorrow.", "Simpan buah paling elok untuk esok."],
	],
	"f_fair_day": [
		["来看看，自家种的！", "Come and look! Grown with these hands.", "Mari tengok! Tanam sendiri."],
		["陀螺转了好久还不倒。", "That top has been spinning an age.", "Lama betul gasing tu berpusing."],
		["先逛一圈，再决定买什么。", "One turn round first, then we choose.", "Pusing sekeliling dulu, baru pilih."],
		["这边有歌，那边有舞。", "Songs here, dancing there.", "Sini ada lagu, sana ada tari."],
		["今年收成好，大家都笑。", "A good harvest. Look at the smiles.", "Tuaian menjadi. Semua tersenyum."],
	],
	"f_fair_after": [
		["摊子拆了，广场又空了。", "The stalls are down. The square is bare.", "Gerai dibuka. Dataran lapang semula."],
		["昨天买的席子真结实。", "The mat I bought yesterday is a good one.", "Tikar yang dibeli semalam kukuh."],
	],
	# ---------- the Sultan's Birthday (everybody's) ----------
	"f_sultan_eve": [
		["明早王宫有仪仗。", "A procession from the palace tomorrow.", "Esok pagi ada perarakan dari istana."],
		["路要扫净，旗要挂直。", "Sweep the road. Hang the banners straight.", "Sapu jalan, tegakkan panji."],
	],
	"f_sultan_day": [
		["Daulat Tuanku！", "Daulat Tuanku!", "Daulat Tuanku!"],
		["黄伞过来了，站好。", "The yellow parasol is coming. Stand straight.", "Payung kuning datang. Berdiri elok."],
		["接下来是武术，别眨眼。", "Silat next. Don't blink.", "Lepas ni silat. Jangan berkelip."],
		["旗子在风里真威风。", "How grand the banners look in the wind.", "Megah sungguh panji ditiup angin."],
	],
	"f_sultan_after": [
		["旗子收了，路还干净着。", "Banners in, and the road's still clean.", "Panji disimpan, jalan masih bersih."],
		["昨天那几招，我也想学。", "I'd like to learn those silat moves.", "Saya pun nak belajar langkah silat tu."],
	],
	# ---------- Sports Day (everybody's) ----------
	"f_sukan_eve": [
		["明天运动会，早点睡。", "Sports Day tomorrow. Early to bed.", "Esok Hari Sukan. Tidur awal."],
		["今晚我先活动活动腿。", "I'm stretching my legs tonight.", "Malam ni saya nak regangkan kaki."],
		["拔河的绳子检查过了。", "The tug-of-war rope has been checked.", "Tali tarik tambang dah diperiksa."],
	],
	"f_sukan_day": [
		["加油！加油！", "Come on! Come on!", "Ayuh! Ayuh!"],
		["我们队今天一定赢。", "Our team takes it today.", "Pasukan kita mesti menang hari ini."],
		["跑得像风一样！", "Running like the wind!", "Lari macam angin!"],
		["输赢不要紧，开心就好。", "Win or lose, it's all good fun.", "Menang kalah tak apa, janji seronok."],
	],
	"f_sukan_after": [
		["嗓子哑了，腿也酸了。", "No voice left, and my legs ache.", "Suara hilang, kaki pun lenguh."],
		["花环还挂在床头呢。", "The garland hangs by my bed.", "Kalungan bunga tergantung di tepi katil."],
		["明年我要跑第一。", "Next year I come in first.", "Tahun depan saya nak nombor satu."],
	],
	# ---------- Founding Day (everybody's) ----------
	"f_founding_eve": [
		["明天是开村日，旗子备好。", "Founding Day tomorrow. Banners ready.", "Esok Hari Kampung. Panji dah sedia."],
		["今晚提灯走一圈。", "A lantern walk tonight.", "Malam ni berarak bawa tanglung."],
	],
	"f_founding_day": [
		["每一族的旗子都来了。", "Every community's banner is here.", "Panji setiap kaum ada di sini."],
		["一张长桌，全村人坐。", "One long table for the whole kampung.", "Satu meja panjang untuk sekampung."],
		["当年这里只有几间屋。", "There were only a few huts here once.", "Dulu sini cuma ada beberapa pondok."],
		["你们的舞，我们的歌，一起来！", "Your dance, our song. All together!", "Tarian kamu, lagu kami. Sama-sama!"],
		["愿甘榜年年兴旺！", "Long may the kampung prosper!", "Semoga kampung kita terus makmur!"],
	],
	"f_founding_after": [
		["长桌收了，情分还在。", "The table's cleared. The warmth stays.", "Meja dikemas, mesra tetap ada."],
		["昨晚的烟花，梦里还在放。", "I dreamt of last night's fireworks.", "Bunga api malam tadi terbawa ke mimpi."],
	],

	# ---------- any feast that has no words of its own yet ----------
	"f_eve": [
		["明天过节，今天先准备。", "The feast is tomorrow. We get ready today.", "Esok perayaan. Hari ini bersiap."],
		["该打扫的打扫，该煮的煮。", "Sweep what wants sweeping. Cook the rest.", "Yang perlu disapu, sapu. Yang lain, masak."],
	],
	"f_day": [
		["今天过节，不干活！", "It's the feast today. No work!", "Hari ini perayaan. Tak kerja!"],
		["一年才一次呢。", "It comes but once a year.", "Setahun sekali sahaja."],
	],
	"f_after": [
		["节过完了，慢慢收拾。", "The feast is over. We tidy up slowly.", "Perayaan dah berlalu. Kemas perlahan."],
		["明年还要这么热闹。", "May next year's be as merry.", "Semoga tahun depan semeriah ini."],
	],
	"f_guest": [
		["今天是邻居的节日。", "It's our neighbours' feast today.", "Hari ini perayaan jiran kita."],
		["邻居过节，我们也沾喜气。", "Our neighbours' feast gladdens us too.", "Jiran berhari raya, kita tumpang gembira."],
		["我去给他们道个喜。", "I'll go and wish them well.", "Saya nak pergi ucap selamat."],
	],
	"f_eve_guest": [
		["邻居在忙着准备过节。", "The neighbours are busy with their feast.", "Jiran sibuk bersiap untuk perayaan."],
		["明天去给他们道个喜。", "We'll call on them tomorrow.", "Esok kita ziarah mereka."],
		["要帮忙的话，说一声。", "If they want a hand, I'm here.", "Kalau nak tolong, saya ada."],
	],
	"f_after_guest": [
		["昨天邻居家真热闹。", "What a day the neighbours had yesterday.", "Meriah sungguh jiran semalam."],
		["他们送来的糕点真好吃。", "The kuih they sent over was lovely.", "Sedap kuih yang mereka hantar."],
	],

	# ---------- one's own part in a scene ----------
	"part_eat": [
		["这道菜，我要再添。", "I'll have more of this one.", "Yang ini saya nak tambah."],
		["慢慢吃，菜还多着。", "Eat slowly. There's plenty more.", "Makan perlahan. Lauk banyak lagi."],
		["坐过来，这里还有位子。", "Sit here. There's room.", "Duduk sini. Ada tempat."],
		["吃饱了，晚上才有精神。", "Eat up, there's a long evening ahead.", "Makan kenyang, malam masih panjang."],
	],
	"part_watch": [
		["跳得真好！", "How well they dance!", "Pandai sungguh mereka menari!"],
		["往前站一点，看得清。", "Come forward. You'll see better.", "Ke depan sikit, nampak jelas."],
		["再来一个！", "Once more!", "Sekali lagi!"],
		["嘘，开始了。", "Hush, it's starting.", "Syy, dah mula."],
	],
	"part_fw": [
		["哇——！", "Ooooh!", "Wah!"],
		["这一朵最大！", "That one's the biggest yet!", "Yang ni paling besar!"],
		["捂住耳朵！", "Cover your ears!", "Tutup telinga!"],
	],
	"part_kids": [
		["看我的烟花棒！", "Look at my sparkler!", "Tengok bunga api saya!"],
		["别挥得太近！", "Not so close!", "Jangan dekat sangat!"],
		["我的还亮着呢！", "Mine's still going!", "Saya punya masih menyala!"],
	],
	"part_crack": [
		["点着了，快跑！", "It's lit. Run!", "Dah menyala. Lari!"],
		["鞭炮声真响！", "What a racket!", "Bisingnya!"],
	],
	"part_play": [
		["该我了，该我了！", "My turn, my turn!", "Giliran saya pula!"],
		["再比一回！", "Best of three!", "Lawan sekali lagi!"],
		["看好了，这招我最拿手。", "Watch. This is my best trick.", "Tengok. Ini kepandaian saya."],
	],
	"part_walk": [
		["跟紧一点，别走散。", "Keep close. Don't stray.", "Ikut rapat. Jangan berpecah."],
		["走慢点，等等后面的。", "Slower. Wait for those behind.", "Perlahan sikit. Tunggu yang belakang."],
	],
	# Sports Day: at a contest
	"sport_cheer": [
		["好样的！", "Well played!", "Cantik!"],
		["快！就差一点！", "Go, go! So close!", "Laju lagi! Sikit lagi!"],
		["我嗓子都喊哑了。", "I've shouted myself hoarse.", "Serak suara saya bersorak."],
		["拉！再拉！别松手！", "Pull! Pull! Don't let go!", "Tarik! Tarik! Jangan lepas!"],
	],
	"sport_team_0": [["红队加油！", "Come on, Reds!", "Ayuh, Merah!"]],
	"sport_team_1": [["黄队加油！", "Come on, Yellows!", "Ayuh, Kuning!"]],
	"sport_team_2": [["蓝队加油！", "Come on, Blues!", "Ayuh, Biru!"]],
	"sport_play": [
		["深呼吸，看准了。", "Deep breath. Eyes on the mark.", "Tarik nafas. Tumpu betul-betul."],
		["看我的！", "Watch me now!", "Tengok saya pula!"],
		["腿有点抖，不要紧。", "My knees are knocking. Never mind.", "Lutut menggeletar. Tak apa."],
	],
}
