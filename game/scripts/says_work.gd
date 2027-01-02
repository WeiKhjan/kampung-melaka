class_name SaysWork
extends RefCounted
## What people say about what they are doing and where they are (Says chooses; this is only the words): each trade about
## its own work (job_<building id>), what a workshop is short of or full of, the load on the shoulder (carry_<good>),
## the way to work and home, an evening out, children's games, the small things of the night (night_<kind>, see
## Nights), a fire and a flood, and the places one passes: the well, the jetty, the fields, the market.
##
## Every line is [中文, English, Bahasa Melayu] and short enough for two lines of the bubble. A line with %s is given
## the name of a good. Things of the age only: wedges and the adze, not the saw; shoulder poles, not carts.
## For a native reader of each language to go over, like talk.gd.

const LINES := {
	# ---------- each trade about its own work ----------
	"job_sawah": [
		["今年的稻穗沉甸甸的。", "The ears are heavy this year.", "Padi tahun ini berisi."],
		["水田里的泥，踩着凉凉的。", "The mud is cool between the toes.", "Lumpur sawah sejuk di kaki."],
		["秧要插直，一行一行。", "Straight rows, one seedling at a time.", "Tanam lurus, sebaris-sebaris."],
		["麻雀又来偷吃了，去！", "Sparrows at the grain again. Shoo!", "Pipit curi padi lagi. Hus!"],
	],
	"job_jeti": [
		["今早的网很沉。", "The net was heavy this morning.", "Jala berat pagi tadi."],
		["潮水好，鱼就多。", "Good tide, good catch.", "Air pasang elok, ikan pun banyak."],
		["退潮了，正好补网。", "Tide's out. Time to mend the nets.", "Air surut. Masa membaiki jala."],
		["那条大的，差一点就上钩。", "The big one nearly took the hook.", "Yang besar tu hampir kena."],
	],
	"job_balak": [
		["这棵树，两个人才抱得住。", "It'd take two of us to hug that trunk.", "Batang ni dua orang baru boleh peluk."],
		["小心，树要倒了！", "Stand clear, it's coming down!", "Jaga-jaga, pokok nak tumbang!"],
		["斧头磨利了，省一半力。", "A sharp axe is half the work.", "Kapak tajam, kerja jadi separuh."],
	],
	"job_semaian": [
		["砍一棵，种两棵。", "Fell one, plant two.", "Tebang sebatang, tanam dua."],
		["小树苗，快快长。", "Grow fast, little ones.", "Cepat besar, anak pokok."],
		["这片林子，留给孙子们。", "This wood is for our grandchildren.", "Hutan ini untuk cucu-cicit."],
	],
	"job_pemburu": [
		["林子里又有鹿的脚印。", "Deer tracks in the forest again.", "Ada jejak rusa di hutan lagi."],
		["打猎，多半是在等。", "Hunting is mostly waiting.", "Memburu ni kena banyak sabar."],
		["风向不对，鹿会闻到。", "Wrong wind. The deer will smell us.", "Angin salah. Rusa akan terhidu."],
	],
	"job_kandang": [
		["水牛今天脾气不错。", "The buffalo's in a good mood today.", "Kerbau baik angin hari ini."],
		["一见草料，尾巴就甩起来。", "Show it fodder and its tail swishes.", "Nampak rumput, terus kibas ekor."],
		["篱笆又被牛顶歪了。", "The buffalo has bent the fence again.", "Kerbau bengkokkan pagar lagi."],
	],
	"job_kebun": [
		["胡椒快可以摘了。", "The pepper's nearly ready to pick.", "Lada dah hampir boleh dipetik."],
		["丁香要晒干了才香。", "Cloves smell best once dried.", "Cengkih lagi wangi bila kering."],
		["这香味，商船最爱。", "The ships will pay well for this smell.", "Bau begini, kapal sanggup bayar mahal."],
	],
	"job_lombong": [
		["今天淘出不少锡米。", "Plenty of tin in the pan today.", "Banyak bijih timah didulang hari ini."],
		["老弯着腰，腰都酸了。", "My back aches from all the bending.", "Sakit pinggang asyik membongkok."],
		["水要清，才看得见锡米。", "Clear water shows the tin.", "Air jernih, baru nampak bijih."],
	],
	"job_ladang": [
		["这辣椒，够劲！", "These chillies have a real kick.", "Cili ni memang pedas!"],
		["再晒两天就红透了。", "Two more days of sun and they're red.", "Dua hari lagi kena panas, merahlah."],
		["摘完别揉眼睛！", "Don't rub your eyes after picking!", "Lepas petik, jangan gosok mata!"],
	],
	"job_tukang": [
		["好的克里斯剑，急不得。", "A good keris can't be hurried.", "Keris yang elok tak boleh gopoh."],
		["炉火要旺，手要稳。", "Hot fire, steady hand.", "Api mesti marak, tangan mesti tetap."],
		["听这声音，火候到了。", "Hear that ring? The metal is ready.", "Dengar dentingnya? Besi dah sedia."],
	],
	"job_lihing": [
		["这一缸酿得正好。", "This jar has turned out just right.", "Tempayan ni menjadi elok."],
		["酒曲要捣细，急不来。", "Pound the yeast fine. No hurrying.", "Ragi kena tumbuk halus. Sabar."],
		["封好缸，等上几天。", "Seal the jar and wait a few days.", "Tutup tempayan, tunggu beberapa hari."],
	],
	"job_sinseh": [
		["这帖药苦是苦，可是有效。", "Bitter medicine, but it works.", "Ubat ni pahit, tapi mujarab."],
		["药材要磨细，慢慢来。", "Grind the roots fine. Slowly.", "Akar kena giling halus. Perlahan."],
		["手伸出来，我把把脉。", "Give me your wrist. The pulse will tell.", "Hulur tangan. Nadi akan beritahu."],
	],
	"job_warung": [
		["今天的菜，包你满意。", "You'll like what's in the pot today.", "Lauk hari ini mesti sedap."],
		["饭要趁热吃。", "Eat it while it's hot.", "Makan selagi panas."],
		["一闻到香味，人就来了。", "They follow their noses to my pot.", "Bau masakan, orang pun datang."],
	],
	"job_kedai": [
		["娘惹糕刚蒸好。", "Fresh Nyonya kuih, just steamed.", "Kuih Nyonya baru dikukus."],
		["椰丝要现刨的才香。", "Fresh-grated coconut. Nothing else will do.", "Kelapa mesti baru diparut."],
		["一层一层蒸，急不得。", "Layer by layer. It won't be rushed.", "Kukus selapis-selapis. Tak boleh gopoh."],
	],
	"job_tabib": [
		["多喝水，少操心。", "Drink more water and worry less.", "Minum air banyak, kurangkan risau."],
		["这叶子捣烂了敷上去。", "Pound this leaf and lay it on.", "Tumbuk daun ni, tampal di situ."],
	],
	"job_hospital": [
		["好好躺着，很快就好。", "Lie still. You'll soon be well.", "Baring elok-elok, cepatlah sembuh."],
		["烧退了，是好兆头。", "The fever's down. A good sign.", "Demam dah kebah. Petanda baik."],
	],
	"job_sekolah": [
		["孩子们今天很用功。", "The children worked hard today.", "Budak-budak rajin belajar hari ini."],
		["来，跟我念一遍。", "Now, say it after me.", "Mari, ikut saya baca."],
	],
	"job_akademi": [
		["这本书，值得读三遍。", "This book is worth reading thrice.", "Kitab ini elok dibaca tiga kali."],
		["星星会给船指路。", "The stars show a ship its way.", "Bintang menunjuk jalan kapal."],
	],
	"job_perigi": [
		["井水又清又凉。", "The well water is clear and cold.", "Air perigi jernih dan sejuk."],
		["一桶，两桶……肩膀酸了。", "One pail, two... oh, my shoulders.", "Setimba, dua timba... aduh, bahu."],
		["谁家要水？这桶满着。", "Who wants water? This pail is full.", "Siapa nak air? Timba ni penuh."],
	],
	"job_pasar": [
		["来看看，价钱公道！", "Come and look! Fair prices.", "Mari tengok! Harga berpatutan."],
		["天一黑，摊子就点灯。", "Lamps on the stalls as soon as it's dark.", "Gelap saja, gerai pun berpelita."],
	],
	"job_tukar": [
		["秤平，心也平。", "Even scales, easy mind.", "Dacing rata, hati pun senang."],
		["今天锡价不错。", "Tin is fetching a good price today.", "Harga timah elok hari ini."],
	],
	"job_chetti": [
		["账要一笔一笔算清楚。", "Every account must balance.", "Kira-kira mesti betul satu-satu."],
		["信用比金子还重。", "A good name is worth more than gold.", "Nama baik lebih mahal daripada emas."],
	],
	"job_kedai_tuak": [
		["再来一杯？", "Another cup?", "Secawan lagi?"],
		["慢慢喝，夜还长。", "Drink slowly. The night is long.", "Minum perlahan. Malam masih panjang."],
	],
	"job_menara": [
		["今晚风平浪静。", "All quiet tonight.", "Malam ni tenang sahaja."],
		["站得高，看得远。", "From up here I see everything.", "Dari atas ni, semua nampak."],
	],
	"job_bomba": [
		["水缸满着，我才放心。", "Full jars let me sleep.", "Tempayan penuh, baru lena tidur."],
		["闻到烟味，马上叫我。", "Smell smoke? Call me at once.", "Bau asap? Panggil saya segera."],
	],
	"job_rumah_pelawat": [
		["客船快到了，我去迎。", "The visitors' boat is due. I'll meet it.", "Perahu pelawat nak sampai. Saya sambut."],
		["带路也是一门手艺。", "Showing the way is a craft too.", "Menunjuk jalan pun satu kemahiran."],
	],
	"job_wayang": [
		["今晚演鼠鹿斗鳄鱼。", "Tonight: the mousedeer and the crocodile.", "Malam ni: Sang Kancil dengan buaya."],
		["皮影对着灯，才活起来。", "A puppet only lives before the lamp.", "Wayang hidup bila kena cahaya pelita."],
	],
	"job_ikan_bakar": [
		["鱼刚烤好，趁热！", "Fish hot off the fire!", "Ikan baru dibakar, panas-panas!"],
		["扇子不能停，火才匀。", "Keep fanning, and the fire stays even.", "Kipas jangan berhenti, api sekata."],
	],
	# (the workshops of the wood chain: wedges, adze, pegs and rattan; a mound of earth over a slow fire)
	"job_bangsal": [
		["顺着木纹劈，梁才直。", "Split along the grain and the beam runs true.", "Belah ikut ira, baru lurus alangnya."],
		["手斧要贴着线走。", "Keep the adze to the line.", "Beliung biar ikut garisan."],
		["不用一根钉，木榫就够。", "Not one nail. Pegs hold it all.", "Sebatang paku pun tiada. Pasak sahaja."],
		["这根梁，撑得起一座屋。", "This beam will carry a whole roof.", "Alang ni boleh tampung sebumbung."],
	],
	"job_busut": [
		["土堆盖严，火才闷得住。", "Cover the mound well and it smoulders.", "Tutup busut rapat, api membara perlahan."],
		["看烟的颜色，就知道火候。", "The colour of the smoke tells me all.", "Warna asap memberitahu segalanya."],
		["三天三夜，守着这堆火。", "Three days and nights I mind this mound.", "Tiga hari tiga malam saya jaga busut ni."],
		["敲起来当当响，才是好炭。", "Good charcoal rings when you knock it.", "Arang elok berdenting bila diketuk."],
	],
	# (the workshops of the cloth chain: bark and wild fibre, the loom on its strap, the jars of dye)
	"job_pondok_serat": [
		["树皮泡软了才好捶。", "Soaked bark beats out softer.", "Kulit direndam dulu, baru lembut."],
		["捶一下，转一下，布就宽了。", "Beat, turn, beat: it spreads.", "Pukul, pusing, pukul: melebar."],
		["这棵树皮剥得真长！", "What a long strip this tree gave!", "Panjangnya kulit pokok ni!"],
		["刮干净，纤维才白。", "Comb it clean and it dries pale.", "Sikat bersih, baru putih seratnya."],
	],
	"job_tenun": [
		["往后一靠，线就绷紧了。", "I lean back and the threads go tight.", "Sandar sikit, teganglah benang."],
		["一梭过去，打两下。", "One pass of the shuttle, two beats.", "Sekali torak, dua kali hentak."],
		["线不能断，心不能急。", "An easy hand, and no thread breaks.", "Tangan lembut, benang tak putus."],
		["今天又长了一掌宽。", "A hand's breadth longer today.", "Hari ini panjang setapak lagi."],
	],
	"job_celup": [
		["出缸是绿的，见风就蓝。", "Green from the jar, blue in the wind.", "Keluar hijau, kena angin jadi biru."],
		["苏木煮出来，红得真好看。", "Sappanwood gives a lovely red.", "Kayu sepang, merahnya cantik."],
		["我这双手，洗也洗不白了。", "My hands will be blue for a month.", "Tangan saya biru sampai bulan depan."],
		["加一点贝壳灰，颜色才牢。", "A little shell lime wakes the blue.", "Sedikit kapur, naiklah birunya."],
	],
	# (the Smelting House of the metal chain: ore washed, the twin bellows, blocks tied in tens)
	"job_zirah": [
		["皮子要刮得匀，穿着才服帖。", "Scrape the hide even and it sits well.", "Kikis kulit biar rata, baru elok dipakai."],
		["藤条拉紧，别留缝。", "Pull the rattan tight, leave no gap.", "Tarik rotan ketat-ketat, jangan ada celah."],
		["里头垫了木棉，不磨肩膀。", "Kapok inside, so it won't rub the shoulders.", "Ada kekabu di dalam, bahu tidak melecet."],
		["做得再好，也盼着用不上。", "However well it's made, I hope it is never needed.", "Seelok mana pun, moga-moga tidak perlu dipakai."],
	],
	"job_relau": [
		["风箱一下一下，炉火就旺。", "Stroke by stroke, the bellows wake the fire.", "Hembus demi hembus, api pun marak."],
		["矿砂淘得净，锡才亮。", "Wash the ore clean and the tin runs bright.", "Bijih dibasuh bersih, timah pun berkilat."],
		["十块一捆，用藤条扎好。", "Ten blocks to a bundle, tied with rattan.", "Sepuluh jongkong seberkas, diikat rotan."],
		["倒锡水手要稳，别溅出来。", "A steady hand when you pour, or it spits.", "Tuang timah biar tenang, nanti terpercik."],
	],
	# (the cloth stall, between two customers)
	"job_gerai_kain": [
		["叠得整齐，才好卖。", "Cloth sells better when it is folded straight.", "Kain dilipat kemas, barulah laku."],
		["船来了，就去码头换细布。", "When a ship comes in I go down for fine cloth.", "Bila kapal sampai, saya ke jeti cari kain halus."],
		["每个人都有适合自己的颜色。", "There is a colour for everybody.", "Setiap orang ada warnanya sendiri."],
		["头巾要放在木墩上，才不走样。", "On its block a headcloth keeps its shape.", "Atas bongkah, destar kekal bentuknya."],
	],
	# (any trade that has no words of its own yet)
	"work": [
		["今天的活儿不少。", "Plenty to do today.", "Banyak kerja hari ini."],
		["手上有活，心里踏实。", "Busy hands, easy mind.", "Tangan sibuk, hati senang."],
		["干完这点再歇。", "I'll rest when this is done.", "Siap ni dulu, baru rehat."],
	],
	# ---------- what the workshop is short of, or full of (%s: the good) ----------
	"lack": [
		["%s没了，只能等。", "No %s. We can only wait.", "%s habis. Tunggu sajalah."],
		["谁去催一催%s？", "Will someone hurry the %s along?", "Siapa boleh gesa %s tu?"],
		["没有%s，干不了活。", "Can't work without %s.", "Tak ada %s, tak boleh kerja."],
	],
	"plenty": [
		["%s堆满了，歇一歇。", "We're full of %s. Time for a rest.", "%s dah penuh. Rehat dulu."],
		["%s多得没处放。", "More %s than we have room for!", "%s melimpah, tak cukup tempat!"],
	],
	"no_tree": [
		["附近没树可砍了。", "No trees left within reach.", "Pokok dekat-dekat sini dah habis."],
		["得多种些树苗了。", "Time we planted more saplings.", "Kena tanam anak pokok lagi."],
	],
	"woe_flood": [
		["水漫进来了，先搬东西！", "Water's in! Move things up first.", "Air naik! Alih barang dulu."],
		["等水退了再干活。", "We work when the water's gone.", "Tunggu air surut, baru kerja."],
	],
	"woe_fire": [
		["屋顶熏黑了，补一补就好。", "The roof is scorched. We'll patch it.", "Atap hangus sikit. Kita tampal."],
		["幸好大家来得快。", "Thank goodness everyone came fast.", "Mujur semua cepat datang."],
	],
	"idle": [
		["有什么活儿可以做吗？", "Is there any work going?", "Ada kerja untuk saya?"],
		["闲着也是闲着。", "I could do with something to do.", "Bosan juga tak ada kerja."],
	],
	# ---------- the load on the shoulder ----------
	"carry": [
		["让一让，东西重！", "Mind out, heavy load!", "Ke tepi, barang berat!"],
		["送到仓里就歇。", "To the store, then a rest.", "Hantar ke gudang, lepas tu rehat."],
		["这是今天第几趟了？", "How many trips is that today?", "Dah berapa kali ulang-alik hari ni?"],
	],
	"carry_padi": [
		["新谷子，送谷仓去。", "New rice for the granary.", "Padi baru untuk jelapang."],
		["这一捆稻子真沉。", "A heavy sheaf, this one.", "Berat seberkas padi ni."],
	],
	"carry_ikan": [
		["鲜鱼，借过借过！", "Fresh fish coming through!", "Ikan segar, tumpang lalu!"],
		["小猫，别跟着我！", "Stop following me, puss!", "Kucing, jangan ikut saya!"],
	],
	"carry_kayu": [
		["木头压肩，早习惯了。", "A log on the shoulder. You get used to it.", "Kayu di bahu. Dah biasa."],
		["小心，木头长！", "Careful, it's a long one!", "Jaga-jaga, kayu panjang!"],
	],
	"carry_air": [
		["慢慢走，水别洒了。", "Slowly, or the water slops.", "Perlahan, nanti air tumpah."],
		["井水来了，谁要？", "Well water! Who wants it?", "Air perigi! Siapa nak?"],
	],
	# water for the jar at home (HomeWater): off for it, waiting a turn, drawing, on the way back, at the jar
	"fetch_go": [
		["家里的水缸快空了。", "The jar at home is nearly dry.", "Tempayan di rumah hampir kering."],
		["打水去，一会儿就回来。", "Off for water. Back soon!", "Nak ambil air. Sekejap saja!"],
	],
	"fetch_wait": [
		["不急，你先打。", "No hurry, you draw first.", "Tak apa, awak dulu."],
		["今天来打水的人真多。", "So many of us at the well today.", "Ramai yang ambil air hari ini."],
	],
	"fetch_draw": [
		["这井水真清凉！", "How cool and clear it is!", "Sejuk dan jernih airnya!"],
		["再拉一次就满了。", "One more haul and it's full.", "Tarik sekali lagi, penuhlah."],
	],
	"fetch_home": [
		["带水回家，慢慢走。", "Water for home. Slowly does it.", "Air untuk rumah. Jangan tumpah!"],
		["有了这些水，家里就放心了。", "That's the house seen to.", "Cukuplah air untuk seisi rumah."],
	],
	"fetch_pour": [
		["水缸又有水了。", "There's water in the jar again.", "Tempayan dah berisi semula."],
		["洗洗脚，再上楼。", "Wash your feet, then go up.", "Basuh kaki dulu, baru naik."],
	],
	"carry_daging": [["今晚有肉吃了。", "Meat for the pot tonight.", "Malam ni ada daging."]],
	"carry_rempah": [["这筐香料，香了一路。", "This basket scents the whole path.", "Bakul rempah ni wangi sepanjang jalan."]],
	"carry_timah": [["锡块小小的，重得很。", "Small, tin, but oh so heavy.", "Timah ni kecil, tapi berat."]],
	"carry_cili": [["辣椒，别碰眼睛。", "Chillies. Keep them from your eyes.", "Cili. Jangan kena mata."]],
	"carry_makanan": [["热饭来了，让让！", "Hot food coming through!", "Makanan panas, beri laluan!"]],
	"carry_tuak": [["酒缸要轻放。", "Gently with the wine jar.", "Tempayan tuak, letak perlahan."]],
	"carry_ubat": [["这包药，送草药师那儿去。", "Medicine for the healer's.", "Ubat untuk rumah tabib."]],
	"carry_keris": [["新打的剑，小心端着。", "A new keris. I carry it with care.", "Keris baru. Bawa elok-elok."]],
	"carry_tarah": [["梁木长，转弯要慢。", "A long beam. Slow at the corners.", "Alang panjang. Perlahan di selekoh."]],
	"carry_bijih": [["两筐矿砂，送去炼锡坊。", "Two baskets of ore for the Smelting House.", "Dua bakul bijih untuk Rumah Relau."]],
	"carry_arang": [["一担炭，一身黑。", "A load of charcoal, and I'm black all over.", "Sepikul arang, hitam satu badan."]],
	"carry_serat": [["一大捆纤维，轻得很。", "A great bundle of fibre, light as air.", "Seberkas serat, ringan sahaja."]],
	"carry_kain": [["新织的布，可别弄脏。", "Fresh off the loom. Clean hands only.", "Kain baru siap tenun. Jangan kotor."]],
	"carry_baju_kulit": [["一套新皮甲，还带着藤香。", "A new set of armour, still smelling of rattan.", "Sepasang baju kulit baru, masih berbau rotan."]],
	"carry_kain_celup": [["红的蓝的，抱了满怀。", "Reds and blues, a whole armful.", "Merah, biru, penuh sepelukan."]],
	# ---------- on the way ----------
	"to_work": [
		["上工去啦。", "Off to work I go.", "Jom pergi kerja."],
		["今天也要好好干。", "Another good day's work ahead.", "Hari ini pun kerja elok-elok."],
		["趁凉快，早点开工。", "Start early, while it's cool.", "Mula awal, waktu masih sejuk."],
	],
	"go_home": [
		["收工了，回家吃饭。", "Work's done. Home for supper.", "Kerja habis. Balik makan."],
		["腿酸了，回家歇着。", "My legs are done. Home to rest.", "Kaki lenguh. Balik rehat."],
		["家里的灯亮了。", "The lamp is lit at home.", "Pelita di rumah dah menyala."],
	],
	"shelter": [
		["快，到屋檐下躲一躲！", "Quick, under the eaves!", "Cepat, berteduh di cucur atap!"],
		["这雨来得真急。", "That rain came out of nowhere.", "Tiba-tiba saja hujan ni."],
	],
	"gaze": [
		["水面上的灯火真好看。", "How pretty the lights are on the water.", "Cantik cahaya di permukaan air."],
		["坐一会儿，什么也不想。", "I'll sit a while and think of nothing.", "Duduk sekejap, kosongkan fikiran."],
	],
	"school": [
		["老师，我会背了！", "Teacher, I know it by heart!", "Guru, saya dah hafal!"],
		["这个字怎么念？", "How do you say this one?", "Yang ini bunyinya macam mana?"],
	],
	# ---------- an evening out (by the kind of place: Agents._spots) ----------
	"at_show": [
		["嘘，戏开始了。", "Hush, the play is starting.", "Syy, wayang dah mula."],
		["鼠鹿又赢了，哈哈！", "The mousedeer wins again. Ha!", "Sang Kancil menang lagi. Haha!"],
		["鼓一响，我就坐不住。", "When the drum starts I can't sit still.", "Gendang berbunyi, tak boleh duduk diam."],
	],
	"at_shore": [
		["海风一吹，烦恼都没了。", "The sea breeze blows every care away.", "Angin laut, hilang segala penat."],
		["看，船帆！", "Look, a sail!", "Tengok, layar!"],
		["浪声听着真舒服。", "I could listen to the waves all day.", "Bunyi ombak, sedap didengar."],
	],
	"at_sport": [
		["接住！别让球落地！", "Keep it up! Don't let it drop!", "Timang! Jangan jatuh!"],
		["再来一局！", "One more round!", "Satu pusingan lagi!"],
		["好球！", "Well played!", "Cantik!"],
	],
	"at_square": [
		["今晚广场上有音乐。", "Music on the square tonight.", "Malam ni ada muzik di dataran."],
		["来，一起跳！", "Come and dance!", "Mari menari!"],
		["坐下歇歇，听听曲子。", "Sit and rest. Listen to the tune.", "Duduk rehat. Dengar lagu."],
	],
	"at_rest": [
		["花开了，坐一会儿。", "The flowers are out. Sit a while.", "Bunga dah kembang. Duduk sekejap."],
		["树荫底下最凉快。", "Nothing so cool as the shade of a tree.", "Bawah pokok paling nyaman."],
	],
	"at_angle": [
		["钓不钓得到，都高兴。", "Catch or no catch, I'm content.", "Dapat tak dapat, tetap seronok."],
		["嘘，鱼要上钩了。", "Hush, I've a bite.", "Syy, ikan dah makan umpan."],
	],
	"at_gasing": [
		["看我的陀螺！", "Watch my top!", "Tengok gasing saya!"],
		["绳子缠紧，一甩就转。", "Wind it tight, then throw.", "Lilit ketat, lepas tu lempar."],
	],
	# ---------- children at play (play_<game>: Kin) ----------
	"play": [
		["再玩一会儿嘛。", "Just a bit longer, please.", "Main sekejap lagi, boleh?"],
		["我要放风筝！", "I want to fly my kite!", "Saya nak main wau!"],
	],
	"play_tag": [
		["抓不到我！", "Can't catch me!", "Tak dapat kejar saya!"],
		["换你来抓！", "You're it!", "Awak pula jadi!"],
	],
	"play_congkak": [
		["我这一洞满了！", "My house is full!", "Rumah saya dah penuh!"],
		["该你了，快点。", "Your go. Hurry up.", "Giliran awak. Cepat."],
	],
	"play_sepak": [
		["别让球落地！", "Don't let it touch the ground!", "Jangan bagi jatuh!"],
		["看我的！", "Watch this!", "Tengok ni!"],
	],
	"play_hide": [
		["一，二，三……我来找了！", "One, two, three... coming!", "Satu, dua, tiga... saya datang!"],
		["嘘，别出声。", "Shh. Not a sound.", "Syy. Jangan bising."],
	],
	"play_kite": [
		["飞高一点，再高一点！", "Higher! Higher still!", "Tinggi lagi! Lagi tinggi!"],
		["风来了，放线！", "Here's the wind. Let out the string!", "Angin datang. Lepaskan tali!"],
	],
	"play_top": [
		["看我的陀螺！", "Watch my top!", "Tengok gasing saya!"],
		["还在转，还在转！", "Still spinning! Still spinning!", "Masih pusing! Masih pusing!"],
	],
	"play_stones": [
		["五颗石子，一把抓。", "Five stones in one grab!", "Lima batu, sekali raup!"],
		["掉了一颗，重来。", "Dropped one. Again.", "Jatuh sebiji. Ulang semula."],
	],
	"play_rope": [
		["跳一百下，不许停！", "A hundred skips without stopping!", "Seratus kali, tak boleh berhenti!"],
		["一，二，三，四……", "One, two, three, four...", "Satu, dua, tiga, empat..."],
	],
	"play_marbles": [
		["这颗是我的宝贝。", "This one's my lucky marble.", "Yang ni guli bertuah saya."],
		["打中了！", "Got it!", "Kena!"],
	],
	"play_cat": [
		["小猫，过来！", "Here, puss!", "Mari sini, kucing!"],
		["它的肚皮软软的。", "Her tummy is so soft.", "Lembutnya perut dia."],
	],
	# ---------- the small things of the night (Nights) ----------
	"night_pasangan": [
		["今晚的月色真好。", "How fine the moon is tonight.", "Cantik bulan malam ni."],
		["跟你走走，就不觉得累。", "Walking with you, I forget I'm tired.", "Berjalan dengan awak, hilang penat."],
	],
	"night_suluh": [
		["火把一亮，鱼就游过来。", "Light the torch and the fish come.", "Nyalakan suluh, ikan pun datang."],
		["别出声，鱼就在脚边。", "Quiet. They're right at our feet.", "Diam. Ikan di hujung kaki."],
	],
	"night_congkak": [
		["天黑了，也要下完这盘。", "Dark or not, we finish this game.", "Gelap pun, habiskan pusingan ni."],
		["该你了，快点。", "Your go. Hurry up.", "Giliran awak. Cepat."],
	],
	"night_kelip": [
		["萤火虫！别抓，让它飞。", "Fireflies! Don't catch them. Let them fly.", "Kelip-kelip! Jangan tangkap. Biar terbang."],
		["像星星掉在水边。", "Like stars fallen by the water.", "Macam bintang jatuh di tepi air."],
	],
	"night_bintang": [
		["那三颗连成一条线。", "Those three make a line.", "Tiga bintang tu sebaris."],
		["数到一百，我就乱了。", "I lose count at a hundred.", "Sampai seratus, saya dah keliru."],
		["哪一颗是我们的？", "Which one is ours?", "Yang mana satu kita punya?"],
	],
	"night_lagu": [
		["这支曲子，我阿妈也会唱。", "My mother sang this one too.", "Lagu ni, mak saya pun nyanyi dulu."],
		["再来一首吧。", "Play us another.", "Mainkan satu lagi."],
	],
	"night_unggun": [
		["烤好了，小心烫。", "They're done. Mind, they're hot.", "Dah masak. Jaga, panas."],
		["围着火，故事特别好听。", "Stories are best round a fire.", "Cerita paling sedap di keliling api."],
	],
	"night_ronda": [
		["平安无事——", "All's well!", "Semuanya selamat!"],
		["更夫巡夜，大家安睡。", "The watch is out. Sleep sound.", "Peronda berjalan. Tidurlah lena."],
	],
	"night_anyam": [
		["这张席子，明天就编完。", "This mat will be done tomorrow.", "Tikar ni esok siaplah."],
		["手不停，嘴也不停。", "Busy fingers, busy tongues.", "Tangan menganyam, mulut bercerita."],
	],
	# ---------- when the long rain does its worst (Rescue) ----------
	"fire": [
		["快，传水！", "Quick, pass the pails!", "Cepat, hulur air!"],
		["这边，往这边泼！", "Here! Throw it here!", "Sini! Simbah sini!"],
		["别怕，人都出来了。", "Don't fear. Everyone's out.", "Jangan takut. Semua dah keluar."],
	],
	"flood": [
		["上船，慢慢来。", "Into the boat. Steady now.", "Naik perahu. Perlahan-lahan."],
		["东西不要紧，人平安就好。", "Never mind the things. You're safe.", "Barang tak apa. Asalkan selamat."],
		["到会堂去，那里有热汤。", "To the hall. There's something hot there.", "Ke balai. Ada air panas di sana."],
	],
	"storm": [
		["打雷了，快回家！", "Thunder! Home, quickly!", "Guruh! Cepat balik!"],
		["这场雨不小，河水要涨。", "A big rain. The river will rise.", "Hujan lebat. Air sungai akan naik."],
		["水退了，田会更肥。", "The flood leaves good silt behind.", "Lepas banjir, tanah jadi subur."],
	],
	# ---------- the places one passes ----------
	"at_well": [
		["井边的消息最灵通。", "All the news comes to the well.", "Semua berita sampai ke perigi."],
		["喝口井水，凉到心里。", "A drink from the well cools you through.", "Seteguk air perigi, sejuk ke hati."],
		["排队打水，顺便聊聊。", "We queue for water and trade gossip.", "Beratur ambil air sambil berbual."],
	],
	"at_jetty": [
		["潮水涨上来了。", "The tide's coming in.", "Air dah pasang."],
		["看，鱼在跳！", "Look, the fish are jumping!", "Tengok, ikan melompat!"],
		["栈桥晒得暖暖的。", "The jetty is warm underfoot.", "Jeti suam dek matahari."],
	],
	"at_field": [
		["稻田绿得像一张新席子。", "The field is green as a new mat.", "Sawah hijau macam tikar baru."],
		["田里的风有稻香。", "The wind smells of rice.", "Angin sawah berbau padi."],
		["田里的白鸟又来了。", "The egrets are back.", "Bangau datang lagi."],
	],
	"at_market": [
		["市集上什么都有。", "You can find anything at the market.", "Di pasar semua ada."],
		["先逛逛，不急着买。", "A look round first. No hurry to buy.", "Tengok dulu. Tak payah gopoh."],
		["那边的香料好香。", "Smell those spices!", "Wanginya rempah di sana!"],
	],
}
