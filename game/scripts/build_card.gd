class_name BuildCard
extends RefCounted
## What a building is for, and what it would do for this kampung, before it is built.
##
## Three things are shown, all from the same facts:
##   the strip   in the placing bar: one line what it is for and up to four facts. A tap on a building in the menu starts
##               the placing at once, as it always did, and the facts come along: nobody has to press anything more.
##   the card    everything (five facts, the price, the next level) on a card: by the small "i" on a building in the menu, by a
##               tap on the strip, and by a tap on a building that cannot be built yet (it says what is missing).
##   the ring    on the ground, how far a well, a tower, a fire watch, a nursery or a lumber camp reaches.
##
## The figures are the game's own. `look` puts the building among the others for a moment, lets Game work out the needs and
## happiness as it does twice a second, reads them, and puts everything back as it was: nothing is built, nobody is told
## and no random number is drawn. So a new need or a changed weight in game.gd is right here by itself.
## --check=buildcard builds every one of them and compares.

const MOST := 5             # facts on the card...
const MOST_STRIP := 4       # ...and in the placing bar
const MOST_DECOR := 2
const TRIP := 6.0           # seconds to the stores taken for a building that has no spot yet

## What it is for, in one short line. (A building that is not listed shows the first sentence of its description.)
const FOR := {
	"rumah": ["有床的家：有空床，新村民才会搬来。", "A home with beds. New people come only when a bed is free.", "Rumah dengan katil. Orang baharu datang jika ada katil kosong."],
	"rumah_panjang": ["许多家庭同住的大屋，床位比高脚屋多。", "One long roof for many families: more beds than a stilt house.", "Satu bumbung untuk banyak keluarga: lebih banyak katil."],
	"padang": ["傍晚来跑步、拔河，运动会也在这里比赛。", "Races and tug of war of an evening, and the contests of Sports Day.", "Lumba lari dan tarik tali waktu petang, juga acara Hari Sukan."],
	"sepak_raga": ["大家围成一圈踢藤球，不让球落地。", "A ring of players keeps the rattan ball in the air.", "Pemain sebulatan menimang bola rotan."],
	"sasar": ["在这里练习射箭，靶子是稻草做的。", "Bow and arrow at targets of straw.", "Memanah sasaran jerami."],
	"tepian": ["下河游泳的地方，要建在水边。", "A landing to swim from. It has to stand by the water.", "Tempat mandi dan berenang. Mesti di tepi air."],
	"jalan": ["铺成路，大家走得更快，货物早点到家。", "People walk faster on it, so goods come home sooner.", "Orang berjalan lebih pantas, jadi barang cepat sampai."],
	"tebang": ["砍掉树林，变成能盖房子的草地。", "Turns jungle into meadow you can build on.", "Menjadikan hutan padang yang boleh dibina."],
	"balak": ["砍树取木材。盖什么都要用木材。", "Fells trees for timber. Almost everything is built of it.", "Menebang pokok untuk kayu. Hampir semua binaan perlu kayu."],
	"semaian": ["在砍空的地上种树，让木材一直有。", "Plants new trees where they were felled, so timber never runs out.", "Menanam semula pokok supaya kayu tidak habis."],
	"gudang": ["让每样货物都能多存一些。", "Lets you store more of every good.", "Menambah simpanan bagi setiap barang."],
	"perigi": ["给厨房和工坊打水，附近的田地也长得更好。", "Water for kitchens and workshops; fields close by grow better.", "Air untuk dapur dan bengkel; sawah berdekatan lebih subur."],
	"sawah": ["种稻米，喂饱全村。", "Grows rice to feed the kampung.", "Menanam padi untuk makanan kampung."],
	"jeti": ["捕鱼，给餐桌添一样菜。", "Brings in fish to eat.", "Menangkap ikan untuk dimakan."],
	"pangkalan": ["船夫载人到水上游一圈。对岸再建一座，就有船来往过河。", "A boatman takes people out on the water; with a second landing, across it.", "Pendayung membawa orang bersiar di air; dengan pangkalan kedua, ke seberang."],
	"pemburu": ["猎人进林子带回肉。", "Hunters bring meat from the jungle.", "Pemburu membawa daging dari hutan."],
	"kandang": ["养着村里的水牛，牧人稳稳地带回肉食。", "Keeps the village's buffalo; its herders bring in a steady supply of meat.", "Memelihara kerbau kampung; gembalanya membawa bekalan daging yang tetap."],
	"ladang": ["种辣椒：饭菜更有味，小食摊也要用。", "Grows chillies: tastier food, and the warung needs them.", "Menanam cili: makanan lebih sedap, dan warung memerlukannya."],
	"kebun": ["种香料，商船肯出好价钱。", "Grows spices. Ships pay well for them.", "Menanam rempah. Kapal membeli dengan harga baik."],
	"lombong": ["挖锡。高级升级和武士都要用。", "Digs tin for the best upgrades and for warriors.", "Menggali timah untuk naik taraf tertinggi dan pendekar."],
	"tukar": ["把多的货换成缺的，随时都行。", "Swap what you have too much of for what you lack, any time.", "Tukar barang berlebihan dengan yang kurang, bila-bila masa."],
	"kedai": ["把香料和稻米做成糕点，换来金币。", "Turns spices and rice into kuih that sells for gold.", "Menjadikan rempah dan padi kuih yang dijual untuk emas."],
	"pelabuhan": ["商船靠岸，用你的货换金币。", "Trading ships call here and buy your goods.", "Kapal dagang singgah dan membeli barang anda."],
	"bangsal": ["把木材劈成方木：盖房时一根方木顶两根木材。", "Hews timber into beams. In building, one beam pays for two of timber.", "Menarah kayu jadi kayu tarah. Sebatang menggantikan dua batang kayu."],
	"busut": ["把木材闷烧成木炭，炉火的好燃料。", "Burns timber to charcoal, the fuel of forge and furnace.", "Membakar kayu jadi arang, bahan api relau dan bengkel."],
	"pondok_serat": ["从树皮和野草取纤维，给织布屋用。", "Gathers fibre from bark and wild plants, for weaving.", "Mengambil serat kulit kayu dan tumbuhan liar untuk ditenun."],
	"tenun": ["把纤维织成布。有港口时织得更多。", "Weaves fibre into cloth. More of it once there is a Harbour.", "Menenun serat jadi kain. Lebih banyak apabila ada Pelabuhan."],
	"celup": ["把素布染成蓝、红、褐色，更值钱。", "Dyes cloth blue, red and brown, which is worth more.", "Mencelup kain biru, merah dan perang supaya lebih bernilai."],
	"relau": ["把矿砂加木炭炼成锡块：同一座矿，锡多出一半。", "Smelts the mine's ore with charcoal: half as much tin again from the same mine.", "Melebur bijih lombong dengan arang: timah bertambah separuh lagi."],
	"zirah": ["给武士做皮甲，用水牛皮和藤条。", "Makes hide armour for your warriors, of buffalo hide and rattan.", "Membuat baju kulit untuk pendekar daripada kulit kerbau dan rotan."],
	"gerai_kain": ["卖布做新衣：村民更开心，你收金币。", "Sells cloth for new clothes: happier people, and gold for you.", "Menjual kain untuk baju baharu: penduduk gembira, emas untuk anda."],
	"tukang": ["打造克里斯剑，武士拿了更强。", "Forges keris, so your warriors are stronger.", "Menempa keris supaya pendekar lebih kuat."],
	"lihing": ["酿米酒，让喝酒的族群晚上更热闹。", "Brews rice wine for merry evenings, for those who drink.", "Membuat tuak untuk malam yang meriah, bagi yang minum."],
	"sinseh": ["用香料配药，让大家更健康。", "Makes medicine from spices: better health for all.", "Membuat ubat daripada rempah: kesihatan lebih baik."],
	"chetti": ["把多出来的好货卖到海外，换很多金币。", "Sells what you have to spare abroad, for a lot of gold.", "Menjual barang lebihan ke luar negeri untuk banyak emas."],
	"warung": ["煮熟食：更管饱，大家更开心。", "Cooks meals: they fill people better and make them happier.", "Memasak hidangan: lebih mengenyangkan dan menggembirakan."],
	"tabib": ["照顾病人，让大家更健康。", "Cares for the sick and keeps people well.", "Merawat orang sakit dan menjaga kesihatan."],
	"hospital": ["有病床的医馆，病人好得最快。", "A ward with beds, where the sick recover fastest.", "Wad dengan katil; pesakit sembuh paling cepat."],
	"sekolah": ["有老师教大家读书写字。", "A teacher for the kampung: people want to learn.", "Seorang guru untuk kampung: orang mahu belajar."],
	"akademi": ["学者做研究，每一项都让全村永远受益。", "Scholars make studies, and each one helps for good.", "Cendekiawan mengkaji; setiap kajian berguna selama-lamanya."],
	"rumah_pelawat": ["带游人看名胜，游人付金币。", "Guides show visitors the sights, and the visitors pay gold.", "Pemandu membawa pelawat melihat tarikan; pelawat membayar emas."],
	"balai": ["傍晚大家聚会的地方，过节也更热闹。", "Where everyone meets in the evening; feasts are grander too.", "Tempat semua berkumpul waktu petang; perayaan lebih meriah."],
	"pasar": ["傍晚开市：又好玩，又赚金币。", "An evening market: fun for people, gold for you.", "Pasar waktu petang: hiburan untuk orang, emas untuk anda."],
	"wakaf": ["水边乘凉、看日落的好地方。", "A breezy place by the water to sit and watch the sunset.", "Tempat berangin di tepi air untuk melihat matahari terbenam."],
	"wayang": ["入夜看皮影戏，不下雨就开演。", "Shadow plays after dark, when it does not rain.", "Wayang kulit selepas gelap, jika tidak hujan."],
	"ikan_bakar": ["水边烧鱼：客人吃得开心，付金币。", "Grilled fish by the water: happy guests who pay gold.", "Ikan bakar di tepi air: tetamu gembira dan membayar emas."],
	"kedai_tuak": ["晚上喝一杯米酒的地方，给喝酒的族群。", "A cup of rice wine in the evening, for those who drink.", "Secawan tuak waktu malam, bagi yang minum."],
	"gelanggang": ["训练武士，挡住老虎和海盗。", "Trains warriors who keep off tigers and pirates.", "Melatih pendekar untuk menghalang harimau dan lanun."],
	"menara": ["夜里有人站岗，大家睡得安心。", "A guard at night, so people feel safer.", "Pengawal pada waktu malam; orang rasa lebih selamat."],
	"bomba": ["雷击着火时马上来救。", "Puts out fires before a roof is harmed.", "Memadam kebakaran sebelum bumbung rosak."],
	"masjid": ["马来村民祈祷的地方，干活也更有劲。", "Where Malay villagers pray. They work faster too.", "Tempat orang Melayu beribadat. Mereka juga bekerja lebih pantas."],
	"kaamatan": ["卡达山杜顺人感谢稻神的地方。", "Where the Kadazan-Dusun give thanks for the rice.", "Tempat orang Kadazan-Dusun bersyukur atas padi."],
	"gawai": ["伊班人过达雅节的地方。", "Where the Iban hold their harvest feast.", "Tempat orang Iban menyambut Gawai."],
	"tokong": ["华人村民上香的地方，生意也更好。", "Where Chinese villagers offer incense. Trade earns more too.", "Tempat orang Cina bersembahyang. Perniagaan juga lebih untung."],
	"kuil": ["印度村民祈祷的地方，香料也长得更好。", "Where Indian villagers pray. Spices grow better too.", "Tempat orang India bersembahyang. Rempah juga lebih subur."],
	"kubur": ["安葬穆斯林亲人，让大家心里安宁。", "A resting place for the Muslim dead. It gives peace of mind.", "Tempat bersemadi orang Islam. Memberi ketenangan hati."],
	"kubur_cina": ["安葬华人亲人，让大家心里安宁。", "A resting place for the Chinese dead. It gives peace of mind.", "Tempat bersemadi orang Cina. Memberi ketenangan hati."],
	"kubur_india": ["送别印度亲人，让大家心里安宁。", "Where Indian families say farewell. It gives peace of mind.", "Tempat keluarga India mengucap selamat tinggal. Memberi ketenangan hati."],
	"kubur_kadazan": ["安葬卡达山亲人，让大家心里安宁。", "A resting place for the Kadazan dead. It gives peace of mind.", "Tempat bersemadi orang Kadazan. Memberi ketenangan hati."],
	"datuk_kong": ["路边的拿督公小庙，华人敬奉的守护神。", "A roadside shrine to the guardian spirit of the place.", "Tokong kecil untuk penjaga tempat ini."],
	"beduk": ["叫大家祷告的大鼓。", "A great drum that calls the kampung to prayer.", "Gendang besar yang memanggil orang bersolat."],
	"kuil_kecil": ["路边的印度小庙，里面立着神矛。", "A small Hindu shrine by the wayside, with the spear of Murugan.", "Kuil kecil di tepi jalan dengan vel Murugan."],
	"sininggazanak": ["卡达山人纪念无后亲人的木像。", "A Kadazan figure of wood, so that someone is remembered.", "Patung kayu Kadazan untuk mengenang seseorang."],
	"pandong": ["伊班庆典的供坛，挂着织布。", "An altar for Iban feasts, hung with woven cloth.", "Tempat persembahan gawai Iban, berhias kain pua."],
	"kubur_iban": ["安葬伊班亲人，让大家心里安宁。", "A resting place for the Iban dead. It gives peace of mind.", "Tempat bersemadi orang Iban. Memberi ketenangan hati."],
	"pangkalan_balak": ["上游的木材堆在这里，扎成木排漂到仓库附近。", "Logs from upriver are stacked here and rafted down to the stores.", "Balak dari hulu disusun di sini, lalu dirakit ke hilir dekat stor."],
}
const DECOR_FOR := ["好看。甘榜漂亮，大家更开心一点。", "For looks. A pretty kampung makes people a little happier.", "Untuk hiasan. Kampung yang cantik menggembirakan orang."]

const W := {
	"beds": ["床位", "Beds", "Katil"],
	"stores": ["每样可存", "Room for each good", "Muatan setiap barang"],
	"fare": ["饮食花样", "Variety of food", "Pelbagai makanan"],
	"feeds": ["可养活", "Feeds", "Memberi makan"],
	"about_n": ["约 %d 人", "about %d people", "kira-kira %d orang"],
	"fields": ["附近田园", "Fields close by", "Sawah berdekatan"],
	"in_reach": ["范围内 %d 块", "%d in reach", "%d dalam jarak"],
	"roofs": ["来得及救的房屋", "Roofs in reach", "Bumbung dalam jarak"],
	"trees": ["砍树", "Fells trees", "Menebang pokok"],
	"near_first": ["由近到远", "nearest first", "yang terdekat dahulu"],
	"first_tree": ["最近的树", "Nearest tree", "Pokok terdekat"],
	"no_tree": ["走得到的树：没有", "No tree to walk to", "Tiada pokok"],
	"reach": ["范围", "Reaches", "Jarak"],
	"tiles": ["%d 格", "%d tiles", "%d petak"],
	"tile": ["1 格", "1 tile", "1 petak"],
	"warriors": ["最多武士", "Room for warriors", "Tempat pendekar"],
	"deals": ["每艘船的买卖", "Deals a ship", "Urus niaga sekapal"],
	"rate": ["按船价", "Of the ship price", "Daripada harga kapal"],
	"walk": ["走路速度", "Walking speed", "Kelajuan berjalan"],
	"regrow": ["树林长回来", "Forest comes back", "Hutan pulih"],
	"sooner": ["快十倍", "10× sooner", "10× lebih cepat"],
	"studies": ["研究", "Studies", "Kajian"],
	"studies_n": ["%d 项，永久有效", "%d, each for good", "%d, kekal"],
	"visitor": ["每位游人", "Each visitor pays", "Setiap pelawat"],
	"sickbeds": ["病床", "Sick-beds", "Katil pesakit"],
	"ferry": ["渡口", "Landings", "Pangkalan"],
	"ferry_n": ["%d → %d（两座可过河）", "%d → %d (two make a crossing)", "%d → %d (dua untuk menyeberang)"],
	"cup": ["每杯", "Each cup", "Setiap cawan"],
	"guest": ["每位客人", "Each guest", "Setiap tetamu"],
	"sells": ["卖", "Sells", "Menjual"],
	"uses": ["要用", "Uses", "Memerlukan"],
	"uses_of": ["缺：%s", "Lacks: %s", "Tiada: %s"],
	"workers": ["工人", "Workers", "Pekerja"],
	"free_n": ["%d（空闲 %d）", "%d (%d free)", "%d (%d lapang)"],
	"none_free": ["%d（没人空闲）", "%d (nobody free)", "%d (tiada yang lapang)"],
	"few_free": ["%d（只有 %d 人空闲）", "%d (only %d free)", "%d (hanya %d lapang)"],
	"families": ["新家庭会来", "Will move here", "Akan berpindah"],
	"hero": ["英雄加入", "A hero joins", "Wira menyertai"],
	"tigers": ["之后老虎和海盗可能会来", "Tigers and pirates may come after this", "Harimau dan lanun mungkin datang selepas ini"],
	"fx_work": ["马来村民干活", "Malay villagers work", "Kerja orang Melayu"],
	"fx_trade": ["买卖赚金币", "Gold from trade", "Emas daripada dagangan"],
	"fx_spice": ["香料和辣椒", "Spices and chillies", "Rempah dan cili"],
	"fx_padi": ["稻米收成", "Rice harvest", "Hasil padi"],
	"fx_hunt": ["猎到的肉", "Meat from hunting", "Daging buruan"],
	"fx_guard": ["武士力量", "Warriors' strength", "Kekuatan pendekar"],
	"already": ["已经 %d%%", "already %d%%", "sudah %d%%"],
	"room_n": ["可招待 %d 人", "room for %d", "untuk %d orang"],
	"beauty": ["美观", "Beauty", "Kecantikan"],
	"tree_gone": ["变成草地，不再长树", "Becomes meadow for good", "Menjadi padang selamanya"],
	"by_axe": ["伐木工来砍", "Your woodcutters do it", "Penebang akan buat"],
	"free": ["免费", "Free", "Percuma"],
	"next": ["升到 2 级：%s", "At level 2: %s", "Pada tahap 2: %s"],
	"note_goods": ["~ 等它的货进了仓库以后", "~ once its goods are in the stores", "~ setelah barangnya ada dalam simpanan"],
	"note_meals": ["~ 等大家吃上熟食以后（约一天）", "~ once people eat its meals (about a day)", "~ setelah hidangannya dimakan (kira-kira sehari)"],
	"note_troops": ["~ 训练好 %d 名武士以后", "~ once %d warriors are trained", "~ setelah %d pendekar dilatih"],
	"note_crew": ["按工人到齐计算", "Counted with all its workers", "Dikira dengan semua pekerja"],
	"short": ["还差 %d", "%d short", "kurang %d"],
	"now_have": ["现有 %d 座，最多 %d 座", "You have %d of %d", "Ada %d daripada %d"],
	"have_one": ["甘榜里已经有了", "Your kampung has one already", "Kampung sudah ada satu"],
	"more_palace": ["升级王宫可以多建", "A bigger palace allows more", "Istana lebih besar membenarkan lebih banyak"],
	"spot": ["选地方", "Choose the spot", "Pilih tapak"],
	"raft": ["木排", "A raft", "Rakit"],
	"raft_n": ["每%d根木材扎一排", "of every %d logs", "setiap %d batang"],
}

static func w(key: String, args: Array = []) -> String:
	var s: String = (W[key] as Array)[L.lang]
	return s if args.is_empty() else s % args

# ---------- what it is for ----------

static func purpose(id: String) -> String:
	if FOR.has(id):
		return (FOR[id] as Array)[L.lang]
	if L.T.has("d_" + id):
		var t := L.t("d_" + id)
		for stop: String in ["。", ". "]:
			if t.contains(stop):
				return t.get_slice(stop, 0) + stop.strip_edges()
		return t
	return DECOR_FOR[L.lang]

# ---------- the figures ----------

## A building that stands nowhere: full of workers, at the spot pointed at (or at none).
static func _stand_in(g: Game, id: String, at := Vector2i(-1, -1), turn := 0) -> Game.Bld:
	var b := Game.Bld.new()
	b.id = id
	b.turn = turn
	b.i = at.x
	b.j = at.y
	b.slots = D.slots(id, 1)
	b.workers = b.slots
	if D.B[id].has("pour"):   # (only those who drink keep a tavern)
		b.workers = mini(b.slots, g.hosts())
	b.trip = TRIP
	if at.x >= 0:
		var c := b.center()
		if id in ["sawah", "kebun", "kandang", "ladang"]:   # (as Game.recompute has it)
			for p in g.blds:
				if p.id == "perigi" and p.center().distance_to(c) < WELL:
					b.boost = maxf(b.boost, 0.05 + 0.05 * p.lvl)
		elif id == "pondok_serat" and g.by_forest(c):
			b.boost = D.FOREST_EXTRA
		if D.B[id].has("out"):
			var near: Game.Bld = null
			for s in g.blds:
				if D.is_store(s.id) and (near == null or s.center().distance_squared_to(c) < near.center().distance_squared_to(c)):
					near = s
			if near != null:
				b.trip = g.path_time(Vector2(c.x, b.j + b.d() + 0.45), g.door(near))
	return b

const WELL := 4.2   # how near a field must be to a well (Game.recompute)

## The kampung's figures as they are ("" as id), or as they would be with one of these more. `ready`: its goods are in the
## stores too, or its warriors trained. Whatever is touched is put back before this returns.
static func look(g: Game, id := "", ready := false) -> Dictionary:
	var was := {"needs": g.needs, "svc": g.svc, "happy": g.happy, "harmony": g.harmony, "fx": g.fx, "beauty": g.beauty, "seri": g.seri,
		"res": g.res, "meal_share": g.meal_share, "troops": g.troops}
	g.needs = g.needs.duplicate()
	var seri := g.seri
	if id != "":
		var def: Dictionary = D.B[id]
		var b := _stand_in(g, id)
		if ready:
			g.res = g.res.duplicate()
			var r := gives(id)
			if r == "makanan":
				g.meal_share = maxf(g.meal_share, minf(1.0, _fed(g, b) / maxf(1.0, float(g.pop))))
			elif r != "":
				g.res[r] = maxf(float(g.res[r]), float(g.pop))
			if def.has("troops"):
				g.troops += int(def["troops"][1])
		g.blds.append(b)
		g.beauty += float(def.get("beauty", 0.0))
		var fx0 := int(g.fx.get("seri", 0))
		var har0 := g.harmony
		g._refresh_effects()
		seri += int(def.get("seri", 0)) + int(g.fx.get("seri", 0)) - fx0 + int(D.HARMONY_SERI[g.harmony]) - int(D.HARMONY_SERI[har0])
	g._refresh_needs()
	g.seri = seri
	var out := {"happy": g.happy, "needs": g.needs, "seri": seri, "tax": g.tax_rate(), "harmony": g.harmony}
	if id != "":
		g.blds.pop_back()
	for k: String in was:
		g.set(k, was[k])
	return out

## The goods that come out of it ("" none).
static func gives(id: String) -> String:
	if id == "pemburu":
		return "daging"
	for r: String in D.B[id].get("out", {}):
		return r
	return ""

## How many people its food would feed, day and night, at the pace of today. `net`: less the food that goes into it (as
## Game.food_net counts it).
static func _fed(g: Game, b: Game.Bld, net := false) -> float:
	var r := gives(b.id)
	if not (r in D.FOOD or r == "makanan"):
		return 0.0
	var hungry := g.hungry   # (they work at half speed while they are hungry: that is not how it stays)
	g.hungry = false
	var n := g.day_rate(b) * (D.MEAL_FEEDS if r == "makanan" else 1.0) / maxf(0.01, D.EAT * g.rule("eat"))
	g.hungry = hungry
	if net and r == "makanan":
		var def: Dictionary = D.B[b.id]
		var eaten := 0.0
		for k: String in def.get("in", {}):
			eaten += float(def["in"][k]) if k in D.FOOD else 0.0
		var alt := 0.0
		for k: String in def.get("any", {}):
			alt = maxf(alt, float(def["any"][k]) if k in D.FOOD else 0.0)
		n *= maxf(0.0, 1.0 - (eaten + alt) / (float(def["out"][r]) * D.MEAL_FEEDS))
	return n

## What it makes a minute with everybody at work: the figure its own panel will show.
static func _makes(g: Game, b: Game.Bld) -> float:
	if b.id == "pemburu":
		return g.day_rate(b)
	var hungry := g.hungry
	g.hungry = false
	var n := float(g.rate(b).get(gives(b.id), 0.0))
	g.hungry = hungry
	return n

static func _n(v: float) -> String:
	return str(int(round(v))) if v >= 10.0 or absf(v - round(v)) < 0.05 else "%.1f" % v

## One more would be one too many: it is unique and stands, or is being built. Then there is nothing to foretell.
static func stands(g: Game, id: String) -> bool:
	return D.B[id].get("unique", false) and g.count(id) > 0

## The prosperity one of them is worth at a level, by itself.
static func _seri(id: String, lvl: int) -> int:
	return int(D.B[id].get("seri", 0)) * lvl + int(D.effects(id, lvl).get("seri", 0))

static func _pct(v: float) -> int:
	return int(round(v * 100.0))

## The facts, best first, at most `most`: each {"k": what it is, "icon", "word", "text", "tone"}, some with "parts": [[picture,
## text], ...] instead of a text. "note" (kept with the first of them) says on what condition a figure with "~" holds.
static func facts(g: Game, id: String, most := MOST, at := Vector2i(-1, -1), turn := 0) -> Array:
	var def: Dictionary = D.B[id]
	var all: Array = []
	var add := func(rank: int, k: String, icon: String, word: String, text: String, tone := "", parts: Array = []) -> void:
		all.append({"rank": rank, "n": all.size(), "k": k, "icon": icon, "word": word, "text": text, "tone": tone, "parts": parts})
	if D.tool(id):
		add.call(90, "tool", "tree", w("tree_gone"), "", "good")
		add.call(80, "axe", "balak1", w("by_axe"), "")
		return all
	var b := _stand_in(g, id, at, turn)
	# ---- what it does itself ----
	if def.has("pop"):
		var beds := 0
		for o in g.blds:
			beds += g.beds(o)
		add.call(100, "beds", "bed", w("beds"), "%d → %d" % [beds, beds + int(def["pop"][1])], "good")
	if def.has("store"):
		add.call(100, "store", "box", w("stores"), "%d → %d" % [g.cap, g.cap + int(def["store"][1])], "good")
	if def.has("troops"):
		add.call(100, "troops", "shield", w("warriors"), str(int(def["troops"][1])), "good")
	var r := gives(id)
	if def.has("sell") and def.get("abroad", false):
		var goods: Array = []
		for k: String in def["sell"]:
			if g.good_known(k):
				goods.append([k, ""])
		add.call(100, "sells", "coin", w("sells"), "", "good", goods)
	elif r != "":
		add.call(100, "out", r, L.t(r), ("~" if id == "pemburu" else "") + _n(_makes(g, b)) + L.t("per_min_s"), "good")
		var fed := _fed(g, b, true)
		if fed >= 0.5:
			add.call(98, "feeds", "food", w("feeds"), w("about_n", [int(round(fed))]), "good")
	match id:
		"perigi":
			var n := 0
			if at.x >= 0:
				for o in g.blds:
					if o.id in ["sawah", "kebun", "kandang", "ladang"] and o.center().distance_to(b.center()) < WELL:
						n += 1
			add.call(99, "well", "up", w("fields"), "+10%" + ("  · " + w("in_reach", [n]) if at.x >= 0 else ""), "good" if at.x < 0 or n > 0 else "")
		"menara": add.call(76, "reach", "target", w("reach"), w("tiles", [5]))
		"bomba":
			add.call(100, "reach", "target", w("reach"), w("tiles", [int(Hazard.reach_of(1))]), "good")
			if at.x >= 0:
				var n := 0
				for o in g.blds:
					if Works.takes(o.id) and o.center().distance_to(b.center()) <= Hazard.reach_of(1):
						n += 1
				add.call(99, "roofs", "home", w("roofs"), str(n), "good")
		"balak":
			if at.x >= 0:   # how far they have to walk: that is what the place is chosen by
				var n: int = g.woods.nearest(at.x, at.y, b.w(), b.d())
				if n < 0:
					add.call(99, "trees", "tree", w("no_tree"), "", "bad")
				else:
					add.call(99, "trees", "tree", w("first_tree"), w("tile") if n == 1 else w("tiles", [n]), "good" if n <= D.CHOP_RANGE else "")
			else:
				add.call(76, "trees", "tree", w("trees"), w("near_first"))
		"semaian":
			add.call(100, "regrow", "tree", w("regrow"), w("sooner"), "good")
			add.call(76, "reach", "target", w("reach"), w("tiles", [int(D.PLANT_RANGE)]))
		"jalan": add.call(100, "walk", "walk", w("walk"), "×%.1f" % float(D.ROAD_SPEED[1]), "good")
		"laluan": add.call(100, "walk", "walk", w("walk"), "×%.2f" % D.PATH_SPEED, "good")
		"tukar": add.call(100, "rate", "coin", w("rate"), "%d%%" % _pct(float(D.MARKET_RATE[1])))
		"pelabuhan": add.call(100, "deals", "trade", w("deals"), "3", "good")
		"akademi": add.call(97, "studies", "book", w("studies"), w("studies_n", [D.STUDIES.size()]), "good")
		"rumah_pelawat": add.call(100, "visitor", "coin", w("visitor"), "%d+" % (int(Tours.PAY["land"]) + int(Tours.PAY["leave"])), "good")
		"tabib": add.call(82, "sickbeds", "bed", w("sickbeds"), str(1 + (ModelsTown.TABIB_COTS[0] as Array).size()))
		"hospital": add.call(82, "sickbeds", "bed", w("sickbeds"), "6")
		"pangkalan": add.call(100, "ferry", "trade", w("ferry"), w("ferry_n", [g.count(id), g.count(id) + 1]), "good" if g.count(id) > 0 else "")
		"pangkalan_balak": add.call(100, "raft", "kayu", w("raft"), w("raft_n", [int(LogRaft.LOGS)]), "good")
		"kedai_tuak": add.call(82, "guest", "coin", w("cup"), "+%d" % int(D.CUP_PRICE), "good")
		"ikan_bakar": add.call(82, "guest", "coin", w("guest"), "+%d" % int(D.GRILL_PRICE), "good")
		"warung": add.call(71, "guest", "coin", w("guest"), "+%d" % int(D.WARUNG_PRICE), "good")
	# ---- what it changes in this kampung ----
	var note := ""
	if not stands(g, id):
		var now := look(g)
		var then := look(g, id)
		var soon := then   # (at once; `then` may be what comes a little later)
		if def.has("out") or def.has("troops") or id == "pemburu":   # some of it comes only with the goods, or the warriors
			var later := look(g, id, true)
			if float(later["happy"]) > float(then["happy"]) + 0.05:
				soon = then
				then = later
				note = w("note_troops", [int(def["troops"][1])]) if def.has("troops") else w("note_meals" if r == "makanan" else "note_goods")
		var sign := "~" if note != "" else ""
		var h0 := int(round(float(now["happy"])))
		var h1 := int(round(float(then["happy"])))
		if h1 != h0:
			add.call(95, "happy", "smile", L.t("happy"), "%d → %s%d" % [h0, sign, h1], "good" if h1 > h0 else "bad")
		var ups: Array = []
		for k: String in D.NEEDS:
			var n0 := _pct(float(now["needs"][k]))
			var n1 := _pct(float(then["needs"][k]))
			if n0 != n1:
				ups.append([absf(n1 - n0) * float(D.NEED_W[k]), k, n0, n1])
			elif def.get("serve", {}).has(k):
				ups.append([0.0, k, n0, n1])
		ups.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		for m in mini(2, ups.size()):
			var k: String = ups[m][1]
			var t := "%d%% → %s%d%%" % [ups[m][2], sign if _pct(float(soon["needs"][k])) != ups[m][3] else "", ups[m][3]]
			if ups[m][0] == 0.0:
				t = w("already", [ups[m][2]]) if ups[m][2] >= 85 else w("room_n", [D.serve(id, k, 1)])
			add.call([91, 75][m] if ups[m][0] > 0.0 else 77, k, D.NEED_ICON[k], w("fare") if k == "food" else L.t("need_" + k), t, "good" if ups[m][3] > ups[m][2] else ("bad" if ups[m][3] < ups[m][2] else ""))
		if int(then["seri"]) != int(now["seri"]):
			add.call(73, "seri", "seri", L.t("seri"), "%d → %d" % [now["seri"], then["seri"]], "good")
	else:   # it stands already: what one of them does
		for k: String in def.get("serve", {}):
			add.call(91, k, D.NEED_ICON[k], L.t("need_" + k), w("room_n", [D.serve(id, k, 1)]), "good")
		var share := D.FAITH_REST if def.get("rest", false) else D.FAITH_SHARE * int(g.comm.get(def.get("faith", ""), 0)) / maxf(1.0, g.pop)
		if share > 0.0:
			add.call(91, "faith", "faith", L.t("need_faith"), "+%d%%" % _pct(share), "good")
		if _seri(id, 1) > 0:
			add.call(73, "seri", "seri", L.t("seri"), "+%d" % _seri(id, 1), "good")
	if def.has("beauty"):
		add.call(96, "beauty", "decor", w("beauty"), "+" + _n(float(def["beauty"])), "good")
	var e := D.effects(id, 1)
	for k: String in e:
		if k != "seri":
			add.call(84 if k != "guard" else 74, "fx_" + k, Game.FX_ICON[k], w("fx_" + k), "+%d%%" % _pct(e[k]), "good")
	# ---- who comes, what it needs ----
	if (id == "menara" or id == "gelanggang") and g.calm() and not g.peace:
		add.call(86, "tigers", "warn", w("tigers"), "", "warn")
	var open := g.welcome()
	for c: String in D.COMM:
		if not open.has(c) and (D.COMM_INFO[c]["sig"] as Array).has(id):
			add.call(80, "comes", "c_" + c, w("families"), L.t("c_" + c), "good")
	for h: String in D.HERO_ORDER:
		if D.HEROES[h]["unlock"] == id and g.hero_lvl(h) == 0:
			add.call(50, "hero", "hero", w("hero"), L.t("h_" + h), "good")
	var parts: Array = []
	var lack := false
	for k: String in def.get("in", {}):
		var no := _none(g, k)
		lack = lack or no
		parts.append([k, str(int(def["in"][k])), "bad" if no else ""])
	if def.has("any"):
		var no := true
		for k: String in def["any"]:
			no = no and _none(g, k)
		lack = lack or no
		var first := true
		for k: String in def["any"]:
			if g.good_known(k):
				parts.append([k, str(int(def["any"][k])), "bad" if no else "", not first])   # (this one or the one before it)
				first = false
	for key: String in ["pour", "grill", "keep"]:
		for k: String in def.get(key, {}):
			lack = lack or (key != "keep" and _none(g, k))
			parts.append([k, "", "bad" if key != "keep" and _none(g, k) else ""])
	if not parts.is_empty():
		add.call(93 if lack or def.has("in") else 72, "uses", "cart", w("uses"), "", "bad" if lack else "", parts)
	if b.slots > 0:
		var fr := g.free_pop
		add.call(60 if fr >= b.slots else 89, "workers", "worker", w("workers"), w("free_n", [b.slots, fr]) if fr >= b.slots else (w("few_free", [b.slots, fr]) if fr > 0 else w("none_free", [b.slots])), "" if fr >= b.slots else "warn")
		if fr < b.slots and note == "" and all.any(func(f: Dictionary) -> bool: return D.NEEDS.has(f["k"]) or f["k"] == "happy"):
			note = w("note_crew")
	# ---- the best of them, in the order above ----
	all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["rank"] > q["rank"] if p["rank"] != q["rank"] else p["n"] < q["n"])
	all = all.slice(0, most)
	if note != "" and not all.is_empty():
		all[0]["note"] = note
	return all

## None of it in the stores, and nobody in the kampung makes it.
static func _none(g: Game, r: String) -> bool:
	if float(g.res.get(r, 0.0)) >= 1.0:
		return false
	for id: String in D.makers(r):
		if g.built(id) > 0:
			return false
	return true

## What the second level gives over the first, in a few words ("" for what has one level only).
static func next_level(id: String) -> String:
	if D.max_lvl(id) < 2 or D.tool(id):
		return ""
	var def: Dictionary = D.B[id]
	var out: PackedStringArray = []
	if def.has("pop"):
		out.append("%s %d → %d" % [w("beds"), def["pop"][1], def["pop"][2]])
	if def.has("store"):
		out.append("%s +%d → +%d" % [w("stores"), def["store"][1], def["store"][2]])
	if def.has("troops"):
		out.append("%s %d → %d" % [w("warriors"), def["troops"][1], def["troops"][2]])
	if gives(id) != "" and not def.get("abroad", false):
		out.append("%s ×%.1f" % [L.t(gives(id)), D.level_mult(2)])
	var e1 := D.effects(id, 1)
	var e2 := D.effects(id, 2)
	for k: String in e1:
		if k != "seri":
			out.append("%s +%d%%" % [w("fx_" + k), _pct(e2[k])])
	for k: String in def.get("serve", {}):
		out.append("%s: %s" % [L.t("need_" + k), w("room_n", [D.serve(id, k, 2)])])
	match id:
		"jalan": out.append("%s ×%.1f" % [w("walk"), float(D.ROAD_SPEED[2])])
		"perigi": out.append("%s +15%%" % w("fields"))
		"menara": out.append("%s %s" % [w("reach"), w("tiles", [6])])
		"bomba": out.append("%s %s" % [w("reach"), w("tiles", [int(Hazard.reach_of(2))])])
		"pelabuhan": out.append("%s 4" % w("deals"))
		"tukar": out.append("%s %d%%" % [w("rate"), _pct(float(D.MARKET_RATE[2]))])
	if _seri(id, 1) > 0 and out.size() < 2:
		out.append("%s +%d → +%d" % [L.t("seri"), _seri(id, 1), _seri(id, 2)])
	if D.slots(id, 1) > 0 and out.size() < 2:
		out.append("%s %d → %d" % [w("workers"), D.slots(id, 1), D.slots(id, 2)])
	return w("next", [" · ".join(out.slice(0, 2))]) if not out.is_empty() else ""

## How far it reaches on the ground at a level (0: that is not a thing it does).
static func reach(id: String, lvl := 1) -> float:
	match id:
		"perigi": return WELL
		"menara": return 4.5 + lvl
		"bomba": return Hazard.reach_of(lvl)
		"semaian": return D.PLANT_RANGE
	return 0.0

# ---------- on the screen ----------

var ui: UI
var _column: VBoxContainer
var _beside: HBoxContainer
var strip: PanelContainer   # in the placing bar (made anew with the interface)
var _for: Label
var _chips: HFlowContainer
var _info: Control
var _sig := ""
var _at := Vector3i(-9, -9, -9)
var _t := 0

func _init(ui_: UI) -> void:
	ui = ui_

## Puts the strip into the placing bar: above its buttons. Only the few facts of a decoration stand beside them on a wide
## screen, for its looks have the row above.
func hang(column: VBoxContainer, line: HBoxContainer) -> void:
	strip = PanelContainer.new()
	strip.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_CHIP, Color(UI.TEAK, 0.25), 1, 7))
	var h := ui.hbox(UI.GAP)
	strip.add_child(h)
	var v := ui.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	_for = ui.lbl("", 22, UI.INK, true)
	v.add_child(_for)
	_chips = ui.flow(6, 5)
	v.add_child(_chips)
	_info = ui.icon("info", 38)
	h.add_child(_info)
	ui.tappable(strip, func() -> void:
		if not ui.placing.is_empty():
			open(ui.placing["id"]))
	_column = column
	_beside = line
	column.add_child(strip)
	column.move_child(strip, line.get_index())

func _seat(beside: bool) -> void:
	if (strip.get_parent() == _beside) == beside:
		return
	strip.get_parent().remove_child(strip)
	(_beside if beside else _column).add_child(strip)
	(_beside if beside else _column).move_child(strip, 2 if beside else _beside.get_index())
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER if beside else Control.SIZE_FILL

## The placing has begun, or the marker has moved: the facts for that spot.
func follow() -> void:
	if strip == null or not is_instance_valid(strip) or ui.placing.is_empty():
		return
	var id: String = ui.placing["id"]
	strip.visible = ui.placing["move"] == null and not ui.lay.on   # (marking and laying have few words)
	if ui.placing["move"] != null:
		return
	var here := Vector3i(ui.placing["i"], ui.placing["j"], ui.placing["turn"])
	var now := Luck.ms()
	if _sig.begins_with(id + "|") and (here == _at or D.paints(id)) and now - _t < 900:
		return
	_at = here
	_t = now
	var short: bool = D.B[id]["cat"] == "decor"
	var fs := facts(ui.g, id, MOST_DECOR if short else MOST_STRIP, Vector2i(here.x, here.y), here.z)
	var sig := id + "|" + str(fs)
	if sig == _sig:
		return
	_sig = sig
	_for.visible = not short
	_for.text = purpose(id)
	_info.visible = not short or L.T.has("d_" + id)
	_seat(short and ui._wide)
	var wd := clampf(ui._vp.x - 60.0, 380.0, 940.0) if ui._wide else minf(ui._vp.x - 40.0, 680.0)
	strip.custom_minimum_size.x = clampf(ui._vp.x - 620.0, 300.0, 380.0) if short and ui._wide else wd   # (the row beside it holds the picture, the name and three buttons)
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	for f: Dictionary in fs:
		_chips.add_child(_chip(f))

## The kampung changes while the building is in hand.
func tick() -> void:
	if not ui.placing.is_empty() and Luck.ms() - _t > 1000:
		follow()

## One fact as a small chip: picture, word, figure.
func _chip(f: Dictionary) -> PanelContainer:
	var tone: String = f["tone"]
	var p := PanelContainer.new()
	var sb := ui.sbox(UI.TONE_BG[tone] if tone != "" else UI.PAPER, UI.R_CHIP, Color(UI.TONE_FG[tone], 0.28), 1, 2)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 8.0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := ui.hbox(4)
	p.add_child(h)
	h.add_child(ui.icon(f["icon"], 28))
	h.add_child(ui.lbl(f["word"], 20, UI.INK))
	_figure(h, f, 20, 26)
	return p

func _figure(h: Container, f: Dictionary, size: int, px: int) -> void:
	for e: Array in f["parts"]:
		if e.size() > 3 and e[3]:
			h.add_child(ui.lbl("/", size, UI.TONE_FG[""]))
		h.add_child(ui.icon(e[0], px))
		if e[1] != "":
			h.add_child(ui.lbl(e[1], size, UI.TONE_FG[e[2] if e.size() > 2 else ""]))
	if f["text"] != "":
		h.add_child(ui.lbl(f["text"], size, UI.TONE_FG[f["tone"]]))

## The small "i" on a building in the menu.
func corner(id: String) -> Control:
	var c := Control.new()
	c.size = Vector2(48, 48)
	c.position = Vector2(-4, -4)
	var ic := ui.icon("info", 28)
	ic.position = Vector2(3, 3)
	ic.size = Vector2(28, 28)
	ic.modulate = Color(1, 1, 1, 0.8)
	c.add_child(ic)
	c.gui_input.connect(func(ev: InputEvent) -> void:   # (the building below must not hear of this tap)
		if ev is InputEventMouseButton and c.is_inside_tree():
			c.accept_event())
	ui.tappable(c, func() -> void: open(id), true)
	c.set_meta("about", id)
	return c

## The whole card, over whatever is open.
func open(id: String) -> void:
	ui.close_card()
	ui._card(L.t("b_" + id), "", "", {})
	var g := ui.g
	var v := ui._card_box
	ui._card_dim.set_meta("about", id)
	ui._card_pan.custom_minimum_size.x = minf(790.0 if ui._wide else 660.0, ui._vp.x - 32.0)   # (sideways there is width to spare and little height)
	var decor: bool = D.is_decor(id) or D.B[id]["cat"] == "decor"
	# ---- picture and purpose ----
	var top := ui.hbox(12)
	v.add_child(top)
	var trophy := Piala.is_trophy(id)
	top.add_child(ui.pic(("%s~%d" % [id, maxi(Piala.looks(id), 1) - 1]) if trophy else id + "1", 128, true))
	var tv := ui.vbox(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tv)
	tv.add_child(ui.lbl(purpose(id), 24, UI.INK, true))
	var lim := D.limit(id, g.istana_lvl())
	if lim < 99 and lim > 0 and not D.B[id].get("unique", false) and not D.tool(id) and g.count(id) > 0:
		tv.add_child(ui.lbl(w("now_have", [g.count(id), lim]), 19, UI.TEAK, true))
	# ---- what it needs, what it makes, who uses that ----
	if not decor:
		(tv if ui._wide else v).add_child(Chain.strip(ui, id))
	# ---- the facts, a line each ----
	var fs := facts(g, id, MOST_DECOR if decor else MOST)
	for f: Dictionary in fs:
		v.add_child(_line(f))
	if not fs.is_empty() and fs[0].has("note"):
		v.add_child(ui.lbl(fs[0]["note"], 19, UI.TEAK, true))
	var nx := next_level(id)
	if nx != "" and not decor:
		var nh := ui.hbox(6)
		nh.add_child(ui.icon("upgrade", 26))
		nh.add_child(ui.lbl(nx, 20, UI.TEAK, true))
		v.add_child(nh)
	# ---- the price, what stands in the way, the button ----
	var price := ui.flow(14, 4)
	var foot := ui.hbox(14)   # (sideways the price and the button share a line)
	if ui._wide:
		price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(price)
	else:
		v.add_child(price)
	var plain := ui.hbox(5)   # no beams to spare: it is paid in timber alone (Chain.plain). Calm: nothing is wrong
	plain.add_child(ui.icon("clock", 24))
	var plain_say := ui.lbl("", 20, UI.TONE_FG["warn"], true)
	plain.add_child(plain_say)
	plain.visible = false
	plain.set_meta("plain", true)
	v.add_child(plain)
	var why := ui.lbl("", 22, UI.RED, true)
	v.add_child(why)
	var placing: bool = ui.placing.get("id", "") == id
	var go := ui.ibtn("target" if placing else "build", func() -> void: _go(id), 2, w("spot") if placing else L.t("build"), 28)
	go.add_theme_font_size_override("font_size", 27)
	go.custom_minimum_size = Vector2(0, 70)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.set_meta("go", true)
	foot.add_child(go)
	v.add_child(foot)
	var last := [""]
	var live := func() -> void:   # goods come in while it is read
		if not is_instance_valid(go) or go.is_queued_for_deletion():
			return
		var no := g.can_build(id)
		var cost := g.price(id)   # (what will really be taken: beams first, Ways.bill)
		var slow: String = Chain.plain(g, D.cost(id, 0)).get("say", "")
		var sig := no + slow
		for k: String in cost:
			sig += "%s%d/%d" % [k, int(cost[k]), maxi(0, int(cost[k]) - int(floor(float(g.res.get(k, 0.0)))))]
		if sig == last[0]:
			return
		last[0] = sig
		plain_say.text = slow
		plain.visible = slow != ""
		for c in price.get_children():
			price.remove_child(c)
			c.queue_free()
		for k: String in cost:
			var miss := int(cost[k]) - int(floor(float(g.res.get(k, 0.0))))
			var ph := ui.hbox(3)
			ph.add_child(ui.icon(k, 34))
			ph.add_child(ui.lbl("%s %d" % [L.t(k), int(cost[k])], 23, UI.INK if miss <= 0 else UI.RED))
			if miss > 0:
				ph.add_child(ui.lbl("(%s)" % w("short", [miss]), 21, UI.RED))
			price.add_child(ph)
		if cost.is_empty():
			price.add_child(ui.lbl(w("free"), 23, UI.JADE))
		var full := g.count(id) >= D.limit(id, g.istana_lvl()) and int(D.B[id].get("unlock", 1)) <= g.istana_lvl()
		why.text = no
		if no == L.t("limit"):
			why.text = (w("now_have", [g.count(id), D.limit(id, g.istana_lvl())]) + ". " + w("more_palace")) if not D.B[id].get("unique", false) else w("have_one")
		why.visible = no != "" and (full or no != L.t("not_enough"))
		go.disabled = no != ""
		if no != "" and not full and no != L.t("not_enough"):
			ui.set_glyph(go, "lock", 28)
	ui.updaters.append(live)
	live.call()

func _go(id: String) -> void:
	ui.close_card()
	if ui.placing.get("id", "") != id:
		ui.start_place(id)

## One fact on the card: picture, what, and the figure at the right.
func _line(f: Dictionary) -> PanelContainer:
	var tone: String = f["tone"]
	var p := PanelContainer.new()
	var sb := ui.sbox(UI.TONE_BG[tone] if tone != "" else UI.PAPER2, UI.R_CHIP, Color(0, 0, 0, 0), 0, 5)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 11.0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := ui.hbox(8)
	p.add_child(h)
	h.add_child(ui.icon(f["icon"], 36))
	var l := ui.lbl(f["word"], 23, UI.INK, true)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	_figure(h, f, 23, 32)
	return p

## The ring on the ground under the building in hand.
static func ring(ghost: Node3D, id: String, lvl: int, middle: Vector3) -> void:
	var r := reach(id, lvl)
	if r <= 0.0:
		return
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.06
	tm.outer_radius = r + 0.06
	tm.rings = 72
	tm.ring_segments = 4
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.no_depth_test = true
	sm.albedo_color = Color(1.0, 0.96, 0.8, 0.7)
	var n := MeshInstance3D.new()
	n.name = "Reach"
	n.mesh = tm
	n.material_override = sm
	n.scale = Vector3(1, 0.05, 1)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = middle + Vector3(0, 0.05, 0)
	ghost.add_child(n)
