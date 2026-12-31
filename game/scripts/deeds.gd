class_name Deeds
extends RefCounted
## What one can do at a building while walking about as a villager. Data and a chooser only: Walk plays the deed, Meet shows
## the list, Bonds keeps count. docs/ROLEPLAY.md is the guide for adding a building.
##
## ===== A NEW BUILDING =====
## Nothing has to be written: every building of data.gd (D.B) gets the deeds of its KIND, which is read off what the building
## already says about itself (see kind_of): beds make it a house, "serve": {"fun": ...} a place with a show, "sell" a shop.
## If the guess is wrong, say so in data.gd with "kind": "guide". To give it something of its own, add its id to AT below.
##
## ===== A DEED =====  every key but id, icon, name, anim and say is optional
##   id      its name within the building; a deed of AT takes the place of one of the same id from KINDS
##   icon    a glyph (Glyphs.NAMES) or a good (D.RES)
##   name    [中文, English, Bahasa Melayu] on the button
##   anim    what the villager does (any animation of anims_*.gd)
##   secs    for how long (8)
##   say     what comes of it: one of these is told, each in three languages
##   when    conditions, all of which must hold (see WHEN)
##   spot    done at a free guest's place of that sort (the last word of a line in Agents._spots: eat, shop, square, pub ...)
##   at      or at this point of the building's own plan, [x, z] or [x, z, degrees faced]; without either: where one stands
##   seat    sitting down to it: floor side stool kneel squat
##   sound   a sound of sfx.gd as it begins
##   pay     goods it costs, from the kampung's stores: {"emas": 3}
##   get     goods it brings   \
##   joy     cheers the kampung | these count once a day for each building
##   card    "tale": a page for the kampung's book, if there is one left to tell
##   play    "wau", "congkak": it is played with one's own hands (Play) instead of watched; secs is then only the longest it may last
##   do      "serve": a meal or a cup from the place's own shelves; "trade": opens the ship's bargains; "about": the culture card;
##           "dress": the sets of clothes of the cloth stall; "crew": a talk with whoever works there; "draw" / "pour": water for one's own house jar (HomeWater)

## Conditions. The ones in HIDE are about who one is: the deed is then not shown at all. The others show it greyed out, with the reason.
const WHEN := ["work", "crew", "day", "evening", "ship", "dry", "lvl2", "lvl3", "drinks", "adult", "child", "own", "jar", "water", "dresses", "cloth"]
const HIDE := ["drinks", "adult", "child", "own", "jar", "water", "dresses"]   # (jar: their own house jar has room and there is water here; water: home with a full vessel)

const MOST := 8             # deeds shown for one building
const DRESS := ["jalan", "laluan", "pagar", "gate"]   # ground and borders: nothing to do there

## The kinds of building whose nature kind_of() cannot read off the data.
const KIND := {
	"warung": "stall", "balai": "hall", "istana": "court", "pelita": "lamp", "lampu": "lamp", "bangku": "seat", "kelapa": "tree", "pokok": "tree",
	"pokok_hujan": "tree", "kolam": "pond", "kolam_teratai": "pond", "gerai": "goods", "pelabuhan": "port",
}

## What can be done at every building that is not a decoration, whatever its kind, the ones still to come included.
const EVERY := [
	{"id": "crew", "icon": "chat", "name": ["跟这里的人聊聊", "Talk with who works here", "Berbual dengan pekerja di sini"], "anim": "talk", "do": "crew", "when": ["crew"], "say": []},
	{"id": "sweep", "icon": "home", "name": ["帮忙扫地", "Sweep up", "Tolong menyapu"], "anim": "sweep", "secs": 8, "joy": 0.1, "say": [
		["扫得干干净净，看着就舒服。", "Swept clean, and a pleasure to look at.", "Bersih berkilat, sedap mata memandang."]]},
]

const KINDS := {
	"house": [
		{"id": "pour", "icon": "air", "name": ["倒进水缸", "Pour", "Tuang"], "anim": "water_pour", "secs": 5.3, "do": "pour", "when": ["water"], "say": [
			["水缸又添了水，够家里用上一阵。", "The jar is fuller again: enough for the house for a while.", "Tempayan bertambah isinya: cukup untuk seisi rumah buat seketika."]]},
		{"id": "call", "icon": "home", "name": ["敲门问好", "Call at the door", "Beri salam di pintu"], "anim": "wave", "secs": 5, "sound": "creak", "say": [
			["“进来坐，别客气！”屋里传来笑声。", "“Come in, come in!” There is laughter inside.", "“Masuklah, jangan malu!” Terdengar gelak ketawa di dalam."],
			["邻居从窗口探出头来，跟你聊了几句。", "A neighbour leans out of the window for a chat.", "Jiran menjenguk dari tingkap lalu berbual sebentar."]]},
		{"id": "sweep", "icon": "home", "name": ["帮忙扫院子", "Sweep the yard", "Tolong sapu halaman"], "anim": "sweep", "secs": 9, "joy": 0.2, "say": [
			["院子干干净净，主人直说谢谢。", "The yard is spotless, and the family cannot thank you enough.", "Halaman bersih berkilat. Tuan rumah tak henti-henti berterima kasih."]]},
		{"id": "rest", "icon": "bed", "name": ["在家歇一歇", "Rest at home", "Berehat di rumah"], "anim": "doze", "secs": 10, "seat": "floor", "when": ["own"], "say": [
			["还是自己的家最舒服。", "There is no place like your own house.", "Rumah sendiri juga yang paling selesa."]]},
	],
	"stall": [
		{"id": "meal", "icon": "makanan", "name": ["坐下吃饭", "Sit down to a meal", "Duduk makan"], "anim": "eat", "secs": 13, "spot": "eat", "do": "serve", "when": ["work"], "joy": 0.2, "say": [
			["热腾腾的一盘，吃得真满足。", "A hot plateful, and every bite was good.", "Sepinggan nasi panas, puas sungguh makan."],
			["汤头真香，差点连碗都想舔干净。", "The gravy was so good you nearly licked the bowl.", "Kuahnya sedap sampai hampir menjilat mangkuk."]]},
		{"id": "watch", "icon": "fire", "name": ["看厨师做菜", "Watch the cook", "Tengok tukang masak"], "anim": "watch", "secs": 8, "when": ["work"], "say": [
			["锅里吱吱响，香味飘得好远。", "The pan sizzles and the smell carries down the lane.", "Kuali berdesir, baunya sampai ke hujung lorong."]]},
	],
	"shop": [
		{"id": "browse", "icon": "eye", "name": ["看看货", "Look over the goods", "Lihat-lihat barang"], "anim": "point", "secs": 7, "when": ["work"], "say": [
			["东西真不少，看得眼花了。", "So much to see that your eyes swim.", "Banyak betul barangnya, sampai rambang mata."]]},
		{"id": "buy", "icon": "coin", "name": ["讨价还价", "Haggle for something", "Tawar-menawar"], "anim": "haggle", "secs": 9, "when": ["work"], "pay": {"emas": 3}, "joy": 0.3, "sound": "coin", "say": [
			["你说一句，我让一点，两个人都笑了。", "You name a price, they shave a little, and both of you end up laughing.", "Kau tawar, dia kurangkan sikit, akhirnya dua-dua ketawa."],
			["买到一样小东西，刚好可以送人。", "A little something, just right for a present.", "Dapat barang kecil, elok dibuat hadiah."]]},
	],
	"goods": [
		{"id": "browse", "icon": "eye", "name": ["看看小摊", "Look at the stall", "Tengok gerai"], "anim": "point", "secs": 7, "say": [
			["小东西摆得整整齐齐，样样都可爱。", "Little things in tidy rows, each as pretty as the next.", "Barang kecil tersusun rapi, semuanya comel."]]},
	],
	"show": [
		{"id": "watch", "icon": "fun", "name": ["买票看戏", "Buy a seat for the show", "Beli tiket, tonton persembahan"], "anim": "watch", "secs": 14, "seat": "floor", "pay": {"emas": 3}, "joy": 0.5, "say": [
			["看得入了神，回过头来才发现天色都变了。", "You were so caught up in it that the light changed without your noticing.", "Leka betul menonton, sedar-sedar cahaya di luar sudah berubah."],
			["好人赢了，全场拍手叫好！", "The good ones won, and the whole place cheered!", "Orang baik menang, semua penonton bersorak!"]]},
		{"id": "clap", "icon": "smile", "name": ["拍手叫好", "Clap and cheer", "Tepuk dan sorak"], "anim": "cheer", "secs": 6, "sound": "clap", "say": [
			["你一带头，大家都跟着拍起手来。", "You start it, and soon everybody is clapping along.", "Kau mulakan, sekejap lagi semua orang ikut bertepuk."]]},
		{"id": "backstage", "icon": "chat", "name": ["到后台看看", "Peep behind the scenes", "Jenguk belakang pentas"], "anim": "talk", "secs": 8, "when": ["work"], "say": [
			["原来后面有这么多人在忙！", "Who knew it took so many hands behind the curtain!", "Rupa-rupanya ramai yang sibuk di belakang tabir!"]]},
	],
	"guide": [
		{"id": "ask", "icon": "chat", "name": ["问问有什么好玩", "Ask what there is to see", "Tanya tempat menarik"], "anim": "listen", "secs": 8, "say": [
			["“先去水边，再去市集，傍晚一定要看灯影。”", "“First the waterside, then the market, and do not miss the lights at dusk.”", "“Mula-mula tepi air, lepas itu pasar, dan jangan lepaskan cahaya waktu senja.”"]]},
		{"id": "map", "icon": "map", "name": ["看甘榜地图", "Study the map", "Lihat peta kampung"], "anim": "study", "secs": 7, "card": "tale", "say": [
			["原来我们的甘榜，还有这么多没去过的角落。", "There are corners of our own kampung you have never seen.", "Rupanya masih banyak sudut kampung ini yang belum dijejaki."]]},
		{"id": "welcome", "icon": "people", "name": ["招呼客人", "Welcome the visitors", "Sambut pelawat"], "anim": "wave", "secs": 8, "joy": 0.4, "say": [
			["远方来的客人笑着跟你学说一句“你好”。", "Visitors from far away learn to say hello from you, smiling.", "Tetamu dari jauh belajar menyebut salam daripadamu sambil tersenyum."]]},
		{"id": "keepsake", "icon": "gift", "name": ["买件纪念品", "Buy a keepsake", "Beli cenderamata"], "anim": "haggle", "secs": 7, "pay": {"emas": 5}, "joy": 0.3, "sound": "coin", "say": [
			["小小一件，看见它就想起甘榜。", "A small thing, but it will always bring the kampung to mind.", "Kecil sahaja, tetapi melihatnya teringat akan kampung."]]},
	],
	"craft": [
		{"id": "watch", "icon": "eye", "name": ["看师傅干活", "Watch them at work", "Tengok tukang bekerja"], "anim": "watch", "secs": 8, "when": ["work"], "say": [
			["一双手又快又稳，看着就佩服。", "Such quick, steady hands. It is a pleasure to watch.", "Tangannya laju dan cermat. Kagum melihatnya."]]},
		{"id": "ask", "icon": "chat", "name": ["请教手艺", "Ask how it is done", "Bertanya tentang kerja tangan"], "anim": "listen", "secs": 8, "when": ["work"], "say": [
			["“没什么诀窍，就是天天做。”师傅笑着说。", "“No secret to it. You just do it every day.”", "“Tiada rahsia. Buat setiap hari, itu sahaja,” katanya sambil senyum."]]},
	],
	"field": [
		{"id": "look", "icon": "eye", "name": ["看看长得怎样", "See how it is coming on", "Tengok hasilnya"], "anim": "check_padi", "secs": 7, "say": [
			["长得真好，今年不愁。", "Coming on well. No worries this year.", "Subur betul. Tahun ini tak perlu risau."]]},
		{"id": "ask", "icon": "chat", "name": ["问问收成", "Ask about the season", "Tanya tentang hasil"], "anim": "listen", "secs": 7, "when": ["work"], "say": [
			["“老天帮忙，人也勤快，就有收成。”", "“Good weather and willing hands, that is all it takes.”", "“Cuaca elok dan tangan rajin, adalah hasilnya.”"]]},
	],
	"learn": [
		{"id": "lesson", "icon": "learn", "name": ["坐下听课", "Sit in on a lesson", "Ikut belajar"], "anim": "study", "secs": 11, "seat": "floor", "when": ["work"], "card": "tale", "joy": 0.2, "say": [
			["今天又学到一样新东西。", "You learned something new today.", "Hari ini dapat satu ilmu baru."]]},
		{"id": "teach", "icon": "book", "name": ["给孩子讲故事", "Tell the children a story", "Bercerita kepada budak-budak"], "anim": "teach", "secs": 10, "when": ["work", "adult"], "joy": 0.4, "say": [
			["“后来呢？后来呢？”孩子们不肯让你走。", "“And then? And then?” The children will not let you go.", "“Lepas itu? Lepas itu?” Budak-budak tak mahu melepaskanmu."]]},
	],
	"heal": [
		{"id": "tea", "icon": "health", "name": ["喝杯草药茶", "Drink a cup of herb tea", "Minum teh herba"], "anim": "drink", "secs": 7, "when": ["work"], "say": [
			["苦苦的，喝下去整个人都暖了。", "Bitter, but it warms you right through.", "Pahit, tetapi badan terasa hangat."]]},
		{"id": "comfort", "icon": "heart", "name": ["探望病人", "Look in on the sick", "Ziarah orang sakit"], "anim": "talk", "secs": 9, "joy": 0.4, "say": [
			["有人来说说话，病也好得快些。", "A little company, and one is well all the sooner.", "Ada orang datang berbual, cepatlah sembuh."]]},
	],
	"worship": [
		{"id": "sweep", "icon": "faith", "name": ["打扫院子", "Sweep the yard", "Menyapu halaman"], "anim": "sweep", "secs": 9, "joy": 0.3, "say": [
			["落叶扫成一堆，院子里安安静静。", "The leaves are in a neat pile and the yard is peaceful.", "Daun kering sudah dilonggokkan. Halaman tenang sahaja."]]},
		{"id": "help", "icon": "gift", "name": ["帮忙准备过节", "Help make ready for the feast", "Bantu persiapan perayaan"], "anim": "hang", "secs": 9, "joy": 0.3, "say": [
			["大家一起动手，不一会儿就布置好了。", "With everyone lending a hand it is soon done.", "Ramai-ramai buat, sekejap sahaja siap."]]},
	],
	"rest": [
		{"id": "tidy", "icon": "tree", "name": ["清理小路", "Tidy the path", "Bersihkan laluan"], "anim": "sweep", "secs": 9, "joy": 0.2, "say": [
			["小路干净了，来的人都好走。", "The path is clear for whoever comes next.", "Laluan sudah bersih, senang orang datang."]]},
		{"id": "quiet", "icon": "heart", "name": ["静静站一会儿", "Stand quietly a while", "Berdiri diam seketika"], "anim": "idle", "secs": 8, "say": [
			["风轻轻吹过。你想起了从前的人。", "A light wind passes. You think of those who came before.", "Angin bertiup perlahan. Teringat orang-orang dahulu."]]},
	],
	"store": [
		{"id": "count", "icon": "box", "name": ["帮忙点货", "Help count the stock", "Tolong kira stok"], "anim": "count", "secs": 8, "joy": 0.2, "say": [
			["一袋、两袋、三袋……数目都对。", "One sack, two sacks, three… and it all adds up.", "Seguni, dua guni, tiga… semuanya cukup."]]},
		{"id": "sweep", "icon": "home", "name": ["扫扫地上的米", "Sweep up spilt grain", "Sapu beras tumpah"], "anim": "sweep", "secs": 8, "say": [
			["扫起一小把，正好喂鸡。", "A small handful, just enough for the hens.", "Dapat segenggam, cukup untuk ayam."]]},
	],
	"guard": [
		{"id": "drill", "icon": "shield", "name": ["跟着练两招", "Join the drill", "Ikut berlatih"], "anim": "silat", "secs": 9, "sound": "silat_drum", "joy": 0.2, "say": [
			["出了一身汗，精神多了！", "You work up a sweat and feel the better for it!", "Berpeluh-peluh, tetapi badan segar!"]]},
		{"id": "thanks", "icon": "heart", "name": ["慰劳守卫", "Thank the guards", "Ucap terima kasih kepada pengawal"], "anim": "talk", "secs": 6, "say": [
			["“有我们在，你们放心睡。”", "“Sleep soundly. We are here.”", "“Tidurlah lena. Kami ada.”"]]},
	],
	"tavern": [
		{"id": "cup", "icon": "tuak", "name": ["喝一杯", "Have a cup", "Minum secawan"], "anim": "drink", "secs": 11, "spot": "pub", "do": "serve", "when": ["adult", "drinks", "work"], "joy": 0.2, "say": [
			["举杯，祝大家平安！", "Cups up, and good health to all!", "Angkat cawan, semoga semua sejahtera!"]]},
		{"id": "news", "icon": "chat", "name": ["在门口听听消息", "Hear the news at the door", "Dengar khabar di pintu"], "anim": "listen", "secs": 7, "say": [
			["海上的风、谁家的喜事，都在这里先说开。", "The wind at sea, whose wedding is next: it is all told here first.", "Angin di laut, siapa nak kahwin: semuanya diceritakan di sini dahulu."]]},
	],
	"hall": [
		{"id": "meet", "icon": "people", "name": ["跟大家聊聊", "Join the talk on the square", "Berbual di dataran"], "anim": "talk", "secs": 9, "spot": "square", "joy": 0.2, "say": [
			["东家长西家短，说说笑笑就过了半天。", "A bit of gossip and a lot of laughing, and there goes half the day.", "Berbual dan bergurau, tahu-tahu dah separuh hari."]]},
		{"id": "sweep", "icon": "home", "name": ["帮忙收拾会堂", "Tidy the hall", "Kemaskan balai"], "anim": "sweep", "secs": 8, "joy": 0.2, "say": [
			["收拾好了，今晚可以热闹一场。", "All tidy, and ready for a lively evening.", "Dah kemas, malam ini boleh berkumpul."]]},
		{"id": "sing", "icon": "music", "name": ["唱一首歌", "Sing a song", "Nyanyi sebuah lagu"], "anim": "sing", "secs": 10, "when": ["evening"], "joy": 0.4, "say": [
			["唱到一半，全场都跟着唱了。", "Halfway through, the whole square joins in.", "Belum habis lagu, semua sudah ikut menyanyi."]]},
	],
	"court": [
		{"id": "audience", "icon": "hero", "name": ["求见，说说村里的事", "Ask for an audience", "Menghadap di istana"], "anim": "bow_low", "secs": 8, "when": ["day"], "joy": 0.4, "say": [
			["“说得有理，我们会放在心上。”", "“Well said. We shall bear it in mind.”", "“Benar katamu. Akan kami ingat.”"],
			["大人问起你家里的事，还记得你的名字。", "They ask after your family, and even remember your name.", "Baginda bertanya khabar keluargamu, malah ingat namamu."]]},
		{"id": "admire", "icon": "eye", "name": ["看雕花的屋檐", "Admire the carved eaves", "Kagumi ukiran bumbung"], "anim": "look_up", "secs": 7, "say": [
			["一层叠一层，越看越仔细。", "Tier upon tier, and finer the longer you look.", "Bertingkat-tingkat, makin dilihat makin halus."]]},
	],
	"port": [
		{"id": "trade", "icon": "trade", "name": ["跟船长谈买卖", "Bargain with the captain", "Berunding dengan nakhoda"], "anim": "haggle", "secs": 6, "when": ["ship"], "do": "trade", "say": [
			["船长请你上前，看看他带来的货。", "The captain waves you over to see what he has brought.", "Nakhoda memanggilmu melihat barang yang dibawanya."]]},
		{"id": "captain", "icon": "map", "name": ["听船长讲远方", "Hear of far-off places", "Dengar cerita negeri jauh"], "anim": "listen", "secs": 9, "when": ["ship"], "card": "tale", "joy": 0.2, "say": [
			["“那边的海，晚上会发光。”", "“In those waters the sea itself shines at night.”", "“Di sana, laut bercahaya pada waktu malam.”"]]},
		{"id": "sea", "icon": "eye", "name": ["看海，等船", "Watch for a sail", "Tunggu kapal"], "anim": "look_up", "secs": 8, "say": [
			["海平线上，好像有一点白帆。", "Is that a speck of white sail on the skyline?", "Di kaki langit, seakan ada layar putih."]]},
	],
	"garden": [
		{"id": "smell", "icon": "smile", "name": ["闻闻花香", "Smell the flowers", "Hidu bau bunga"], "anim": "squat", "secs": 6, "say": [
			["香气淡淡的，心也静下来了。", "A faint sweet scent, and your mind grows still.", "Harum lembut, hati pun tenang."]]},
		{"id": "water", "icon": "air", "name": ["浇浇水", "Water the plants", "Siram pokok"], "anim": "water_plants", "secs": 8, "joy": 0.1, "say": [
			["叶子上挂着水珠，绿得发亮。", "Drops hang on the leaves, bright green.", "Titis air di daun, hijau berkilau."]]},
	],
	"tree": [
		{"id": "shade", "icon": "tree", "name": ["树下乘凉", "Rest in the shade", "Berteduh di bawah pokok"], "anim": "doze", "secs": 9, "seat": "floor", "say": [
			["风从树叶间吹来，差点睡着了。", "The breeze comes through the leaves and you nearly drop off.", "Angin bertiup di celah daun, hampir terlelap."]]},
		{"id": "look", "icon": "eye", "name": ["抬头看看", "Look up into the leaves", "Dongak ke atas"], "anim": "look_up", "secs": 6, "say": [
			["一只小鸟跳来跳去，正看着你。", "A small bird hops about, looking straight at you.", "Seekor burung kecil melompat-lompat, memandangmu."]]},
	],
	"pond": [
		{"id": "fish", "icon": "ikan", "name": ["看鱼", "Watch the fish", "Tengok ikan"], "anim": "squat", "secs": 8, "say": [
			["鱼儿游过来，以为有东西吃。", "The fish swim up, hoping for something to eat.", "Ikan datang berenang, sangkakan ada makanan."]]},
		{"id": "feed", "icon": "food", "name": ["喂鱼", "Feed the fish", "Beri ikan makan"], "anim": "feed", "secs": 8, "pay": {"padi": 1}, "joy": 0.1, "say": [
			["水面上一下子热闹起来！", "All at once the water is alive!", "Air terus berkocak meriah!"]]},
	],
	"statue": [
		{"id": "look", "icon": "eye", "name": ["走近看看", "Take a closer look", "Lihat dekat-dekat"], "anim": "look_up", "secs": 7, "say": [
			["做得真细，连小地方都不马虎。", "Such fine work, right down to the small parts.", "Halus betul buatannya, sampai ke bahagian kecil."]]},
		{"id": "polish", "icon": "star", "name": ["擦擦干净", "Give it a polish", "Gilap sikit"], "anim": "wash", "secs": 8, "joy": 0.1, "say": [
			["擦过以后，亮得可以照人。", "Now you can almost see your face in it.", "Dah digilap, berkilat macam cermin."]]},
	],
	"lamp": [
		{"id": "trim", "icon": "fire", "name": ["加油点灯", "Trim the lamp", "Pasang pelita"], "anim": "lamp_up", "secs": 6, "joy": 0.1, "say": [
			["灯亮了，走夜路的人就安心了。", "It burns bright. Whoever comes by tonight will be glad.", "Pelita menyala. Senanglah orang berjalan malam."]]},
	],
	"seat": [
		{"id": "rest", "icon": "sit", "name": ["坐一会儿", "Sit a while", "Duduk sekejap"], "anim": "idle", "secs": 9, "seat": "stool", "say": [
			["看着人来人往，什么也不用想。", "Watching people go by, with nothing to think about.", "Melihat orang lalu-lalang, tak perlu fikir apa-apa."]]},
	],
	"look": [
		{"id": "look", "icon": "eye", "name": ["四处看看", "Look around", "Lihat sekeliling"], "anim": "look_up", "secs": 7, "say": [
			["走近一看，还真有意思。", "Up close it is more interesting than you thought.", "Bila dekat, menarik juga rupanya."]]},
		{"id": "ask", "icon": "chat", "name": ["问问这里的事", "Ask about the place", "Tanya tentang tempat ini"], "anim": "listen", "secs": 7, "when": ["work"], "say": [
			["“有空常来！”这里的人笑着说。", "“Come again any time!” they say, smiling.", "“Datanglah selalu!” kata mereka sambil senyum."]]},
	],
}

## What is special to one building, shown before the deeds of its kind.
const AT := {
	# ---- homes, water, stores ----
	"rumah_panjang": [
		{"id": "ruai", "icon": "people", "name": ["在长廊坐坐", "Sit on the long gallery", "Duduk di ruai"], "anim": "talk", "secs": 10, "seat": "floor", "joy": 0.2, "say": [
			["一条长廊，住着一整个大家庭。", "One long gallery, and a whole great family along it.", "Satu ruai panjang, satu keluarga besar."]]},
		{"id": "weave", "icon": "decor", "name": ["学织布", "Learn to weave", "Belajar menenun"], "anim": "weave", "secs": 9, "seat": "floor", "sound": "loom", "say": [
			["织错了三根线，老人家还是夸你。", "Three threads wrong, and still the old weaver praises you.", "Tersilap tiga benang, orang tua tetap memuji."]]},
	],
	"perigi": [
		{"id": "fetch", "icon": "air", "name": ["打水回家", "Fetch water", "Ambil air"], "anim": "water_draw", "secs": 16.6, "at": [HomeWater.RIM.x, HomeWater.RIM.y, HomeWater.RIM_TURN], "do": "draw", "when": ["jar"], "sound": "water_draw", "say": [
			["水装满了。带回家，倒进门前的水缸。", "The vessel is full. Carry it home and pour it into the jar by your steps.", "Bekas sudah penuh. Bawa pulang dan tuang ke dalam tempayan di tepi tangga."]]},
		{"id": "drink", "icon": "air", "name": ["喝口井水", "Drink from the well", "Minum air perigi"], "anim": "drink", "secs": 6, "sound": "water_draw", "say": [
			["又清又凉，一口就解渴。", "Clear and cold. One mouthful is enough.", "Jernih dan sejuk, seteguk pun hilang dahaga."]]},
		{"id": "gossip", "icon": "chat", "name": ["听井边闲话", "Hear the talk at the well", "Dengar cerita di perigi"], "anim": "listen", "secs": 8, "say": [
			["谁家的鸡跑了，谁家要办喜事，这里全知道。", "Whose hen got out, who is to be married: the well knows all.", "Ayam siapa terlepas, siapa nak kahwin: semua orang di perigi tahu."]]},
	],
	"istana": [
		{"id": "news", "icon": "people", "name": ["听听告示", "Hear the news read out", "Dengar pengumuman"], "anim": "listen", "secs": 8, "when": ["day"], "joy": 0.1, "say": [
			["今天的告示：大家同心，日子平安。", "Today's news: all pull together, and all is well.", "Pengumuman hari ini: semua sehati, semuanya aman."]]},
		{"id": "gong", "icon": "music", "name": ["敲锣报时", "Beat the gong for the hour", "Palu gong tanda waktu"], "anim": "gong_beat", "secs": 5, "sound": "gong_phrase", "joy": 0.2, "say": [
			["锣声一响，整个甘榜都听见了。", "One stroke, and the whole kampung hears it.", "Sekali palu, seluruh kampung mendengar."]]},
	],
	"gudang": [],
	# ---- food ----
	"sawah": [
		{"id": "scare", "icon": "fun", "name": ["赶小鸟", "Chase off the birds", "Halau burung"], "anim": "shout", "secs": 6, "joy": 0.1, "say": [
			["呼啦一声，小鸟全飞走了！", "With a great whirr they are all gone!", "Berdesup, semua burung terbang!"]]},
	],
	"ladang": [
		{"id": "taste", "icon": "cili", "name": ["尝一颗辣椒", "Dare to taste a chilli", "Cuba rasa cili"], "anim": "taste", "secs": 6, "say": [
			["辣！辣！快拿水来！", "Hot! Hot! Water, quick!", "Pedas! Pedas! Cepat, air!"]]},
	],
	"jeti": [
		{"id": "fish", "icon": "ikan", "name": ["钓鱼", "Fish from the jetty", "Memancing"], "anim": "fish", "secs": 14, "get": {"ikan": 3}, "joy": 0.2, "say": [
			["钓到了！还是一条大的。", "Got one, and a big one too!", "Dapat! Besar pula tu."],
			["等了好久，总算有鱼上钩。", "It took a while, but at last one bites.", "Lama menunggu, akhirnya ada yang mengena."]]},
		{"id": "mend", "icon": "worker", "name": ["帮忙补网", "Help mend a net", "Tolong baiki jala"], "anim": "net_mend", "secs": 9, "seat": "floor", "joy": 0.2, "say": [
			["一个结，再一个结，网又好用了。", "One knot, then another, and the net is good again.", "Satu simpul, satu lagi, jala elok semula."]]},
	],
	"pemburu": [
		{"id": "tracks", "icon": "eye", "name": ["学看脚印", "Learn to read tracks", "Belajar baca jejak"], "anim": "squat", "secs": 8, "say": [
			["“这是鹿，那是山猪。要看深浅。”", "“This is deer, that is boar. Look how deep it goes.”", "“Ini rusa, itu babi hutan. Tengok dalamnya jejak.”"]]},
	],
	"kandang": [
		# (in the yard, with the buffalo itself: PenBeast brings it to whoever does these)
		{"id": "feed", "icon": "padi", "name": ["喂水牛", "Feed the buffalo", "Beri kerbau makan"], "anim": "pen_feed", "at": [1.34, 1.47, 45], "secs": 8, "joy": 0.2, "say": [
			["它从你手里一口一口地把草扯过去，慢慢地嚼。", "It pulls the grass from your hand a mouthful at a time, and chews it slowly.", "Ia menarik rumput dari tanganmu sesuap demi sesuap, lalu mengunyah perlahan-lahan."]]},
		{"id": "pat", "icon": "heart", "name": ["摸摸水牛", "Pat the buffalo", "Usap kerbau"], "anim": "pen_pat", "at": [1.34, 1.47, 45], "secs": 6, "sound": "buffalo", "say": [
			["它甩甩尾巴，好像很喜欢你。", "It swishes its tail. It seems to like you.", "Ia mengibas ekor, macam suka padamu."]]},
	],
	"kebun": [
		{"id": "smell", "icon": "rempah", "name": ["闻闻香料", "Smell the spices", "Hidu rempah"], "anim": "taste", "secs": 6, "say": [
			["胡椒让你打了个大喷嚏！", "The pepper gives you a mighty sneeze!", "Lada membuatmu bersin kuat!"]]},
	],
	"balak": [
		{"id": "carve", "icon": "kayu", "name": ["刻个小木鸟", "Carve a little bird", "Ukir burung kecil"], "anim": "carve", "secs": 9, "seat": "floor", "say": [
			["有点像鸟，也有点像鱼。", "It looks a little like a bird, and a little like a fish.", "Macam burung, macam ikan pun ada."]]},
	],
	# ---- crafts and trade ----
	"lombong": [
		{"id": "pan", "icon": "timah", "name": ["试试淘锡", "Try your hand at panning", "Cuba mendulang"], "anim": "pan", "secs": 10, "joy": 0.2, "say": [
			["盘底闪了一下，是锡米！", "A glint at the bottom of the pan: tin!", "Ada kilauan di dasar dulang: bijih timah!"]]},
	],
	"bangsal": [
		{"id": "adze", "icon": "tarah", "name": ["试试用手斧削木", "Try the adze", "Cuba menarah"], "anim": "adze_dress", "secs": 7.2, "when": ["work", "adult"], "joy": 0.2, "say": [
			["木片飞起来，木面越削越平。", "Chips fly, and the face comes up flat and pale.", "Tatal berterbangan, permukaannya makin rata."],
			["“手腕放松，让斧头自己落。”", "“Loose wrists. Let the blade fall by itself.”", "“Lembutkan pergelangan. Biar mata beliung jatuh sendiri.”"]]},
		{"id": "frame", "icon": "build", "name": ["看看榫卯怎么接", "See how a joint is made", "Lihat cara tanggam dipasang"], "anim": "watch", "secs": 7, "say": [
			["一颗钉子也没有，摇都摇不动。", "Not one nail in it, and it does not move a hair.", "Sebatang paku pun tiada, tetapi tak bergoyang langsung."]]},
	],
	"busut": [
		{"id": "warm", "icon": "fire", "name": ["看看冒烟的炭堆", "Watch the mound smoke", "Tengok busut berasap"], "anim": "watch", "secs": 7, "say": [
			["土堆摸上去暖暖的，烟从顶上细细地冒。", "The earth is warm to the hand, and a thin smoke rises from the crown.", "Tanahnya suam, dan asap nipis naik dari puncak."],
			["“烟发蓝，就快烧好了。”", "“When the smoke turns blue, it is nearly done.”", "“Bila asap jadi biru, hampir masaklah arangnya.”"]]},
		{"id": "pat", "icon": "arang", "name": ["帮忙拍实泥土", "Help beat the earth down", "Tolong tepuk tanah"], "anim": "tend_mound", "secs": 8, "when": ["work", "adult"], "joy": 0.2, "say": [
			["拍一下，补一把土，一丝火都不让它透出来。", "A slap, a handful of earth: not a tongue of flame gets out.", "Tepuk, tambah tanah: api tak dapat menjilat keluar."]]},
	],
	"pondok_serat": [
		{"id": "beat", "icon": "serat", "name": ["帮忙捶树皮", "Help beat the bark", "Tolong pukul kulit kayu"], "anim": "beat_bark", "secs": 8, "when": ["work", "adult"], "joy": 0.2, "say": [
			["咚、咚、咚，窄窄的树皮越捶越宽。", "Thump, thump, thump: the narrow strip grows wide and soft.", "Tum, tum, tum: kulit yang sempit makin lebar dan lembut."]]},
		{"id": "touch", "icon": "eye", "name": ["摸摸晾着的纤维", "Feel the drying fibre", "Rasa serat yang dijemur"], "anim": "watch", "secs": 6, "say": [
			["又细又韧，像一把浅色的长发。", "Fine and strong, like a tress of pale hair.", "Halus tetapi liat, macam rambut yang cerah."]]},
		{"id": "comb", "icon": "tree", "name": ["试试刮叶取丝", "Try combing a leaf", "Cuba menyikat daun"], "anim": "comb_fibre", "secs": 8, "seat": "side", "when": ["work"], "joy": 0.1, "say": [
			["绿色的叶肉刮掉了，剩下一缕白丝。", "The green comes away and leaves a skein of white.", "Hijaunya tanggal, tinggal seurat serat putih."]]},
	],
	"tenun": [
		{"id": "wheel", "icon": "kain", "name": ["试试纺线", "Try the spinning wheel", "Cuba memintal"], "anim": "spin_wheel", "secs": 8, "seat": "side", "when": ["work"], "joy": 0.2, "say": [
			["线断了三次，第四次终于拉长了。", "It broke three times. The fourth time it ran out long and even.", "Tiga kali putus. Kali keempat, barulah panjang dan rata."]]},
		{"id": "loom", "icon": "eye", "name": ["看人织布", "Watch the loom", "Tengok orang menenun"], "anim": "watch", "secs": 7, "say": [
			["腰往后一靠，满架的线一齐绷直。", "The weaver leans back and every thread goes taut at once.", "Penenun bersandar, semua benang tegang serentak."],
			["梭子过去，木刀打两下，布又长了一线。", "The shuttle passes, the sword beats twice, and the cloth is one thread longer.", "Torak lalu, belera dihentak dua kali, kain panjang seurat lagi."]]},
		{"id": "wind", "icon": "serat", "name": ["帮忙搓线", "Help twist yarn", "Tolong pintal benang"], "anim": "twist_yarn", "secs": 8, "seat": "floor", "when": ["work"], "joy": 0.1, "say": [
			["在腿上一搓，散散的纤维就成了线。", "One roll along the thigh, and loose fibre is yarn.", "Digolek di paha, serat yang longgar jadi benang."]]},
	],
	"celup": [
		{"id": "indigo", "icon": "kain_celup", "name": ["看蓝靛变色", "Watch the indigo turn", "Lihat tarum bertukar warna"], "anim": "watch", "secs": 7, "say": [
			["刚出缸是绿的，一口气的工夫就蓝了。", "It leaves the jar green, and in a few breaths it is blue.", "Keluar dari tempayan hijau, sekejap sahaja sudah biru."]]},
		{"id": "stir", "icon": "air", "name": ["帮忙搅染缸", "Help stir a jar", "Tolong kacau tempayan"], "anim": "stir_dye", "secs": 8, "when": ["work", "adult"], "joy": 0.2, "say": [
			["慢慢搅，别起太多泡，颜色才匀。", "Slow and round, without too much froth, and the colour takes evenly.", "Kacau perlahan, jangan banyak buih, baru rata warnanya."]]},
		{"id": "hang", "icon": "fun", "name": ["帮忙晾布", "Help hang the cloth", "Tolong sidai kain"], "anim": "hang_dyed", "secs": 8, "when": ["work"], "joy": 0.2, "say": [
			["一排红蓝褐的布，在风里轻轻地摆。", "A row of red, blue and brown, stirring in the wind.", "Sebaris merah, biru dan perang, beralun ditiup angin."]]},
	],
	"zirah": [
		{"id": "lace", "icon": "baju_kulit", "name": ["看藤条穿过甲片", "Watch the rattan go through", "Tengok rotan dijalin"], "anim": "watch", "secs": 7, "say": [
			["藤条穿过去，拉紧，再穿下一片。", "Through goes the rattan, pulled tight, and on to the next plate.", "Rotan dijalin, ditarik ketat, lalu ke keping berikutnya."],
			["“太紧，举不起手；太松，挡不住。”", "“Too tight and you can't lift an arm. Too loose and it's no use.”", "“Ketat sangat, tangan tak terangkat. Longgar sangat, tak berguna.”"]]},
		{"id": "shields", "icon": "shield", "name": ["数一数晾着的盾", "Count the shields drying", "Kira perisai yang dijemur"], "anim": "count", "secs": 6, "joy": 0.2, "say": [
			["藤盾晾在架上，一圈一圈，像水里的波纹。", "The rattan shields dry in a row, ring upon ring, like ripples on a pond.", "Perisai rotan dijemur sebaris, bulat demi bulat, macam riak air."]]},
	],
	"relau": [
		{"id": "glow", "icon": "fire", "name": ["看看炉口的火", "Watch the furnace breathe", "Tengok relau bernafas"], "anim": "watch", "secs": 7, "say": [
			["风箱压一下，炉口就亮一下。", "Each stroke of the bellows, and the mouth of the furnace brightens.", "Setiap hembusan puputan, mulut relau bertambah terang."],
			["“火色发白，锡就化了。”", "“When the fire turns white, the tin runs.”", "“Bila api jadi putih, timah pun cair.”"]]},
		{"id": "blocks", "icon": "timah", "name": ["数一数锡块", "Count a bundle of blocks", "Kira seberkas jongkong"], "anim": "count", "secs": 7, "joy": 0.2, "say": [
			["一、二、三……十块一捆，用藤条扎紧。", "One, two, three … ten to a bundle, bound with rattan.", "Satu, dua, tiga … sepuluh seberkas, diikat rotan."]]},
	],
	"tukang": [
		{"id": "keris", "icon": "keris", "name": ["看看新打的克里斯剑", "Admire a new keris", "Lihat keris baru"], "anim": "watch", "secs": 7, "say": [
			["刀身的花纹像流水一样。", "The pattern on the blade runs like water.", "Pamor pada bilahnya mengalir macam air."]]},
		{"id": "bellows", "icon": "fire", "name": ["帮忙拉风箱", "Work the bellows", "Tolong hembus api"], "anim": "smelt", "secs": 8, "sound": "bellows", "when": ["work", "adult"], "joy": 0.2, "say": [
			["炉火一下子旺了，师傅点点头。", "The fire leaps up and the smith nods.", "Api terus marak, tukang besi mengangguk."]]},
	],
	"lihing": [
		{"id": "taste", "icon": "tuak", "name": ["尝尝新酒", "Taste the new wine", "Rasa lihing baru"], "anim": "taste", "secs": 7, "when": ["adult", "drinks", "work"], "say": [
			["甜甜的，后劲可不小。", "Sweet, and stronger than it seems.", "Manis, tetapi kuat juga penangannya."]]},
	],
	"sinseh": [
		{"id": "pulse", "icon": "health", "name": ["请先生把把脉", "Have your pulse read", "Periksa nadi"], "anim": "listen", "secs": 8, "when": ["work"], "joy": 0.1, "say": [
			["“身体很好，就是晚上要早点睡。”", "“You are in good health. Only go to bed earlier.”", "“Badan sihat. Cuma tidurlah awal sedikit.”"]]},
		{"id": "drawers", "icon": "ubat", "name": ["认认药材", "Learn the herbs", "Kenali ubat-ubatan"], "anim": "point", "secs": 7, "sound": "drawer", "say": [
			["上百个小抽屉，每个味道都不同。", "A hundred little drawers, and no two smell alike.", "Beratus laci kecil, setiap satu lain baunya."]]},
	],
	"gerai_kain": [   # (in place of the haggling of every shop: a set of clothes of one's own, ClothStall)
		{"id": "buy", "icon": "garb", "name": ["挑一套新衣", "Choose new clothes", "Pilih baju baharu"], "anim": "mk_browse", "when": ["dresses", "work", "cloth"], "do": "dress", "say": []},
		{"id": "feel", "icon": "kain", "name": ["摸摸布料", "Feel the cloth", "Rasa kainnya"], "anim": "mk_browse", "secs": 7, "at": [1.3, 1.44, 180], "when": ["work"], "say": [
			["素布结实，染布鲜艳，细布滑得像水。", "The plain is stout, the dyed is bright, and the fine runs through your fingers like water.", "Yang polos tahan lasak, yang dicelup terang, yang halus licin bagai air."]]},
	],
	"kedai": [
		{"id": "kuih", "icon": "makanan", "name": ["尝块娘惹糕", "Try a Nyonya cake", "Rasa kuih Nyonya"], "anim": "eat", "secs": 7, "when": ["work"], "pay": {"emas": 2}, "joy": 0.2, "say": [
			["又软又香，吃了一块还想再吃。", "Soft and fragrant. One is not enough.", "Lembut dan wangi, sebiji tak cukup."]]},
		{"id": "beads", "icon": "decor", "name": ["看娘惹绣珠鞋", "Look at the beaded slippers", "Lihat kasut manik"], "anim": "show_cloth", "secs": 7, "say": [
			["一颗颗小珠子，绣出了一朵牡丹。", "Bead by tiny bead, a whole peony.", "Manik demi manik, jadilah sekuntum bunga peoni."]]},
	],
	"chetti": [
		{"id": "abacus", "icon": "coin", "name": ["学算账", "Learn to keep accounts", "Belajar kira-kira"], "anim": "count", "secs": 8, "sound": "abacus", "when": ["work"], "say": [
			["“进多少，出多少，都要写下来。”", "“What comes in, what goes out: write it all down.”", "“Berapa masuk, berapa keluar, semuanya mesti ditulis.”"]]},
	],
	"pasar": [
		{"id": "snack", "icon": "makanan", "name": ["边走边吃", "Eat your way round", "Makan sambil berjalan"], "anim": "eat", "secs": 8, "spot": "browse", "when": ["work"], "pay": {"emas": 2}, "joy": 0.3, "say": [
			["这摊尝一口，那摊尝一口，饱了！", "A bite here, a bite there, and you are full!", "Rasa sikit di sini, sikit di sana, kenyang!"]]},
		{"id": "sell", "icon": "worker", "name": ["帮忙叫卖", "Help cry the wares", "Tolong melaung jualan"], "anim": "shout", "secs": 7, "when": ["work"], "joy": 0.2, "sound": "vendor_call", "say": [
			["你一开口，客人都围过来了。", "One shout from you and the customers gather round.", "Sekali kau melaung, pelanggan terus berkerumun."]]},
	],
	# ---- the town ----
	"warung": [
		{"id": "tarik", "icon": "air", "name": ["学拉茶", "Learn to pull tea", "Belajar tarik teh"], "anim": "tarik", "secs": 9, "when": ["work"], "sound": "pour_tea", "joy": 0.2, "say": [
			["一半在杯里，一半在地上。大家笑坏了。", "Half in the cup, half on the floor. Everyone is in stitches.", "Separuh dalam cawan, separuh atas lantai. Semua orang gelak."]]},
	],
	"sekolah": [
		{"id": "read", "icon": "book", "name": ["看书", "Read a book", "Baca buku"], "anim": "study", "secs": 9, "seat": "floor", "sound": "page", "say": [
			["翻过一页又一页，忘了时间。", "Page after page, and the time slips by.", "Sehelai demi sehelai, sampai lupa masa."]]},
	],
	"tabib": [
		{"id": "herbs", "icon": "ubat", "name": ["帮忙捣草药", "Pound herbs", "Tumbuk herba"], "anim": "pestle", "secs": 8, "sound": "mortar", "joy": 0.2, "say": [
			["满手都是青草香。", "Your hands smell of green leaves.", "Tangan berbau daun segar."]]},
	],
	"hospital": [
		{"id": "linen", "icon": "bed", "name": ["帮忙晾被单", "Hang out the sheets", "Tolong sidai cadar"], "anim": "hang", "secs": 8, "joy": 0.3, "say": [
			["白被单在风里飘，看着就舒服。", "White sheets in the wind. It feels better already.", "Cadar putih ditiup angin, segar mata memandang."]]},
	],
	"balai": [],
	"kedai_tuak": [],
	"pelabuhan": [],
	# ---- places of worship and rest: help and good manners only; nobody plays at prayer here ----
	"masjid": [
		{"id": "mats", "icon": "faith", "name": ["帮忙晒席子", "Air the mats", "Jemur tikar"], "anim": "hang", "secs": 8, "joy": 0.3, "when": ["dry"], "say": [
			["席子晒得暖暖的，有太阳的味道。", "The mats are warm and smell of sunshine.", "Tikar hangat dan berbau matahari."]]},
	],
	"tokong": [
		{"id": "lantern", "icon": "decor", "name": ["帮忙挂灯笼", "Help hang the lanterns", "Tolong gantung tanglung"], "anim": "lamp_up", "secs": 8, "joy": 0.3, "say": [
			["一排红灯笼，在风里轻轻摇。", "A row of red lanterns sways in the breeze.", "Sebaris tanglung merah berayun ditiup angin."]]},
	],
	"kuil": [
		{"id": "garland", "icon": "decor", "name": ["帮忙串花", "Help string flowers", "Tolong karang bunga"], "anim": "ketupat_weave", "secs": 9, "seat": "floor", "joy": 0.3, "say": [
			["鸡蛋花一朵接一朵，满手都是香。", "Jasmine, bud by bud, until your hands are sweet with it.", "Bunga melur sekuntum demi sekuntum, harum tangan dibuatnya."]]},
	],
	"kaamatan": [
		{"id": "dance", "icon": "music", "name": ["学跳苏玛绍", "Learn the sumazau", "Belajar sumazau"], "anim": "sumazau", "secs": 10, "sound": "gong_phrase", "joy": 0.3, "say": [
			["双手像鸟儿张开翅膀，慢慢地飞。", "Arms out like a bird, in slow and easy flight.", "Tangan dibuka seperti burung, terbang perlahan."]]},
	],
	"gawai": [
		{"id": "dance", "icon": "music", "name": ["学跳雅吉舞", "Learn the ngajat", "Belajar ngajat"], "anim": "ngajat", "secs": 10, "sound": "gong_phrase", "joy": 0.3, "say": [
			["一步一步，像大鸟在林子里走。", "Step by step, like the great argus in the forest.", "Selangkah demi selangkah, macam burung ruai di hutan."]]},
	],
	"kubur": [
		{"id": "silence", "icon": "heart", "name": ["静静站一会儿", "Stand a while in silence", "Berdiri diam sejenak"], "anim": "idle", "secs": 8, "joy": 0.1, "say": [
			["想起走过的人，也珍惜眼前的人。", "You think of those who have gone, and are glad of those who are here.", "Teringat yang telah pergi, dan bersyukur dengan yang masih ada."]]},
	],
	"kubur_cina": [
		{"id": "silence", "icon": "heart", "name": ["静静站一会儿", "Stand a while in silence", "Berdiri diam sejenak"], "anim": "idle", "secs": 8, "joy": 0.1, "say": [
			["想起走过的人，也珍惜眼前的人。", "You think of those who have gone, and are glad of those who are here.", "Teringat yang telah pergi, dan bersyukur dengan yang masih ada."]]},
	],
	# ---- guards ----
	"gelanggang": [
		{"id": "bout", "icon": "hero", "name": ["跟师父学一招", "Learn a move from the master", "Belajar satu buah silat"], "anim": "silat", "secs": 10, "sound": "kiai", "joy": 0.2, "say": [
			["“先学站稳，再学出手。”", "“First learn to stand. Then learn to strike.”", "“Belajar berdiri dulu, baru belajar menyerang.”"]]},
	],
	"menara": [
		{"id": "lookout", "icon": "eye", "name": ["帮忙放哨", "Keep a lookout", "Tolong berkawal"], "anim": "look_up", "secs": 8, "joy": 0.1, "say": [
			["林子和海面，都静静的。", "All is still, on the sea and in the trees.", "Hutan dan laut, semuanya tenang."]]},
	],
	"wakaf": [   # seaside pavilion
		{"id": "rest", "icon": "sit", "name": ["坐下吹吹海风", "Sit in the sea breeze", "Duduk menikmati angin laut"], "anim": "idle", "secs": 10, "seat": "stool", "joy": 0.2, "say": [
			["海风吹过来，心也跟着静了。", "The breeze comes in off the water and the mind goes quiet.", "Angin laut bertiup, hati pun tenang."],
			["看着船慢慢走远，坐了好一会儿。", "You sit a good while, watching a boat grow small.", "Lama duduk, melihat perahu semakin jauh."]]},
		{"id": "angle", "icon": "ikan", "name": ["在栏杆边钓鱼", "Cast a line from the rail", "Memancing dari tepi"], "anim": "fish", "secs": 12, "say": [
			["浮标动了一下，又不动了。", "The float dips once, and then lies still again.", "Pelampung bergerak sekali, kemudian diam semula."],
			["钓上一条小的，又放回水里。", "A small one comes up, and goes back into the water.", "Dapat seekor yang kecil, lalu dilepaskan semula."]]},
	],
	# ---- sports ----
	"padang": [
		{"id": "top", "icon": "fun", "name": ["打一会儿陀螺", "Spin a top", "Bermain gasing"], "anim": "gasing", "secs": 11, "at": [2.86, 2.08, 30], "joy": 0.2, "sound": "top_spin", "say": [
			["陀螺嗡嗡地转，好久都不倒。", "The top hums and stands, and stands, and stands.", "Gasing berdengung, lama benar tegaknya."],
			["绳子一抽，陀螺稳稳落在场子中间。", "One pull of the cord and it lands spinning in the middle of the ground.", "Sekali rentap tali, gasing jatuh berpusing di tengah gelanggang."]]},
		{"id": "cheer", "icon": "smile", "name": ["给场上的人加油", "Cheer the players on", "Bersorak untuk pemain"], "anim": "cheer", "secs": 6, "at": [2.0, 0.66, 0], "joy": 0.1, "say": [
			["你喊得比谁都响。", "Nobody shouts louder than you.", "Sorakan andalah yang paling kuat."],
			["拉绳的人听见了，又多使了一把劲。", "The ones on the rope hear you, and dig their heels in once more.", "Yang menarik tali terdengar, lalu menguatkan lagi pijakan."]]},
	],
	"sepak_raga": [
		{"id": "juggle", "icon": "fun", "name": ["颠一会儿藤球", "Keep the rattan ball up", "Menimang bola rotan"], "anim": "sepak_solo", "secs": 10, "spot": "sport", "joy": 0.2, "say": [
			["脚、脚、膝、膝、头，一下也没掉。", "Foot, foot, knee, knee, head, and not once to the ground.", "Kaki, kaki, lutut, lutut, kepala, sekali pun tak jatuh."],
			["球掉在沙上，大家都笑了，你也笑了。", "It drops in the sand. Everybody laughs, and so do you.", "Bola jatuh ke pasir. Semua ketawa, anda pun sama."]]},
	],
	"sasar": [
		{"id": "shoot", "icon": "eye", "name": ["向草靶射两箭", "Loose two arrows at the straw", "Memanah sasaran jerami"], "anim": "bow_shoot", "secs": 8.4, "spot": "sport", "joy": 0.2, "sound": "bowstring", "say": [
			["一箭在边上，一箭正中红心。", "One at the edge, and one in the red.", "Satu di tepi, satu lagi tepat di tengah merah."],
			["老猎人点点头：“手很稳。”", "The old hunter nods. “A steady hand.”", "Pemburu tua mengangguk. “Tangan yang tetap.”"]]},
	],
	"tepian": [
		{"id": "look", "icon": "air", "name": ["在木台上看人游泳", "Watch the swimmers from the landing", "Melihat orang berenang dari pelantar"], "anim": "watch", "secs": 8, "at": [0.64, 1.5, 20], "joy": 0.1, "say": [
			["有人扑通一声跳下去，水花溅到你脚边。", "Somebody jumps in with a great splash, and the drops reach your feet.", "Ada yang terjun berdebur, percikannya sampai ke kaki anda."],
			["孩子们比谁先游到木桩，你也跟着喊。", "The children race to the post, and you shout along with the rest.", "Kanak-kanak berlumba ke tiang, anda pun turut bersorak."]]},
	],
	"bomba": [
		{"id": "pump", "icon": "fire", "name": ["试试竹水枪", "Try the bamboo squirt", "Cuba pemancut buluh"], "anim": "squirt", "secs": 7, "joy": 0.2, "say": [
			["水柱喷得老高，还下了一阵小雨！", "The jet goes up high and comes down as rain!", "Air memancut tinggi, turun macam hujan!"]]},
		{"id": "pails", "icon": "air", "name": ["练传水桶", "Practise the bucket chain", "Latih hantar baldi"], "anim": "pail_pass", "secs": 8, "joy": 0.2, "say": [
			["一个传一个，一滴也没有洒。", "Hand to hand, and not a drop spilt.", "Dari tangan ke tangan, setitik pun tak tumpah."]]},
	],
	# ---- decorations ----
	"taman": [
		{"id": "stroll", "icon": "walk", "name": ["赏花", "Admire the hibiscus", "Nikmati bunga raya"], "anim": "look_up", "secs": 8, "spot": "garden", "joy": 0.1, "say": [
			["大红花开得正好，五片花瓣，一片不少。", "The hibiscus is at its best, all five petals of it.", "Bunga raya sedang kembang, cukup lima kelopaknya."]]},
	],
	"kelapa": [
		{"id": "coconut", "icon": "air", "name": ["喝椰子水", "Drink a coconut", "Minum air kelapa"], "anim": "drink", "secs": 7, "say": [
			["清清甜甜，暑气全消。", "Cool and sweet. The heat is forgotten.", "Manis dan sejuk, hilang panas badan."]]},
	],
	"kebun_mini": [
		{"id": "pick", "icon": "food", "name": ["摘几片菜叶", "Pick a few greens", "Petik sayur"], "anim": "pick", "secs": 7, "get": {"padi": 1}, "say": [
			["今晚的汤有着落了。", "That is tonight's soup seen to.", "Sup malam ini dah ada bahannya."]]},
	],
	"unggun": [
		{"id": "warm", "icon": "fire", "name": ["围着火讲故事", "Tell stories by the fire", "Bercerita keliling api"], "anim": "talk", "secs": 10, "seat": "floor", "card": "tale", "joy": 0.2, "say": [
			["火光照着大家的脸，故事越说越长。", "Firelight on every face, and the story grows with the telling.", "Cahaya api di wajah semua, cerita makin panjang."]]},
	],
	"wau": [
		{"id": "fly", "icon": "fun", "name": ["放风筝", "Fly the kite", "Main wau"], "anim": "kite_led", "secs": 480, "when": ["dry"], "joy": 0.2, "play": "wau", "say": [
			["飞上去了！弓弦在天上嗡嗡地响。", "Up it goes! The bow hums high overhead.", "Naik! Busurnya berdengung di langit."]]},
	],
	"congkak": [
		{"id": "play", "icon": "fun", "name": ["下一盘播棋", "Play a round of congkak", "Main congkak"], "anim": "congkak", "secs": 600, "seat": "floor", "joy": 0.2, "play": "congkak", "say": [
			["算来算去，还是差了一颗。", "You counted and counted, and were still one seed short.", "Kira punya kira, kurang sebiji juga."],
			["最后一颗落在家里，你赢了！", "The last seed drops into your store. You win!", "Biji terakhir jatuh ke rumah. Kau menang!"]]},
	],
	"sangkar_merbok": [
		{"id": "listen", "icon": "music", "name": ["听鸟儿唱歌", "Listen to the dove", "Dengar merbok berkicau"], "anim": "look_up", "secs": 8, "sound": "bird_song", "say": [
			["声音圆圆的，像水珠一样。", "Round, clear notes, like drops of water.", "Bunyinya bulat, macam titis air."]]},
	],
	"rumah_merpati": [
		{"id": "feed", "icon": "padi", "name": ["喂鸽子", "Feed the doves", "Beri merpati makan"], "anim": "feed", "secs": 8, "pay": {"padi": 1}, "joy": 0.1, "say": [
			["一只胆子大的，直接站到你手上。", "One bold bird lands right on your hand.", "Seekor yang berani terus hinggap di tangan."]]},
	],
	"papan_tanda": [
		{"id": "read", "icon": "map", "name": ["看路牌", "Read the signpost", "Baca papan tanda"], "anim": "point", "secs": 6, "say": [
			["这边去水边，那边去王宫。", "This way to the water, that way to the palace.", "Sini ke tepi air, sana ke istana."]]},
	],
	"kereta_lembu": [
		{"id": "load", "icon": "cart", "name": ["帮忙装车", "Help load the cart", "Tolong muat barang"], "anim": "lift_up", "secs": 7, "sound": "cart", "joy": 0.1, "say": [
			["装得满满的，走吧！", "Loaded to the brim. Off you go!", "Penuh muatan. Jalan!"]]},
	],
	"perahu": [
		{"id": "bail", "icon": "air", "name": ["舀干船里的水", "Bail out the boat", "Timba air perahu"], "anim": "bail", "secs": 7, "joy": 0.1, "say": [
			["船又轻了，随时可以下水。", "She rides light again, ready for the water.", "Perahu ringan semula, sedia turun ke air."]]},
	],
	"tugu_kancil": [
		{"id": "tale", "icon": "book", "name": ["讲鼠鹿的故事", "Tell the mousedeer's tale", "Cerita Sang Kancil"], "anim": "talk", "secs": 9, "card": "tale", "say": [
			["小小的鼠鹿，一脚把猎犬踢下了河。", "One small mousedeer, and it kicked the hound into the river.", "Kancil kecil sahaja, tetapi anjing pemburu ditendangnya ke sungai."]]},
	],
	"gong_besar": [
		{"id": "strike", "icon": "sound", "name": ["敲一下铜锣", "Strike the great gong", "Pukul gong"], "anim": "gong_beat", "secs": 6, "sound": "gong_big", "say": [
			["嗡——声音传遍了整个甘榜。", "It booms right across the kampung.", "Bergema bunyinya ke seluruh kampung."]]},
	],
	"datuk_kong": [
		{"id": "tidy", "icon": "faith", "name": ["打扫神龛", "Sweep before the shrine", "Sapu di hadapan tokong"], "anim": "sweep", "secs": 8, "joy": 0.2, "say": [
			["落叶扫干净了，换上一杯热茶。", "The leaves are swept away and the tea is fresh.", "Daun kering sudah disapu, tehnya pun baru."]]},
	],
	"beduk": [
		{"id": "beat", "icon": "sound", "name": ["敲大鼓", "Beat the beduk", "Palu beduk"], "anim": "gong_beat", "secs": 6, "sound": "beduk", "say": [
			["咚，咚——田里的人也听见了。", "Dum, dum: they can hear it out in the fields.", "Dum, dum, sampai ke sawah kedengarannya."]]},
	],
	"kuil_kecil": [
		{"id": "garland", "icon": "decor", "name": ["挂上花环", "Hang a fresh garland", "Gantung kalungan bunga"], "anim": "hang", "secs": 8, "joy": 0.2, "say": [
			["万寿菊和茉莉，香了一条路。", "Marigold and jasmine; the whole path smells of it.", "Bunga tahi ayam dan melur, harum sepanjang jalan."]]},
	],
	"sininggazanak": [
		{"id": "remember", "icon": "heart", "name": ["静静站一会儿", "Stand a while in silence", "Berdiri diam sebentar"], "anim": "listen", "secs": 8, "joy": 0.2, "say": [
			["没有后人，却有人记得。", "No heir, and still remembered.", "Tiada waris, namun masih dikenang."]]},
	],
	"pandong": [
		{"id": "look_pua", "icon": "eye", "name": ["细看 pua kumbu 的花纹", "Look closely at the pua kumbu", "Amati corak pua kumbu"], "anim": "study", "secs": 7, "joy": 0.2, "say": [
			["每个花纹都有名字，织布的人都记得。", "Every pattern has a name, and the weaver knows them all.", "Setiap corak ada namanya, dan penenunnya ingat semuanya."]]},
	],
	"kolam_rangoli": [
		{"id": "draw", "icon": "decor", "name": ["学画彩米画", "Learn to draw a kolam", "Belajar melukis kolam"], "anim": "kolam_draw", "secs": 10, "joy": 0.2, "say": [
			["一点一点连起来，成了一朵花。", "Dot joined to dot, and it is a flower.", "Titik demi titik disambung, jadilah sekuntum bunga."]]},
	],
	"tiang_matahari": [
		{"id": "time", "icon": "sun", "name": ["看影子猜时间", "Tell the time by the shadow", "Baca masa dari bayang"], "anim": "point", "secs": 6, "when": ["day"], "say": [
			["影子这么短，快到中午了吧？", "Such a short shadow. It must be nearly noon.", "Bayangnya pendek. Agaknya hampir tengah hari."],
			["影子慢慢走，日子也慢慢过。", "The shadow goes slowly, and so do the days.", "Bayang bergerak perlahan, hari pun berlalu perlahan."]]},
	],
	"pentas_kecil": [
		{"id": "perform", "icon": "music", "name": ["上台表演", "Take the stage", "Buat persembahan"], "anim": "joget", "secs": 11, "joy": 0.4, "sound": "clap", "say": [
			["台下的人越来越多，拍手拍个不停。", "The crowd keeps growing, and so does the clapping.", "Penonton makin ramai, tepukan tak henti-henti."]]},
	],
	"pintu_gerbang": [
		{"id": "greet", "icon": "smile", "name": ["站在牌楼下迎客", "Greet people at the arch", "Sambut orang di pintu gerbang"], "anim": "wave", "secs": 7, "joy": 0.1, "say": [
			["每个走进来的人，都对你笑一笑。", "Everyone who comes through has a smile for you.", "Setiap orang yang masuk membalas senyummu."]]},
	],
	"taman_batu": [
		{"id": "rake", "icon": "decor", "name": ["耙平细沙", "Rake the sand", "Ratakan pasir"], "anim": "sweep", "secs": 9, "joy": 0.1, "say": [
			["一条条细纹，像水面的波。", "Fine lines, like ripples on water.", "Garis-garis halus, macam riak air."]]},
	],
}

## Every place with a culture card (cards.gd) can be asked about.
const ABOUT := {"id": "about", "icon": "book", "name": ["听听它的来历", "Hear its story", "Dengar kisahnya"], "anim": "listen", "secs": 5, "do": "about", "say": []}

# ---------- which deeds a building has ----------

static var _lists := {}

## The kind of a building, read off its entry in data.gd (`def` may be any such entry, also one that is not in the game yet).
static func kind_of(id: String, def: Dictionary) -> String:
	if def.has("kind"):
		return def["kind"]
	if KIND.has(id):
		return KIND[id]
	var serve: Dictionary = def.get("serve", {})
	var out: Dictionary = def.get("out", {})
	if def.has("pop"):
		return "house"
	if def.has("pour"):
		return "tavern"
	if def.has("faith"):
		return "worship"
	if def.get("rest", false):
		return "rest"
	if def.get("cat", "") == "decor":
		return {"garden": "garden", "monument": "statue"}.get(def.get("grp", "garden"), "look")
	if serve.has("learn"):
		return "learn"
	if serve.has("health"):
		return "heal"
	if def.has("store"):
		return "store"
	if def.has("sell") or out.has("emas"):
		return "shop"
	if def.has("in"):
		return "craft"
	if def.get("cat", "") == "guard":
		return "guard"
	if serve.has("fun"):
		return "show"
	if not out.is_empty() or def.get("cat", "") == "food":
		return "field"
	return "look"

## All that can be done at a building: its own deeds, those of its kind, and its story.
static func list_for(id: String, def: Dictionary) -> Array:
	var out: Array = []
	if id in DRESS:
		return out
	var ids := {}
	for l: Array in [AT.get(id, []), KINDS.get(kind_of(id, def), KINDS["look"])]:
		for d: Dictionary in l:
			if not ids.has(d["id"]):
				ids[d["id"]] = true
				out.append(d)
	if def.get("cat", "") != "decor":
		for d: Dictionary in EVERY:
			if not ids.has(d["id"]) and (d.get("do", "") != "crew" or def.has("workers")):
				out.append(d)
	if Cards.has(id):
		out.append(ABOUT)
	return out

static func of(id: String) -> Array:
	if not _lists.has(id):
		_lists[id] = list_for(id, D.B[id])
	return _lists[id]

## Is there anything to do there?
static func any(id: String) -> bool:
	return D.B.has(id) and not of(id).is_empty()

static func title(d: Dictionary) -> String:
	return (d["name"] as Array)[L.lang]

# ---------- when ----------

## Why this cannot be done now: "" (it can), or the condition that does not hold.
static func why_not(g: Game, b: Game.Bld, u: Agents.Unit, d: Dictionary) -> String:
	for w: String in d.get("when", []):
		if not holds(g, b, u, w):
			return w
	if d.has("pay") and not g.afford(d["pay"]):
		return "pay"
	return ""

## Whoever works at a building and is there now, the nearest first; null: nobody.
static func crew(g: Game, b: Game.Bld, u: Agents.Unit) -> Agents.Unit:
	var best: Agents.Unit = null
	for c: Agents.Unit in g.agents.folk:
		if c == u or c.work != b or not c.node.visible or c.lying or c.director != null:
			continue
		var q := Vector2(clampf(c.pos.x, b.i, b.i + b.w()), clampf(c.pos.y, b.j, b.j + b.d()))
		if q.distance_to(c.pos) < 1.0 and (best == null or c.pos.distance_to(u.pos) < best.pos.distance_to(u.pos)):
			best = c
	return best

static func holds(g: Game, b: Game.Bld, u: Agents.Unit, w: String) -> bool:
	match w:
		"work": return b.active > 0
		"crew": return crew(g, b, u) != null
		"day": return g.phase() == "work"
		"evening": return g.sky.t >= D.WORK_END and g.sky.t < 0.7
		"ship": return not g.ship.is_empty() and bool(g.ship.get("docked", false))
		"dry": return not g.sky.raining
		"lvl2": return b.lvl >= 2
		"lvl3": return b.lvl >= 3
		"drinks": return D.COMM_INFO[u.comm]["tuak"]
		"adult": return u.age > 0
		"child": return u.age == 0
		"own": return u.home == b
		"jar": return g.homewater.may_draw(u, b)
		"water": return g.homewater.may_pour(u, b)
		"dresses": return g.stall.on() and Later.of("cloth_stall").buys(u)   # (one of those who buy their clothes)
		"cloth": return not g.stall.offers(b, u).is_empty()
	push_error("deeds: unknown condition %s" % w)
	return false

## The deeds to show somebody at a building: [[deed, reason it cannot be done now or ""], ...].
static func menu(g: Game, b: Game.Bld, u: Agents.Unit) -> Array:
	var out: Array = []
	for d: Dictionary in of(b.id):
		var no := why_not(g, b, u, d)
		if not (no in HIDE):
			out.append([d, no])
	if out.size() > MOST:   # the story of the place stays; the last of the others give way
		out = out.slice(0, MOST - 1) + [out[out.size() - 1]]
	return out

# ---------- checking the data ----------

## What is wrong with a list of deeds, in words: for --check=deeds, so that a slip in a new building is found before a player finds it.
static func faults(id: String, l: Array) -> PackedStringArray:
	var bad := PackedStringArray()
	for d: Dictionary in l:
		var at := "%s/%s: " % [id, str(d.get("id", "?"))]
		for k: String in ["id", "icon", "name", "anim", "say"]:
			if not d.has(k):
				bad.append(at + "no " + k)
		for k: String in d:
			if not (k in ["id", "icon", "name", "anim", "secs", "say", "when", "spot", "at", "seat", "sound", "pay", "get", "joy", "card", "do", "play"]):
				bad.append(at + "unknown key " + k)
		if not Anim.ANIMS.has(d.get("anim", "")):
			bad.append(at + "no animation " + str(d.get("anim")))
		if not Glyphs.has(d.get("icon", "")) and not D.RES.has(d.get("icon", "")):
			bad.append(at + "no picture " + str(d.get("icon")))
		if d.has("sound") and not Sfx.SOUNDS.has(d["sound"]):
			bad.append(at + "no sound " + str(d["sound"]))
		if d.has("do") and not (d["do"] in ["serve", "trade", "about", "crew", "draw", "pour", "dress"]):
			bad.append(at + "cannot do " + str(d["do"]))
		if d.has("play") and not (d["play"] in Later.of("play").KINDS):
			bad.append(at + "no such game " + str(d["play"]))
		for w: String in d.get("when", []):
			if not WHEN.has(w):
				bad.append(at + "no condition " + w)
		for k: String in ["pay", "get"]:
			for r: String in d.get(k, {}):
				if not D.RES.has(r):
					bad.append(at + "no such good " + r)
		if (d.get("say", []) as Array).is_empty() and not (d.get("do", "") in ["about", "crew", "dress"]):
			bad.append(at + "nothing to say")
		for t: Array in [d.get("name", [])] + (d.get("say", []) as Array):
			if t.size() != 3 or t.has(""):
				bad.append(at + "a text is not in three languages")
	return bad
