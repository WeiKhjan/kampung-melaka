class_name Finds
extends RefCounted
## Things to catch and to find with one's own hands, out of doors, while walking as a villager (Walk).
##
## By any water one can cast a line. After a wait something bites, and it must be pulled in while it is on (a
## moment, shorter for the rarer fish, which also fight: two or three pulls, each in its moment). What bites depends
## on the water (sea, river, pond), the place the kampung stands in, the hour, the monsoon and the rain.
##
## On the ground things lie about, new every dawn: shells on the sand, fruit and herbs at the forest's edge and in
## the grass, small creatures by the water and in the fields. One walks up and picks them up; the creatures that are
## shy are gone if one comes running, and must be crept up on.
##
## Everything caught or found goes to the kampung's stores, where it is of use there, and into the book (BookUI): a
## page for each kind, with what people here say of it. The collection is the player's, whoever they walk as.
##
## Every text is [中文, English, Bahasa Melayu]. The names and the lines are for a native reader of each language to
## go over; the lines say only what is commonly known of each kind.

const BITE_WAIT := [3.5, 9.0]         # seconds before something bites
const WINDOW := [1.5, 1.15, 0.9]      # seconds a bite is on, by how rare the fish is
const PULLS := [1, 2, 3]              # pulls it takes to land one
const TUG_GAP := [0.5, 1.1]           # seconds between two tugs of a fish that fights
const WEIGHT := [10.0, 4.0, 1.3]      # how often each rarity turns up
const REACH := 1.15                   # how near the water one must stand to cast
const CAST := [0.6, 0.85, 1.1, 1.35]  # how far out the float may lie: the nearest of these that is in the water
const SCARED := 2.0                   # seconds a pull on an empty line adds to the wait
const SHOW := 2.8                     # seconds a catch is held up before the line goes out again
const SPOTS := {"shore": 4, "forest": 4, "field": 3, "bank": 3}   # things lying about each day, by the ground they lie on
const APART := 2.5                    # tiles between two of them at the least
const NEAR := 0.8                     # how near one must stand to pick something up
const SHY_AT := 1.6                   # how near a shy creature lets somebody come who is not creeping...
const CREEP := 0.6                    # ...which is: the stick pushed less than this far
const PAGES := ["sea", "fresh", "shore", "plants", "small"]   # the sections of the book

## What there is. "at": where it is found (sea, river, pond: on a line; shore, forest, field, bank: on the ground);
## "rare" 0 common, 1 now and then, 2 seldom; "size" [from, to] in cm (fish); "when" the hours (day, dusk, night:
## none = any); "season" the monsoon (ne, sw); "site" the places it lives in (none = all); "rain": only after rain;
## "fruit": only in the fruit season; "shy": must be crept up on; "get": what the stores gain; "art": how it is drawn
## (FindArt): [shape, colour, second colour, ...].
const KINDS := [
	# ----- the sea -----
	{"id": "kembung", "at": ["sea"], "rare": 0, "size": [15, 25], "get": {"ikan": 1}, "art": ["fish", "6f93a8", "e9ecdf", 1.0, 0.3, 0, 1],
		"n": ["甘望鱼", "Indian Mackerel", "Ikan Kembung"],
		"d": ["海峡边最家常的鱼，炭烤或煮亚参辣汤都好。", "The everyday fish of the Straits, grilled over coals or simmered in asam pedas.", "Ikan harian di Selat: dibakar atas bara atau dimasak asam pedas."]},
	{"id": "bilis", "at": ["sea"], "rare": 0, "size": [5, 10], "get": {"ikan": 1}, "art": ["fish", "aab8c2", "f2f2ea", 0.7, 0.18, 0, 0],
		"n": ["江鱼仔", "Anchovy", "Ikan Bilis"],
		"d": ["铺在席子上晒干，几乎每一锅菜都要抓一把。", "Dried on mats in the sun; a handful goes into almost every pot.", "Dijemur di atas tikar; segenggam masuk ke hampir setiap periuk."]},
	{"id": "bawal", "at": ["sea"], "rare": 1, "size": [20, 35], "get": {"ikan": 2}, "art": ["fish", "c9ced2", "f4f4ee", 0.78, 0.62, 2, 0],
		"n": ["鲳鱼", "Pomfret", "Ikan Bawal"],
		"d": ["留到过节才吃，整条清蒸。", "Kept for feast days and steamed whole.", "Disimpan untuk hari kenduri, dikukus seekor-seekor."]},
	{"id": "tenggiri", "at": ["sea"], "rare": 1, "size": [50, 110], "get": {"ikan": 3}, "art": ["fish", "5f7f95", "e6ebe6", 1.25, 0.24, 2, 3],
		"n": ["马鲛鱼", "Spanish Mackerel", "Ikan Tenggiri"],
		"d": ["上钩后又快又有力；鱼肉捶打成泥，做成鱼饼。", "Fast and strong on the line; its flesh is pounded for fish crackers.", "Laju dan kuat melawan; isinya ditumbuk untuk dibuat keropok."]},
	{"id": "kerapu", "at": ["sea"], "rare": 2, "size": [40, 90], "get": {"ikan": 3}, "art": ["fish", "8a6a4a", "d9c9a8", 1.0, 0.42, 1, 2],
		"n": ["石斑鱼", "Grouper", "Ikan Kerapu"],
		"d": ["躲在礁石之间，一口吞下猎物。", "Waits among the rocks and swallows its prey whole.", "Menunggu di celah batu dan menelan mangsanya bulat-bulat."]},
	{"id": "pari", "at": ["sea"], "rare": 2, "size": [40, 120], "when": ["dusk", "night"], "get": {"ikan": 3}, "art": ["ray", "8c7a62", "e6dcc6"],
		"n": ["魔鬼鱼", "Stingray", "Ikan Pari"],
		"d": ["贴着沙底滑行；小心尾巴上的刺。", "Glides over the sandy bottom; mind the barb on its tail.", "Meluncur di dasar berpasir; awas duri di ekornya."]},
	{"id": "sotong", "at": ["sea"], "rare": 1, "size": [15, 30], "when": ["dusk", "night"], "get": {"ikan": 2}, "art": ["squid", "e3c9c2", "b98a86"],
		"n": ["苏东", "Squid", "Sotong"],
		"d": ["夜里会朝着灯火浮上来，渔人就趁这时去钓。", "Comes up to a light at night, when the fishermen go jigging for it.", "Naik ke arah cahaya pada waktu malam, masa nelayan pergi mencandat."]},
	{"id": "terubuk", "at": ["sea"], "rare": 2, "size": [30, 50], "season": "sw", "get": {"ikan": 3}, "art": ["fish", "9fb4bd", "f0f0e8", 1.05, 0.36, 0, 0],
		"n": ["鲥鱼", "Toli Shad", "Ikan Terubuk"],
		"d": ["细刺极多，却值得费这番功夫；马来古诗里还专门写过它。", "Full of fine bones and worth the trouble; an old Malay poem is written about it.", "Penuh tulang halus tetapi berbaloi; ada syair lama yang ditulis tentangnya."]},
	# ----- rivers -----
	{"id": "seluang", "at": ["river"], "rare": 0, "size": [6, 12], "get": {"ikan": 1}, "art": ["fish", "b9b08a", "eeeadb", 0.75, 0.2, 0, 4],
		"n": ["波鱼", "Rasbora", "Ikan Seluang"],
		"d": ["又小又快；孩子们一把一把地捞，整条炸来吃。", "Tiny and quick; children catch it by the handful to fry whole.", "Kecil dan pantas; budak-budak menangkapnya segenggam untuk digoreng garing."]},
	{"id": "lampam", "at": ["river"], "rare": 0, "size": [15, 30], "get": {"ikan": 1}, "art": ["fish", "c2c6bd", "f1f1e8", 0.9, 0.44, 0, 0, "d98a4a"],
		"n": ["爪哇鲃", "Javanese Barb", "Ikan Lampam"],
		"d": ["银白的一群，在缓流里游；刺多，炸得酥脆就香甜。", "Silver shoals in slow water; bony, and sweet when fried crisp.", "Berkawan keperakan di air tenang; banyak tulang, manis bila digoreng garing."]},
	{"id": "patin", "at": ["river"], "rare": 1, "size": [40, 90], "get": {"ikan": 3}, "art": ["fish", "8f9aa2", "ecece4", 1.15, 0.33, 0, 0, "", true],
		"n": ["巴丁鱼", "Patin", "Ikan Patin"],
		"d": ["一种河里的鲶鱼，和发酵榴梿一起煮最受喜爱。", "A river catfish, best loved cooked with tempoyak, fermented durian.", "Ikan sungai yang paling digemari dimasak tempoyak."]},
	{"id": "toman", "at": ["river"], "rare": 2, "size": [50, 100], "get": {"ikan": 3}, "art": ["fish", "3f4f46", "d8d6c2", 1.3, 0.26, 1, 3, "c9683a"],
		"n": ["多曼鱼", "Giant Snakehead", "Ikan Toman"],
		"d": ["凶猛的猎手，会守在水面护着自己的鱼苗。", "A fierce hunter that guards its young at the surface.", "Pemburu garang yang menjaga anak-anaknya di permukaan air."]},
	{"id": "kelah", "at": ["river"], "rare": 2, "size": [40, 80], "site": [0, 1, 2, 3, 6], "get": {"ikan": 3}, "art": ["fish", "b89a52", "efe2b6", 1.1, 0.34, 0, 4, "c9683a"],
		"n": ["吉拉鱼", "Malayan Mahseer", "Ikan Kelah"],
		"d": ["住在清澈湍急、流过石头的水里，吃落进河里的果子。", "Lives where the water runs clear and fast over stones, and feeds on fruit that falls in.", "Hidup di air jernih dan deras yang mengalir di atas batu, memakan buah yang gugur ke sungai."]},
	{"id": "empurau", "at": ["river"], "rare": 2, "size": [40, 80], "site": [4, 5], "get": {"ikan": 3}, "art": ["fish", "9c8f5e", "efe6c2", 1.1, 0.36, 0, 4, "b5523a"],
		"n": ["忘不了鱼", "Empurau", "Ikan Empurau"],
		"d": ["吃掉进河里的恩卡邦果长得肥美，是砂拉越最珍贵的鱼。", "Fattens on engkabang fruit dropped into the river; the most prized fish in Sarawak.", "Menjadi gemuk dengan buah engkabang yang gugur ke sungai; ikan paling berharga di Sarawak."]},
	{"id": "udang", "at": ["river"], "rare": 1, "size": [15, 30], "when": ["dusk", "night"], "get": {"ikan": 2}, "art": ["prawn", "6f8fa8", "3f6f9a"],
		"n": ["大头虾", "Giant River Prawn", "Udang Galah"],
		"d": ["名字来自它那对长长的蓝螯，像撑船的竹篙。", "Named for its long blue claws, like punting poles.", "Dinamakan kerana sepitnya yang panjang kebiruan, seperti galah."]},
	# ----- ponds and still water -----
	{"id": "sepat", "at": ["pond"], "rare": 0, "size": [8, 15], "get": {"ikan": 1}, "art": ["fish", "a8a27a", "e8e4cc", 0.75, 0.5, 1, 3],
		"n": ["丝足鲈", "Gourami", "Ikan Sepat"],
		"d": ["腌了晒干，可以存过整个季候风季。", "Salted and dried, it keeps through the monsoon.", "Dimasinkan dan dikeringkan, tahan sepanjang musim tengkujuh."]},
	{"id": "puyu", "at": ["pond"], "rare": 0, "size": [8, 18], "get": {"ikan": 1}, "art": ["fish", "6f7a4f", "d9d6a8", 0.85, 0.42, 1, 2],
		"n": ["攀鲈", "Climbing Perch", "Ikan Puyu"],
		"d": ["下雨的夜里，它会爬过旱地，从一个水塘到另一个水塘。", "On a rainy night it will cross dry ground from one pool to the next.", "Pada malam hujan ia sanggup merentas tanah kering dari satu lopak ke lopak lain."]},
	{"id": "haruan", "at": ["pond"], "rare": 1, "size": [25, 60], "get": {"ikan": 2}, "art": ["fish", "4f5a4a", "dcd8c0", 1.2, 0.26, 1, 3],
		"n": ["生鱼", "Snakehead", "Ikan Haruan"],
		"d": ["熬成汤，给产后的母亲和受伤的人喝，帮助伤口愈合。", "Given as soup to mothers after birth and to the wounded, to help them heal.", "Dijadikan sup untuk ibu selepas bersalin dan orang yang luka, supaya cepat sembuh."]},
	{"id": "keli", "at": ["pond"], "rare": 0, "size": [20, 40], "when": ["dusk", "night"], "get": {"ikan": 1}, "art": ["fish", "5a5248", "c9c2ae", 1.2, 0.24, 1, 0, "", true],
		"n": ["塘虱鱼", "Walking Catfish", "Ikan Keli"],
		"d": ["有须，又滑；雨水把塘水搅浑时它就活跃起来。", "Whiskered and slippery; it stirs when the rain muddies the water.", "Bersesungut dan licin; ia aktif apabila hujan mengeruhkan air."]},
	{"id": "belut", "at": ["pond"], "rare": 1, "size": [30, 70], "when": ["night"], "get": {"ikan": 2}, "art": ["eel", "8a6f3f", "d8c48a"],
		"n": ["黄鳝", "Swamp Eel", "Belut"],
		"d": ["躲在池塘和稻田的泥里，天黑了才出来。", "Hides in the mud of ponds and paddy fields and comes out after dark.", "Bersembunyi dalam lumpur kolam dan sawah, keluar selepas gelap."]},
	# ----- the shore -----
	{"id": "kerang", "at": ["shore"], "rare": 0, "get": {"ikan": 1}, "art": ["fan", "d9cdb8", "a8644a"],
		"n": ["血蚶", "Blood Cockle", "Kerang"],
		"d": ["退潮时从泥滩里挖出来，烫一下就吃。", "Dug from the mudflats at low tide and barely boiled.", "Dikorek dari lumpur ketika air surut dan direbus sekejap sahaja."]},
	{"id": "siput", "at": ["shore"], "rare": 0, "get": {"ikan": 1}, "art": ["snail", "6a5a48", "b8a68a"],
		"n": ["啜螺", "Mangrove Snail", "Siput Sedut"],
		"d": ["用椰浆煮；把尾尖敲掉，把肉吸出来吃。", "Cooked in coconut milk; the tip is knocked off and the meat sucked out.", "Dimasak lemak; hujungnya dipotong dan isinya disedut."]},
	{"id": "gerus", "at": ["shore"], "rare": 2, "art": ["cowrie", "e9d9b8", "9a6a3a"],
		"n": ["宝贝螺", "Cowrie", "Siput Gerus"],
		"d": ["光滑得像上了釉；人们用它把布磨得发亮，从前在印度洋各港口还当钱用。", "Smooth as glazed ware: cloth is rubbed with it to a shine, and such shells once passed as money in ports across the Indian Ocean.", "Licin seperti berkilat: kain digerus dengannya sampai berkilau, dan dahulu ia dijadikan wang di pelabuhan seluruh Lautan Hindi."]},
	{"id": "tapak", "at": ["shore"], "rare": 1, "art": ["star", "d9773a", "f0b070"],
		"n": ["海星", "Starfish", "Tapak Sulaiman"],
		"d": ["它的马来名字，意思是“苏莱曼的脚印”。", "Its Malay name means 'Solomon's footprint'.", "Namanya bermaksud tapak kaki Nabi Sulaiman."]},
	{"id": "belangkas", "at": ["shore"], "rare": 2, "when": ["dusk", "night"], "art": ["dome", "6f6a3f", "a8a060"],
		"n": ["鲎", "Horseshoe Crab", "Belangkas"],
		"d": ["总是成双成对地上岸；形影不离的夫妻，人们就说“像鲎一样”。", "Comes ashore two by two; a couple never apart is said to be 'like belangkas'.", "Naik ke pantai berdua-dua; pasangan yang tidak berenggang dikatakan 'bagai belangkas'."]},
	{"id": "umang", "at": ["shore"], "rare": 0, "shy": true, "bug": true, "art": ["hermit", "c9a878", "d9603a"],
		"n": ["寄居蟹", "Hermit Crab", "Umang-umang"],
		"d": ["住在借来的壳里，长大了就搬进更大的。", "Lives in a borrowed shell, and moves to a bigger one as it grows.", "Tinggal dalam cengkerang yang dipinjam, dan berpindah ke yang lebih besar apabila membesar."]},
	{"id": "ketam", "at": ["shore"], "rare": 1, "shy": true, "bug": true, "art": ["crab", "e2d3b0", "b89a6a"],
		"n": ["沙蟹", "Ghost Crab", "Ketam Angin"],
		"d": ["叫作“风蟹”：你才走两步，它已经钻回洞里了。", "The 'wind crab': gone down its hole before you have taken two steps.", "'Ketam angin': sudah masuk ke lubangnya sebelum sempat kita melangkah dua tapak."]},
	# ----- the forest's edge -----
	{"id": "rambutan", "at": ["forest"], "rare": 0, "get": {"makanan": 1}, "art": ["fruit", "c93a32", "e9b53e", 0],
		"n": ["红毛丹", "Rambutan", "Rambutan"],
		"d": ["名字来自它的毛：rambut 就是头发。", "Named for its hair: rambut.", "Dinamakan kerana rambutnya."]},
	{"id": "manggis", "at": ["forest"], "rare": 1, "get": {"makanan": 1}, "art": ["fruit", "5a2a4a", "5fa646", 1],
		"n": ["山竹", "Mangosteen", "Manggis"],
		"d": ["人们说它性凉，吃了榴梿之后再吃最好。", "Cooling, people say, and best eaten after the heat of durian.", "Kata orang ia menyejukkan, elok dimakan selepas durian yang panas."]},
	{"id": "petai", "at": ["forest"], "rare": 0, "get": {"makanan": 1}, "art": ["pod", "6fa646", "3f7a36"],
		"n": ["臭豆", "Petai", "Petai"],
		"d": ["长长的豆荚，豆子带苦味，和辣椒酱一起炒；那股味道久久不散。", "Long pods of bitter beans, fried with sambal; the smell lingers.", "Lenggai panjang berisi biji yang kelat, digoreng dengan sambal; baunya lama hilang."]},
	{"id": "paku", "at": ["forest", "bank"], "rare": 0, "get": {"makanan": 1}, "art": ["curl", "5fa646", "8fc45a"],
		"n": ["巴古菜", "Fiddlehead Fern", "Pucuk Paku"],
		"d": ["在溪边采那卷曲的嫩尖，当青菜吃。", "The curled young tips are picked by the stream and eaten as greens.", "Pucuk muda yang bergulung dipetik di tepi anak sungai dan dimakan sebagai sayur."]},
	{"id": "cendawan", "at": ["forest", "field"], "rare": 1, "rain": true, "get": {"makanan": 1}, "art": ["shroom", "e6dcc6", "b89a6a"],
		"n": ["鸡枞菌", "Termite Mushroom", "Cendawan Busut"],
		"d": ["雨后一夜之间从白蚁丘上冒出来，一两天就没了。", "Comes up overnight on termite mounds after rain, and is gone in a day or two.", "Tumbuh semalaman di atas busut selepas hujan, dan hilang dalam sehari dua."]},
	{"id": "kantan", "at": ["forest"], "rare": 1, "get": {"rempah": 1}, "art": ["bud", "e2607a", "5fa646"],
		"n": ["姜花", "Torch Ginger", "Bunga Kantan"],
		"d": ["粉红的花苞切成细丝，放进酸辣鱼汤里提香。", "The pink bud is sliced into sour fish broths for its scent.", "Kuntumnya yang merah jambu dihiris ke dalam kuah asam supaya harum."]},
	{"id": "durian", "at": ["forest"], "rare": 1, "fruit": true, "get": {"makanan": 2}, "art": ["fruit", "9aa64a", "6a7a36", 2],
		"n": ["榴梿", "Durian", "Durian"],
		"d": ["没有人去摘榴梿：大家都在树下等它自己掉下来。", "Nobody picks a durian: one waits under the tree for it to fall.", "Tiada siapa memetik durian: orang menunggu di bawah pokok sampai ia gugur."]},
	# ----- open ground -----
	{"id": "serai", "at": ["field"], "rare": 0, "get": {"rempah": 1}, "art": ["tuft", "8fc45a", "5fa646", 0],
		"n": ["香茅", "Lemongrass", "Serai"],
		"d": ["拍一拍放进锅里；还能驱蚊。", "Bruised and dropped into the pot; it also keeps mosquitoes away.", "Dititik dan dimasukkan ke dalam periuk; ia juga menghalau nyamuk."]},
	{"id": "pandan", "at": ["field", "bank"], "rare": 0, "get": {"rempah": 1}, "art": ["tuft", "5fae4e", "8fcf6a", 1],
		"n": ["班兰叶", "Pandan", "Daun Pandan"],
		"d": ["打个结放进饭里和糕点里，取它的香气。", "Knotted into rice and sweets for its scent.", "Disimpul dan dimasukkan ke dalam nasi dan kuih untuk harumnya."]},
	{"id": "kunyit", "at": ["field"], "rare": 0, "get": {"rempah": 1}, "art": ["root", "e09a2a", "5fa646"],
		"n": ["黄姜", "Turmeric", "Kunyit"],
		"d": ["把喜宴上的饭染成黄色，也用来抹在皮肤上。", "Colours the yellow rice of feasts, and is rubbed on the skin.", "Menguningkan nasi kenduri, dan disapu pada kulit."]},
	{"id": "sirih", "at": ["field", "forest"], "rare": 1, "get": {"ubat": 1}, "art": ["leaf", "3f8f46", "2f6a36"],
		"n": ["蒌叶", "Betel Leaf", "Daun Sirih"],
		"d": ["每位客人来了都要奉上；提亲时，先端上的也是一盘蒌叶。", "Offered to every guest; a tray of it opens a proposal of marriage.", "Dihidangkan kepada setiap tetamu; setepak sirih membuka majlis meminang."]},
	# ----- small creatures -----
	{"id": "rama", "at": ["field"], "rare": 0, "when": ["day"], "shy": true, "bug": true, "art": ["fly", "f0d24a", "4a2f1c"],
		"n": ["黄蝶", "Grass Yellow", "Rama-rama Kuning"],
		"d": ["几十只聚在潮湿的沙地上喝水。", "Gathers in dozens on damp sand to drink.", "Berkumpul berpuluh-puluh di atas pasir lembap untuk minum."]},
	{"id": "belalang", "at": ["field"], "rare": 0, "when": ["day"], "shy": true, "bug": true, "art": ["hopper", "7fb44a", "4f8a36"],
		"n": ["蚱蜢", "Grasshopper", "Belalang"],
		"d": ["你还差一步，它就从草里蹦出去了。", "Springs out of the grass a step ahead of you.", "Melompat keluar dari rumput selangkah di hadapan kita."]},
	{"id": "pepatung", "at": ["bank"], "rare": 0, "when": ["day"], "shy": true, "bug": true, "art": ["dragon", "c9463a", "bfe0ea"],
		"n": ["蜻蜓", "Dragonfly", "Pepatung"],
		"d": ["在静水上空捕食蚊子。", "Hunts mosquitoes over still water.", "Memburu nyamuk di atas air yang tenang."]},
	{"id": "riang", "at": ["forest"], "rare": 0, "when": ["dusk"], "shy": true, "bug": true, "art": ["beetle", "5a6a3a", "c9d9c2", 0],
		"n": ["蝉", "Cicada", "Riang-riang"],
		"d": ["天色暗下来时，林边满是它的叫声。", "Its song fills the forest's edge as the light goes.", "Bunyinya memenuhi pinggir hutan ketika hari mulai gelap."]},
	{"id": "kumbang", "at": ["forest", "field"], "rare": 1, "when": ["dusk", "night"], "bug": true, "art": ["beetle", "3a2a22", "6a4a36", 1],
		"n": ["独角仙", "Rhinoceros Beetle", "Kumbang Badak"],
		"d": ["会钻进椰树的树心；长角的是雄虫。", "Bores into the crown of coconut palms; the horn belongs to the male.", "Mengorek umbut pokok kelapa; yang bertanduk itu kumbang jantan."]},
	{"id": "kelip", "at": ["bank"], "rare": 1, "when": ["night"], "shy": true, "bug": true, "art": ["glow", "d9f06a", "3a3a2a"],
		"n": ["萤火虫", "Firefly", "Kelip-kelip"],
		"d": ["河边整棵树上的萤火虫，会在黑暗里一起闪亮。", "By the river, whole trees of them flash together in the dark.", "Di tepi sungai, sepokok penuh kelip-kelip berkelip serentak dalam gelap."]},
	{"id": "katak", "at": ["bank"], "rare": 0, "when": ["dusk", "night"], "shy": true, "bug": true, "art": ["frog", "6fa64a", "d9e0a8"],
		"n": ["青蛙", "Frog", "Katak"],
		"d": ["俗话说“椰壳底下的青蛙”，把椰壳当成了整个世界。", "'A frog under a coconut shell', the saying goes, takes the shell for the whole world.", "'Katak di bawah tempurung', kata peribahasa, menyangka tempurung itulah seluruh dunia."]},
]

var g: Game
var got := {}                # kind -> [how many, the longest in cm (0: not measured), the day of the first]
var spots: Array = []        # today's things on the ground: {"p": Vector2, "id": kind, "node": Node3D or null, "off": gone for today}
var picked := {}             # number of a spot -> true: taken today
var wet := -9                # the last day it rained
var line := {}               # the line that is out: {"kind", "at", "phase" (wait bite fight show), "t", "till", "id", "size", "pulls", "res"}
var _day := -1
var _shown := false
var _t := 0.0
var _tipped := false
static var _by := {}

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	show(false)
	got = {}
	spots = []
	picked = {}
	wet = -9
	line = {}
	_day = -1

func save() -> Dictionary:
	return {"got": got, "day": _day, "picked": picked.keys(), "wet": wet}

func load_from(d) -> void:
	clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var l = d.get("got", {})
	if typeof(l) == TYPE_DICTIONARY:
		for id: String in l:
			var e = l[id]
			if not kind(id).is_empty() and typeof(e) == TYPE_ARRAY and (e as Array).size() >= 3:
				got[id] = [maxi(1, int(e[0])), maxi(0, int(e[1])), int(e[2])]
	wet = int(d.get("wet", -9))
	_day = int(d.get("day", -1))
	if typeof(d.get("picked")) == TYPE_ARRAY:
		for k in d["picked"]:
			picked[int(k)] = true

# ---------- what there is ----------

static func kind(id: String) -> Dictionary:
	if _by.is_empty():
		for k: Dictionary in KINDS:
			_by[k["id"]] = k
	return _by.get(id, {})

## Which section of the book a kind belongs in.
static func page(k: Dictionary) -> String:
	if bool(k.get("bug", false)):
		return "small"
	var at: String = (k["at"] as Array)[0]
	if at == "sea" or at == "shore":
		return at
	return "fresh" if at == "river" or at == "pond" else "plants"

static func tx(a) -> String:
	return str((a as Array)[L.lang])

static func name_of(id: String) -> String:
	var k := kind(id)
	return tx(k["n"]) if not k.is_empty() else id

## The hour as the kinds know it: "day", "dusk" (from tools down to bedtime) or "night".
func hour() -> String:
	var t: float = g.sky.t
	if t >= D.WAKE_AT or t < D.WORK_END:
		return "day"
	return "dusk" if t < D.SLEEP_AT else "night"

## Does a kind live here at all (the place, the monsoon, the fruit season)?
func lives(k: Dictionary) -> bool:
	if k.has("site") and not (k["site"] as Array).has(Terrain.site_id):
		return false
	if k.has("season") and g.story.season() != str(k["season"]):
		return false
	return not bool(k.get("fruit", false)) or g.story.fruit()

## ...and is it about just now (the hour, the rain)?
func about(k: Dictionary) -> bool:
	if not lives(k):
		return false
	if k.has("when") and not (k["when"] as Array).has(hour()):
		return false
	return not bool(k.get("rain", false)) or wet >= g.day - 1

## One of the kinds found in such a place, the commoner ones oftener. `now`: only those about at this hour.
func _roll(where: String, rng: RandomNumberGenerator, now: bool) -> Dictionary:
	var pool: Array = []
	var sum := 0.0
	var also := where   # with no pond in this place, its fish keep to the quiet water of the river; with no river, the river fish to the lake
	if where == "river" and not Terrain.has_pond():
		also = "pond"
	elif where == "pond" and not Terrain.has_river():
		also = "river"
	for k: Dictionary in KINDS:
		if ((k["at"] as Array).has(where) or (k["at"] as Array).has(also)) and (about(k) if now else lives(k)):
			pool.append(k)
			sum += float(WEIGHT[int(k["rare"])])
	if pool.is_empty():
		return {}
	var x := rng.randf() * sum
	for k: Dictionary in pool:
		x -= float(WEIGHT[int(k["rare"])])
		if x <= 0.0:
			return k
	return pool[-1]

func found() -> int:
	return got.size()

static func total() -> int:
	return KINDS.size()

func has(id: String) -> bool:
	return got.has(id)

## Where and when to look for a kind, for the pages of the book that are still empty: "River · after dark".
func hint(k: Dictionary) -> String:
	var parts: PackedStringArray = []
	var at: PackedStringArray = []
	for w: String in k["at"]:
		if w == "pond" and not Terrain.has_pond():
			w = "river"
		elif w == "river" and not Terrain.has_river():
			w = "pond"
		at.append(L.t("fd_at_" + w))
	parts.append(" / ".join(at))
	if k.has("when"):
		var hs: PackedStringArray = []
		for h: String in k["when"]:
			hs.append(L.t("fd_when_" + h))
		parts.append(" / ".join(hs))
	if bool(k.get("rain", false)):
		parts.append(L.t("fd_rain"))
	if bool(k.get("fruit", false)):
		parts.append(L.t("fd_fruit"))
	if k.has("season"):
		parts.append(L.t("fd_season_" + str(k["season"])))
	if k.has("site"):
		parts.append(L.t("fd_site"))
	return " · ".join(parts)

# ---------- a line in the water ----------

static func water_kind(c: Vector2) -> String:
	if Terrain.shore(c.x, c.y) < 0.3:
		return "sea"
	return "pond" if Terrain.pond_dist(c.x, c.y) < 0.5 else "river"

## Where a line cast from `pos` would lie, and in what water: {"at", "kind"}, or {} when there is no water in reach.
func water_at(pos: Vector2, face: Vector2) -> Dictionary:
	if Terrain.water_dist(pos.x, pos.y) > REACH:
		return {}
	var best := Vector2.INF
	var bs := 1e9
	for r: float in CAST:
		for k in 12:
			var d := Vector2.RIGHT.rotated(TAU * k / 12.0)
			var c := pos + d * r
			var t := Vector2i(floori(c.x), floori(c.y))
			if Terrain.water_dist(c.x, c.y) > -0.1 or g.occ.has(t) or g.terrain.tile(t.x, t.y) != Terrain.WATER:
				continue
			var sc := r - 0.5 * d.dot(face)   # near, and the way one is looking
			if sc < bs:
				bs = sc
				best = c
	return {} if best == Vector2.INF else {"at": best, "kind": water_kind(best)}

func fishing() -> bool:
	return not line.is_empty()

func cast(w: Dictionary) -> void:
	line = {"kind": str(w["kind"]), "at": w["at"], "phase": "wait", "t": 0.0, "till": 0.0, "id": "", "size": 0, "pulls": 0, "res": {}}
	_wait()

func stop() -> void:
	line = {}

func _wait() -> void:
	var k := 1.0
	if g.sky.raining or hour() == "dusk":   # they feed in the rain, and as the light goes
		k = 0.7
	line["phase"] = "wait"
	line["till"] = float(line["t"]) + randf_range(BITE_WAIT[0], BITE_WAIT[1]) * k
	line["id"] = ""
	line["pulls"] = 0

## A step of the line. Says what has just happened: "" nothing, "bite" (pull now), "tug" (pull again), "away" (too
## late), "recast" (the line is out again after a catch).
func step(dt: float) -> String:
	if line.is_empty():
		return ""
	line["t"] = float(line["t"]) + dt
	if float(line["t"]) < float(line["till"]):
		return ""
	match str(line["phase"]):
		"wait":
			var k := _roll(str(line["kind"]), RandomNumberGenerator.new(), true)
			if k.is_empty():   # nothing lives in this water at this hour
				line["till"] = float(line["t"]) + 4.0
				line["none"] = true
				return ""
			line.erase("none")
			line["id"] = k["id"]
			var s: Array = k.get("size", [10, 20])
			line["size"] = int(round(lerpf(float(s[0]), float(s[1]), pow(randf(), 1.8))))
			line["phase"] = "bite"
			line["till"] = float(line["t"]) + float(WINDOW[int(k["rare"])])
			return "bite"
		"bite":
			_wait()
			return "away"
		"fight":
			line["phase"] = "bite"
			line["till"] = float(line["t"]) + float(WINDOW[int(kind(str(line["id"]))["rare"])]) * 0.9
			return "tug"
		"show":
			_wait()
			return "recast"
	return ""

## The player pulls. "early": nothing was on, and the fish are warier for it; "pulled": it fights, wait for the next
## tug; "caught": landed (line["res"] says what); "": nothing to pull at.
func pull(u: Agents.Unit) -> String:
	if line.is_empty():
		return ""
	match str(line["phase"]):
		"wait":
			line["till"] = minf(float(line["till"]) + SCARED, float(line["t"]) + BITE_WAIT[1] + SCARED)
			return "early"
		"bite":
			line["pulls"] = int(line["pulls"]) + 1
			var k := kind(str(line["id"]))
			if int(line["pulls"]) < int(PULLS[int(k["rare"])]):
				line["phase"] = "fight"
				line["till"] = float(line["t"]) + randf_range(TUG_GAP[0], TUG_GAP[1])
				return "pulled"
			line["res"] = take(u, str(line["id"]), int(line["size"]))
			line["phase"] = "show"
			line["till"] = float(line["t"]) + SHOW
			return "caught"
	return ""

# ---------- into the basket ----------

## Something is caught or picked up: counted, measured, and into the stores. Returns {"id", "new" (the first of its
## kind), "n" (how many by now), "size", "record" (the longest yet), "get": {good: amount}}.
func take(u: Agents.Unit, id: String, size := 0, from: Node3D = null) -> Dictionary:
	var k := kind(id)
	if k.is_empty():
		return {}
	var first := not got.has(id)
	var e: Array = got.get(id, [0, 0, g.day])
	var record := size > 0 and size > int(e[1]) and not first
	e[0] = int(e[0]) + 1
	e[1] = maxi(int(e[1]), size)
	got[id] = e
	var out := {"id": id, "new": first, "n": int(e[0]), "size": size, "record": record, "get": {}}
	var at := u.node.position + Vector3(0, 0.9, 0) if u != null and is_instance_valid(u.node) else Vector3.ZERO
	for r: String in k.get("get", {}):
		var n := float(k["get"][r])
		if g.res.has(r) and n > 0.0:
			var took := g.add(r, n, at)
			if took > 0.0:
				out["get"][r] = int(took)
	if u != null:
		g.gathered.emit(at, out["get"], from)
	g.stats["finds"] = int(g.stats.get("finds", 0)) + 1
	g.bonds.cheer(0.5 if first else 0.1)
	if u != null:
		g.hayat.did(u, "catch" if size > 0 else "find")
	return out

# ---------- things lying about ----------

## What kind of ground a spot is, for what may lie there: "shore", "bank", "forest", "field", or "" (nothing lies here).
func ground(p: Vector2) -> String:
	var t := Vector2i(floori(p.x), floori(p.y))
	if g.occ.has(t) or not g.terrain.walkable(t.x, t.y):
		return ""
	var tile := g.terrain.tile(t.x, t.y)
	if tile != Terrain.GRASS and tile != Terrain.SAND and tile != Terrain.CLEARED:
		return ""
	var wd := Terrain.water_dist(p.x, p.y)
	if wd < 0.25:
		return ""
	var sh := Terrain.shore(p.x, p.y)
	if tile == Terrain.SAND and sh < 3.5:
		return "shore"
	if wd < 1.4 and sh > 3.0:
		return "bank"
	var f := Terrain.forest(p.x, p.y, true)
	if f > -1.8 and f < 0.2:
		return "forest"
	return "field" if tile == Terrain.GRASS and f < -2.5 else ""

## Dawn (and a kampung just opened): what lies about today. The same day in the same place lays out the same things.
func scatter() -> void:
	var was := _shown
	show(false)
	if _day != g.day:
		picked = {}
	_day = g.day
	spots = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([g.day, Terrain.site_id, 4711])
	var want: Dictionary = SPOTS.duplicate()
	var left := 0
	for w: String in want:
		left += int(want[w])
	for n in 900:
		if left <= 0:
			break
		var p := Vector2(rng.randf_range(2.0, Terrain.N - 2.0), rng.randf_range(2.0, Terrain.N - 2.0))
		var w := ground(p)
		if w == "" or int(want[w]) <= 0:
			continue
		var close := false
		for s: Dictionary in spots:
			close = close or (s["p"] as Vector2).distance_to(p) < APART
		if close:
			continue
		var k := _roll(w, rng, false)
		if k.is_empty():
			continue
		spots.append({"p": p, "id": k["id"], "node": null, "off": false})
		want[w] = int(want[w]) - 1
		left -= 1
	show(was)

## Is a spot there to be picked up just now?
func there(i: int) -> bool:
	if i < 0 or i >= spots.size() or picked.has(i):
		return false
	var s: Dictionary = spots[i]
	if bool(s["off"]) or not about(kind(str(s["id"]))):
		return false
	var p: Vector2 = s["p"]
	return not g.occ.has(Vector2i(floori(p.x), floori(p.y)))

## Whether the things on the ground are to be seen (they are while the player walks about as somebody).
func show(on: bool) -> void:
	_shown = on
	for i in spots.size():
		_node(i)

func _node(i: int) -> void:
	var s: Dictionary = spots[i]
	var want := _shown and there(i)
	var n: Node3D = s["node"]
	if want and n == null and g.agents != null:
		var p: Vector2 = s["p"]
		n = FindArt.marker(kind(str(s["id"])))
		n.position = Vector3(p.x, g.terrain.walk_y(p.x, p.y), p.y)
		n.rotation.y = fposmod(p.x * 7.3 + p.y * 3.1, TAU)
		g.agents.add_child(n)
		s["node"] = n
	elif not want and n != null:
		if is_instance_valid(n):
			n.queue_free()
		s["node"] = null

## The nearest thing in reach of somebody standing at `pos`: the number of its spot, or -1.
func near(pos: Vector2) -> int:
	var best := -1
	var bd := NEAR
	for i in spots.size():
		var d := (spots[i]["p"] as Vector2).distance_to(pos)
		if d < bd and there(i):
			bd = d
			best = i
	return best

## Somebody picks up what lies at a spot. Returns as take() does, or {} when it is no longer there.
func pick(u: Agents.Unit, i: int) -> Dictionary:
	if not there(i):
		return {}
	picked[i] = true
	var res := take(u, str(spots[i]["id"]), 0, spots[i]["node"])
	_node(i)
	return res

## Every step: the rain is remembered, and the things on the ground come and go with the hour.
func tick(dt: float) -> void:
	if g.sky.raining:
		wet = g.day
	if _day != g.day:
		scatter()
	if not _shown:
		return
	var now := Time.get_ticks_msec() * 0.001
	for i in spots.size():
		var n: Node3D = spots[i]["node"]
		if n != null and is_instance_valid(n):
			FindArt.sway(n, now + i * 1.7)
	_t -= dt
	if _t <= 0.0:   # the hour turns, a house is built over one
		_t = 1.0
		for i in spots.size():
			_node(i)

## The shy ones take fright at somebody who comes up fast, and are gone for the day. `haste`: how far the stick is
## pushed (0..1). Says how many fled.
func startle(walker: Agents.Unit, haste: float) -> int:
	if walker == null or haste <= CREEP:
		return 0
	var fled := 0
	for i in spots.size():
		var s: Dictionary = spots[i]
		if not bool(kind(str(s["id"])).get("shy", false)) or (s["p"] as Vector2).distance_to(walker.pos) > SHY_AT or not there(i):
			continue
		s["off"] = true
		fled += 1
		var p: Vector2 = s["p"]
		var at := Vector3(p.x, g.terrain.walk_y(p.x, p.y) + 0.3, p.y)
		g.floater.emit(at, "", "walk")
		g.sound.emit("tap", at)
		_node(i)
		if not _tipped and not g.loading:
			_tipped = true
			g.toast.emit(L.t("fd_shy_tip"), 0)
	return fled
