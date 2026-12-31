class_name FestCard
extends RefCounted
## What a day of the calendar is about: the page behind every picture in the year (FestUI.open_year), and behind a
## wedding, a birth or a funeral on the day it happens. Each says in two or three plain sentences what the day is and
## how people keep it, then what is to be seen in this kampung (taken from FestActs.plan and Events: keep the two
## together), and in chips when it is, whose it is, what it gives and what would make it grander.
## Eight feasts have their text in the collection already (Cards): it is used here too, not written twice.
## Where the facts are from, and where sources disagree: docs/CALENDAR.md.

const FROM_CARDS := ["raya", "cny", "qingming", "thaipusam", "theemithi", "deepavali", "kaamatan", "gawai"]
const HOUSE := ["wedding", "birth", "funeral"]   # what happens in a house, not on a day of the year (Events)
const EXTRA := {"raya": ["kubur"], "gawai": ["rumah_panjang"]}   # places a feast uses besides the hall and its place of worship

# the picture of the book of culture that shows this day (CardArt); the others keep their own sign, large
const ART := {"raya": "raya", "cny": "cny", "qingming": "qingming", "thaipusam": "thaipusam", "theemithi": "theemithi", "deepavali": "deepavali",
	"kaamatan": "kaamatan_fest", "gawai": "gawai_fest", "fair": "gotong_royong", "sultan": "silat", "sukan": "sepak_raga", "ghost": "wayang_kulit",
	"maulid": "kompang", "founding": "national", "ponggal": "kolam", "wedding": "wedding"}

# What the day is about: [zh, en, ms], as everywhere. A wedding and a funeral are kept in the way of the community.
const ABOUT := {
	"haji": ["哈芝节在穆斯林前往麦加朝圣的时节。人们记念先知易卜拉欣：为了真主，他连最心爱的也愿意献出。早上大家一起祈祷，然后把肉分给家人、邻居和穷人。",
		"Hari Raya Haji falls in the season when Muslims make the pilgrimage to Mecca. It remembers the Prophet Ibrahim, who was ready to give up for God what he loved most. People pray together in the morning, and meat is shared with family, neighbours and the poor.",
		"Hari Raya Haji jatuh pada musim umat Islam menunaikan haji di Makkah. Hari ini memperingati Nabi Ibrahim a.s., yang sanggup mengorbankan apa yang paling disayanginya kerana Allah. Orang bersolat bersama pada waktu pagi, lalu daging korban dibahagikan kepada keluarga, jiran dan orang miskin."],
	"maulid": ["圣纪节是穆斯林记念先知穆罕默德诞生的日子。大家聚在一起诵念赞词，讲述先知的生平。许多地方的人还会一起列队游行。",
		"On Maulidur Rasul Muslims remember the birth of the Prophet Muhammad. People gather to recite his praises and tell the story of his life. In many places they also walk together in procession.",
		"Pada hari Maulidur Rasul, umat Islam memperingati kelahiran Nabi Muhammad SAW. Orang berkumpul untuk berselawat dan mendengar kisah hidup baginda. Di banyak tempat, mereka juga berarak bersama-sama."],
	"chapgoh": ["福建话「十五暝」（Chap Goh Mei）就是第十五夜：农历新年的最后一晚，也是新年第一个月圆之夜。人们点起花灯。后来在槟城，还兴起了女子往海里抛柑、祈求好姻缘的习俗。",
		"Chap Goh Mei means 'the fifteenth night' in Hokkien. It is the last night of the Chinese New Year, under the year's first full moon, and lanterns are lit. In a custom that grew up later in Penang, young women toss mandarins into the sea and wish for a good husband.",
		"Chap Goh Mei bermaksud 'malam kelima belas' dalam bahasa Hokkien. Inilah malam terakhir Tahun Baru Cina, di bawah bulan purnama yang pertama, dan tanglung dinyalakan. Kemudian di Pulau Pinang timbul pula adat gadis melontar limau ke laut sambil berhajat jodoh yang baik."],
	"duanwu": ["端午节在农历五月初五。最有名的故事说，诗人屈原投江以后，人们划船赶去找他，又把米饭投进江里喂鱼。直到今天，大家还赛龙舟、吃粽子。",
		"Duanwu is the fifth day of the fifth month in the Chinese calendar. The best-known story tells of the poet Qu Yuan, who was lost in a river: boats raced out to find him, and rice was thrown to the fish. People still race dragon boats and eat rice dumplings wrapped in leaves.",
		"Duanwu jatuh pada hari kelima bulan kelima dalam takwim Cina. Kisahnya yang paling terkenal ialah tentang penyair Qu Yuan yang hilang di sungai: orang berdayung mencarinya dan menabur nasi kepada ikan. Hingga kini orang berlumba perahu naga dan makan kuih chang yang dibalut daun."],
	"ghost": ["相传到了农历七月，去世的人会回到人间。家家用食物、香烛和纸钱祭祖，也不忘那些没有亲人的孤魂。人们还为他们演戏，最前面的座位特地空着。",
		"In the seventh month of the Chinese calendar, it is said, the spirits of the dead come back to visit. Families offer food, joss sticks and paper to their forebears, and also to spirits who have no family of their own. Shows are played for them too, with the front seats left empty.",
		"Pada bulan ketujuh takwim Cina, roh orang yang telah tiada dikatakan pulang menjenguk. Keluarga mempersembahkan makanan, colok dan kertas sembahyang kepada nenek moyang, juga kepada roh yang tidak berkeluarga. Ada juga persembahan untuk mereka, dan tempat duduk paling depan dibiarkan kosong."],
	"autumn": ["农历八月十五，月亮又圆又亮。从前人们在这时感谢收成；这也是一家人团圆的夜晚。大家赏月、点灯笼，吃像月亮一样圆的月饼。",
		"On the fifteenth night of the eighth month in the Chinese calendar the moon is round and bright. In old times people gave thanks for the harvest; it is also a night for the family to be together. They look at the moon, light lanterns and eat mooncakes as round as the moon.",
		"Pada malam kelima belas bulan kelapan takwim Cina, bulan bulat dan terang. Dahulu orang bersyukur atas hasil tuaian; inilah juga malam sekeluarga berkumpul. Mereka memandang bulan, memasang tanglung dan makan kuih bulan yang bulat seperti bulan."],
	"solstice": ["在这个习俗的故乡，冬至是一年里黑夜最长的一天。一家人聚在一起搓汤圆，再一起吃。「汤圆」听起来像「团圆」，就是一家人在一起的意思。",
		"In the north, where the custom comes from, Dongzhi has the longest night of the year. The family comes together to roll little balls of rice dough, called tangyuan, and eats them together. Their name sounds like the Chinese word for a family being together again.",
		"Di utara, tempat asal adat ini, Dongzhi ialah hari dengan malam yang paling panjang dalam setahun. Sekeluarga berkumpul menggentel bebola tepung beras yang dipanggil tangyuan, lalu memakannya bersama. Bunyi namanya mirip perkataan Cina untuk keluarga yang bersatu semula."],
	"ponggal": ["这是淡米尔人在「泰月」（Thai）之初感谢收成的节日。人们在户外用陶罐煮新米和牛奶，感谢太阳；煮到溢出来，大家就欢呼，因为这代表丰足。帮忙耕田的牛也会被打扮起来，得到感谢。",
		"Ponggal is the Tamil thanksgiving for the harvest, at the start of the month of Thai. New rice and milk are cooked in a clay pot in the open to thank the sun; when the pot boils over everyone cheers, for that means plenty. The cattle that help in the fields are dressed up and thanked too.",
		"Ponggal ialah perayaan kesyukuran menuai kaum Tamil pada awal bulan Thai. Beras baharu dan susu dimasak dalam periuk tanah di luar rumah sebagai tanda terima kasih kepada matahari; apabila ia melimpah, semua bersorak kerana itu tanda rezeki yang banyak. Lembu yang membantu di ladang turut dihias dan dihargai."],
	"fair": ["丰收市集是这个甘榜自己的日子。稻谷进了仓，所有族群一起歇半天，摆摊、听音乐、玩耍。紧接着就是卡达山杜顺人和伊班人的丰收节。",
		"The Harvest Fair is this kampung's own day. The rice is in the barn, so people of every community rest for half a day together, with stalls, music and games. The harvest feasts of the Kadazan-Dusun and the Iban come right after it.",
		"Pesta Menuai ialah hari kampung ini sendiri. Padi sudah masuk ke jelapang, maka semua kaum berehat setengah hari bersama-sama, dengan gerai, muzik dan permainan. Selepas itu tibalah perayaan menuai kaum Kadazan-Dusun dan kaum Iban."],
	"sultan": ["这一天，百姓向苏丹祝寿。黄色是马来王室的颜色，黄伞是君王的标志。今天，马来西亚有马来统治者的州属，仍然庆祝统治者的华诞。",
		"On this day the people wish their sultan well. Yellow is the colour of Malay royalty, and a yellow parasol is the sign of a ruler. The states of Malaysia that have a Malay ruler still keep the ruler's birthday today.",
		"Pada hari ini rakyat mendoakan kesejahteraan sultan mereka. Kuning ialah warna diraja Melayu, dan payung kuning ialah tanda kebesaran raja. Hingga hari ini negeri-negeri beraja di Malaysia masih menyambut hari keputeraan raja masing-masing."],
	"sukan": ["运动会是这个甘榜自己的日子：一年一度，全村一起玩。大家分成红、黄、蓝三队。每一队都有各个族群的人，所以不是族群跟族群比。",
		"Sports Day is this kampung's own day: once a year everybody plays together. There are three teams, red, yellow and blue. Each has people of every community in it, so no community plays against another.",
		"Hari Sukan ialah hari kampung ini sendiri: setahun sekali seluruh kampung bermain bersama. Ada tiga pasukan, merah, kuning dan biru. Setiap pasukan dianggotai semua kaum, jadi tiada kaum yang melawan kaum lain."],
	"founding": ["这是我们甘榜的生日。它不属于哪一个族群，而是大家的。今天的马来西亚也有这样的日子：8月31日的国庆日和9月16日的马来西亚日。",
		"This is our kampung's birthday. It belongs to no one community but to all of them. Malaysia today has such days too: Merdeka Day on 31 August and Malaysia Day on 16 September.",
		"Inilah hari jadi kampung kita. Hari ini bukan milik satu kaum sahaja, tetapi milik semua. Malaysia hari ini juga mempunyai hari seperti ini: Hari Merdeka pada 31 Ogos dan Hari Malaysia pada 16 September."],
	"wedding_melayu": ["在马来婚礼上，新郎新娘是「一日君王」。两人并肩坐在装饰漂亮的礼台上，这叫「并坐礼」（bersanding）。长辈和客人一个个上前祝福，再带一朵蛋花回家。撒花瓣、撒米的祝福是老习俗，今天有些人家不这样做，只说几句祝福的话。",
		"At a Malay wedding the bride and groom are king and queen for a day. They sit side by side on a decorated seat; this is called the bersanding. Elders and guests come up one by one to bless them, and each takes home an egg on a paper flower. Blessing with petals and rice is an old custom; some families today leave it out and only say a good word.",
		"Dalam majlis kahwin Melayu, pengantin ialah raja sehari. Mereka duduk berdua di atas pelamin yang dihias; inilah yang dipanggil bersanding. Orang tua-tua dan tetamu naik seorang demi seorang untuk merestui mereka, lalu membawa pulang bunga telur. Menabur bunga dan beras ialah adat lama; sesetengah keluarga kini tidak melakukannya dan cukup dengan ucapan baik."],
	"wedding_cina": ["在华人婚礼上，新郎新娘给父母和长辈敬茶，常常是跪着敬。长辈喝了茶，说些祝福的话。敬过茶，两家人就成了一家人。",
		"At a Chinese wedding the couple serve tea to their parents and elders, often on their knees. The elders drink it and wish them well. With the tea, two families become one.",
		"Dalam majlis kahwin Cina, pengantin menghidangkan teh kepada ibu bapa dan orang tua-tua, selalunya sambil melutut. Mereka meminumnya lalu mengucapkan selamat. Dengan teh itu, dua keluarga menjadi satu."],
	"wedding_india": ["在兴都教婚礼上，新人互相戴上花环。客人每人抓一把黄米；新郎把系着金坠的「塔丽」（thali）系在新娘颈上时，鼓声大作，大家一起撒米祝福。然后两人牵手绕火走三圈，向父母行礼。各家的次序和圈数不完全一样。",
		"At a Hindu wedding the two put garlands of flowers on each other, and every guest takes a handful of yellow rice. When the groom ties the thali, a cord with a gold pendant, round the bride's neck, the drums grow loud and all throw their rice in blessing. Then they walk three times round a fire, hand in hand, and bow to their parents. The order and the number of rounds differ from family to family.",
		"Dalam majlis kahwin Hindu, pengantin saling mengalungkan bunga, dan setiap tetamu mengambil segenggam beras kuning. Apabila pengantin lelaki mengikat thali, tali dengan loket emas, di leher pengantin perempuan, gendang dipalu kuat dan semua menabur beras tanda restu. Kemudian mereka berpimpin tangan mengelilingi api tiga kali dan tunduk kepada ibu bapa. Urutan dan bilangan pusingan berbeza antara keluarga."],
	"wedding_kadazan": ["卡达山杜顺人的婚礼上会敲锣。各地的习俗不完全一样。有的地方，新人坐在一大锅饭旁边，互相喂一口饭团，盼望家里的饭永远够吃；许多地方，两家人还一起喝米酒。",
		"Gongs are beaten at a Kadazan-Dusun wedding. The customs differ from place to place. In some, the couple sit by a wide pan of rice and feed each other a ball of it, so that there will always be enough; in many, the two families drink rice wine together.",
		"Gong dipalu dalam majlis kahwin Kadazan-Dusun. Adatnya berbeza dari tempat ke tempat. Ada tempat pengantin duduk di sisi kuali nasi yang besar dan saling menyuap, supaya nasi sentiasa cukup; di banyak tempat, dua keluarga minum tapai bersama."],
	"wedding_iban": ["伊班人的婚礼叫「破槟榔」（Melah Pinang）。新郎的家人敲着锣，列队到新娘家。人们把一颗槟榔切开，数一数有几块：几块，就是几天后新人一起去探望另一边的父母。新人坐在铜锣上，肩上披着织布。",
		"An Iban wedding is called Melah Pinang, 'the splitting of the areca nut'. The groom's people come to the bride's house in procession, beating gongs. An areca nut is split and its pieces are counted: they tell in how many days the couple will visit the other parents. The two sit on gongs, a woven cloth round their shoulders.",
		"Majlis kahwin Iban dipanggil Melah Pinang, iaitu membelah pinang. Pihak lelaki berarak ke rumah pengantin perempuan dengan paluan gong. Sebiji pinang dibelah dan kepingnya dikira: itulah bilangan hari sebelum pengantin menziarahi ibu bapa sebelah lagi. Mereka duduk di atas gong, dengan kain tenun di bahu."],
	"birth": ["一个孩子出生了！邻居一个个来看宝宝。每个族群有自己的习俗：马来人家请七位长辈亲友各剪一点头发，再把宝宝放进铺着锦布的摇篮；淡米尔人家由爷爷在宝宝耳边轻声说三次名字；卡达山人家由奶奶剪下一撮头发；华人在满月时请客，送红蛋。哪一天做，各家不同。",
		"A child has been born! Neighbours come one by one to see the baby. Every community has its own custom: in a Malay home seven people each snip a little hair and the child is laid in a cradle of fine cloth; a Tamil grandfather whispers the name three times; a Kadazan grandmother cuts one lock; the Chinese give a feast with red eggs after a full month. The day differs from family to family.",
		"Seorang bayi telah lahir! Jiran datang seorang demi seorang menjenguknya. Setiap kaum ada adatnya sendiri: di rumah orang Melayu tujuh orang menggunting sedikit rambut, lalu bayi dibuai dalam kain yang indah; datuk Tamil membisikkan namanya tiga kali; nenek Kadazan menggunting sejemput rambut; orang Cina membuat kenduri dengan telur merah apabila genap sebulan. Harinya berbeza antara keluarga."],
	"funeral_melayu": ["穆斯林去世以后，会尽快入土为安。遗体用素净的白布包好，安放在土里。家人在坟上洒水、撒花瓣，为逝者祈祷。",
		"Muslims are laid to rest as soon as can be. The body is wrapped in plain white cloth and laid in the earth. The family pours water along the grave, scatters petals and prays for the one who has gone.",
		"Orang Islam dikebumikan secepat yang boleh. Jenazah dikafankan dengan kain putih lalu disemadikan di dalam tanah. Keluarga menyiram air di atas kubur, menabur bunga dan mendoakan arwah."],
	"funeral_cina": ["家人陪着棺木走到坟前，各撒一把泥土，向逝者告别。然后点上蜡烛和香，烧些纸钱给去世的亲人。",
		"The family walks with the coffin to the grave, and each lets a handful of earth fall in to say goodbye. Then candles and joss sticks are lit, and paper money is burnt for the one who has gone.",
		"Keluarga mengiringi keranda ke kubur, dan setiap orang menjatuhkan segenggam tanah sebagai tanda perpisahan. Kemudian lilin dan colok dinyalakan, dan kertas sembahyang dibakar untuk yang telah pergi."],
	"funeral_india": ["兴都教徒去世后，大多会火化。之后，家人把骨灰、鲜花和小灯一起送进河里或海里。祭司带着大家祈祷。",
		"Most Hindus are cremated when they die. Afterwards the family gives the ashes to a river or to the sea, with flowers and little lamps. A priest leads the prayers.",
		"Kebanyakan penganut Hindu dikremasi apabila meninggal dunia. Selepas itu keluarga melepaskan abunya ke sungai atau ke laut, bersama bunga dan pelita kecil. Sami memimpin doa."],
	"funeral_kadazan": ["从前，卡达山杜顺人把有地位的人安放在大瓮里下葬。女祭司（bobohizan）为逝者念诵祷词。家人在坟前放上米饭和米酒。",
		"In the old days the Kadazan-Dusun laid people of standing to rest in a great jar. A bobohizan, a priestess, chants for the one who has gone. The family sets down rice and rice wine at the grave.",
		"Pada zaman dahulu, kaum Kadazan-Dusun menyemadikan orang yang berkedudukan di dalam tajau besar. Bobohizan, iaitu pendeta wanita, melagukan doa untuk yang telah pergi. Keluarga meletakkan nasi dan tapai di kubur."],
	"funeral_iban": ["伊班人把去世的亲人送到墓地，那里叫「pendam」。家人让逝者带上一些用得着的东西上路，这些东西叫「baya」。大家安静地送最后一程。",
		"The Iban carry their dead to the burial ground, the pendam. The family gives them things they may need on their way; these are called baya. Everyone goes the last part of the road with them quietly.",
		"Kaum Iban membawa orang yang telah pergi ke tanah perkuburan yang dipanggil pendam. Keluarga membekalkan barang yang mungkin diperlukan dalam perjalanan; barang ini dipanggil baya. Semua mengiringi mereka dengan tenang."],
}

# What is to be seen here on that day (and on the evening before), and what the player can do.
const HERE := {
	"raya": ["前两天起，屋前的油灯一晚比一晚多。节日前一天熬糕、编马来粽，傍晚望新月、敲大鼓，点亮灯门。早上先互相请求原谅，才坐下来吃；有穆斯林墓园的话，也去扫墓。接着开门请邻居来吃，天黑后放烟花。",
		"Two evenings before the eve lamps begin to stand before the houses, more each night. On the eve a great pan of dodol is stirred and ketupat are woven; at dusk people look for the new moon, the drum sounds and a gateway of lamps is lit. In the morning they ask one another's pardon before they eat, and visit the graves if there is a Muslim Burial Ground. Then homes open to all the neighbours, and after dark there are fireworks.",
		"Dua malam sebelum malam raya, pelita mula dipasang di halaman, bertambah setiap malam. Sehari sebelum raya, dodol dikacau dan ketupat dianyam; waktu senja orang melihat anak bulan, beduk dipukul dan gerbang pelita dinyalakan. Paginya mereka bermaafan sebelum makan, serta menziarahi kubur jika ada tanah perkuburan Islam. Kemudian rumah dibuka untuk semua jiran, dan selepas gelap ada bunga api."],
	"haji": ["早上，在清真寺前或离人家近的空地上，把肉分成一样大的份，用叶子包好，先送到最需要的人家。接着煮一大锅汤，请大家一起吃；不吃牛肉的邻居，另有一份青菜。",
		"In the morning meat is shared out evenly before the Mosque or on open ground nearer the homes, tied up in leaves, and carried first to the door that needs it most. Then a great pan of soup is cooked for everybody, with a leaf of vegetables for neighbours who eat no beef.",
		"Pada waktu pagi daging dibahagikan sama rata di hadapan Masjid atau di tanah lapang yang dekat dengan rumah, dibungkus dengan daun dan dihantar dahulu ke rumah yang paling memerlukan. Kemudian sup sekawah dimasak untuk semua, dengan sayur khas untuk jiran yang tidak makan daging lembu."],
	"maulid": ["傍晚，人们打着手鼓，举着旗帜和灯笼，在村里走一圈。", "In the evening people walk through the kampung with hand drums, banners and lanterns.", "Pada waktu petang orang berarak mengelilingi kampung dengan kompang, panji dan tanglung."],
	"cny": ["除夕傍晚放红鞭炮。早上孩子们从长辈手里领到压岁钱，然后舞狮挨家挨户拜年；晚上大家一起吃饭，看烟花。",
		"On the eve red crackers are let off. In the morning children are given lucky money by their elders, then lions dance from house to house; in the evening there is a shared meal and fireworks.",
		"Pada petang sebelumnya mercun merah dibakar. Paginya kanak-kanak menerima wang tuah daripada orang tua, kemudian singa menari dari rumah ke rumah; malamnya ada jamuan bersama dan bunga api."],
	"chapgoh": ["傍晚，女子在水边抛柑，孩子们提着灯笼走过村子，还有鞭炮声。", "At dusk young women toss mandarins into the water, children walk through the kampung with lanterns, and crackers go off.", "Pada waktu senja gadis-gadis melontar limau ke air, kanak-kanak berarak dengan tanglung, dan mercun kedengaran."],
	"qingming": ["清早，家人到华人义山扫墓，点上蜡烛和香，摆上茶和柑橘。", "Early in the morning families sweep the graves at the Chinese Cemetery, light candles and joss sticks, and set out tea and oranges.", "Pada awal pagi keluarga membersihkan kubur di Perkuburan Cina, menyalakan lilin dan colok, serta menghidangkan teh dan limau."],
	"duanwu": ["白天，龙舟在鼓声中竞渡，大家在岸边喝彩；家家请邻居吃粽子。", "By day a dragon boat race is held to the beat of the drum while people cheer on the shore, and homes share rice dumplings with their neighbours.", "Pada waktu siang perahu naga berlumba mengikut paluan gendang sambil orang bersorak di tepi air, dan kuih chang dikongsi dengan jiran."],
	"ghost": ["傍晚，家家在门前上香，把金纸一张张放进火里，大人拉着孩子站远一点。空地上演布袋戏，有锣有鼓；最前面的一排凳子没有人坐。", "At dusk families light joss sticks before their homes and give gold paper to a small fire, sheet by sheet, with the children kept well back. Glove puppets play to drum and gong, and nobody sits on the stools in front.", "Pada waktu senja keluarga menyalakan colok di hadapan rumah dan membakar kertas emas sehelai demi sehelai, sambil kanak-kanak dijaga supaya tidak dekat dengan api. Boneka tangan bermain diiringi gendang dan gong, dan bangku paling depan tidak diduduki."],
	"autumn": ["傍晚，孩子们提着灯笼游村，家家分吃月饼。", "In the evening children walk through the kampung with lanterns, and families share mooncakes.", "Pada waktu malam kanak-kanak berarak mengelilingi kampung dengan tanglung, dan keluarga berkongsi kuih bulan."],
	"solstice": ["傍晚，大人和孩子在屋前搓汤圆，和邻居一起吃。", "In the evening grown-ups and children roll the rice balls before the house and eat them with their neighbours.", "Pada waktu petang orang dewasa dan kanak-kanak menggentel tangyuan di hadapan rumah dan memakannya bersama jiran."],
	"ponggal": ["前一天傍晚烧掉破旧的东西，门前画上米粉图。早上，一家人围着陶罐，等牛奶溢出来，齐声欢呼；姐妹们给鸟儿放饭，水牛洗澡、涂角、戴花环。", "On the eve worn-out things are burnt and kolam are drawn at the doors. In the morning the family waits round the pot until the milk boils over, and everyone shouts for joy. Sisters set out rice for the birds, and the buffalo is washed, its horns painted, and garlanded.", "Pada petang sebelumnya barang usang dibakar dan kolam dilukis di muka pintu. Paginya sekeluarga menunggu di keliling periuk sampai susu melimpah, lalu semua bersorak. Adik-beradik perempuan meletak nasi untuk burung, dan kerbau dimandikan, dicat tanduknya serta dikalungkan bunga."],
	"thaipusam": ["前一天傍晚，门前点灯。早上，一架小木车由人用绳子拉着上路，后面跟着扛卡瓦第和顶牛奶罐的人。路上有人给他们冲脚，车子前面摔开椰子，邻居在椰叶棚下端来凉水；到了兴都庙门口，把牛奶交给祭司。", "On the eve lamps are lit at the doors. In the morning a small wooden chariot is drawn along on ropes, followed by people with kavadi and pots of milk. On the way water is poured over their feet, coconuts are broken before the chariot, and neighbours hold out drinks at a shed; at the Hindu Temple the milk is handed to the priest at the door.", "Pada petang sebelumnya pelita dinyalakan di muka pintu. Paginya sebuah rata kayu kecil ditarik dengan tali, diikuti orang yang membawa kavadi dan belanga susu. Di tengah jalan kaki mereka disiram air, kelapa dipecahkan di hadapan rata, dan jiran menghulurkan minuman di sebuah pondok; di pintu Kuil susu diserahkan kepada sami."],
	"theemithi": ["下午，木柴一块传一块，在兴都庙附近叠起来点燃，烧成炭火，再用长耙摊平。傍晚鼓声停下，祭司先赤脚走过，许过愿的人一个个跟着，最后踏进牛奶里；大家静静陪着，然后在四周摆上油灯。", "In the afternoon logs go from hand to hand, are stacked near the Hindu Temple and lit; the embers are raked flat with long rakes. Towards dusk the drums stop, and the priest, and after him those who promised it, one by one, walk barefoot over the embers and into a trough of milk. The others look on quietly, and then set lamps round the place.", "Pada waktu petang kayu dihulur dari tangan ke tangan, disusun berhampiran Kuil dan dinyalakan; baranya diratakan dengan penyodok panjang. Menjelang senja gendang berhenti, lalu sami, kemudian mereka yang bernazar seorang demi seorang, berjalan berkaki ayam di atas bara hingga ke dalam palung susu. Yang lain menyaksikannya dengan tenang, kemudian meletakkan pelita di sekelilingnya."],
	"deepavali": ["前一天傍晚，门前画古拉姆，一朵火苗点亮一排排油灯。当天天没亮，最年长的给每个人头上抹油；然后开门请邻居来吃，大家跳棍舞，天黑后放烟花。", "On the eve kolam are drawn, and one flame is passed from lamp to lamp and house to house. On the day, before sunrise, the eldest puts oil on everybody's head. Then homes open to all the neighbours, people dance with sticks, and after dark there are fireworks.", "Pada petang sebelumnya kolam dilukis, dan satu api dibawa dari pelita ke pelita, dari rumah ke rumah. Pada harinya, sebelum matahari terbit, yang tertua menyapu minyak di kepala setiap orang. Kemudian rumah dibuka untuk semua jiran, orang menari kolattam, dan selepas gelap ada bunga api."],
	"kaamatan": ["前一天傍晚，女祭司（bobohizan）带着一队人走到田里，手搭着前面的人；割下最好的七根稻子，和稻谷之灵一起带回家，放在米缸里。当天敲锣游行；六面锣一面接一面响起，大家张开双臂跳苏玛绍舞。晚上一起吃饭，围着一个大缸坐，围着营火听故事。", "On the eve a bobohizan, a priestess, leads a line of people to the field, each with a hand on the one in front. The seven best stalks are cut and brought home with the spirit of the rice, to be kept in the rice bin. On the day there is a march with gongs; then six gongs join in one after another, and the sumazau is danced with open arms. In the evening there is a shared meal, one big jar for everybody, and stories round a fire.", "Pada petang sebelumnya bobohizan mengetuai sebaris orang ke sawah, tangan di bahu orang di depan. Tujuh tangkai padi terbaik dipotong dan dibawa pulang bersama semangat padi, lalu disimpan di dalam bekas beras. Pada harinya ada perarakan gong; kemudian enam gong berbunyi satu demi satu, dan sumazau ditarikan dengan tangan terbuka. Malamnya ada jamuan bersama, satu tempayan besar untuk semua, dan cerita di keliling unggun api."],
	"gawai": ["前一天傍晚，长屋的长廊铺上一条长席：丢掉贪心、摆上七盘祭品、半夜敲锣，一只小杯传过整排人（没有长屋，就在空地上）。当天早上在梯口用一小杯酒或水逐位迎接客人；接着锣鼓响起，一次只有一个人绕着挂满供品的树跳雅吉舞，其他人坐成一圈等着轮到自己；晚上一起吃饭、围着营火；隔天早上把席子卷起来。", "On the eve one long mat is laid down the gallery of the Longhouse (or on open ground): greed is thrown out, seven plates are filled, a gong sounds at midnight, and one small cup goes along the row. In the morning guests are met one by one at the ladder with a small cup of rice wine or water. Then, to gongs and a drum, one dancer at a time goes round the tree of offerings while the others sit in a ring and wait their turn. In the evening there is a shared meal and a fire. The next morning the mat is rolled up.", "Pada petang sebelumnya sehelai tikar panjang dibentang di ruai Rumah Panjang (atau di tanah lapang): sifat tamak dibuang, tujuh piring diisi, gong dipalu pada tengah malam, dan satu cawan kecil berpindah tangan sepanjang barisan. Pada paginya tetamu disambut seorang demi seorang di kepala tangga dengan secawan kecil tuak atau air. Kemudian, diiringi gong dan gendang, penari ngajat mengelilingi pokok persembahan seorang demi seorang, dan yang lain duduk membuat bulatan sambil menunggu giliran. Malamnya ada jamuan bersama dan unggun api. Esok paginya tikar digulung."],
	"fair": ["下午到晚上，广场上有摊子、音乐和舞蹈，旁边有人抽陀螺、踢藤球。", "From the afternoon into the evening there are stalls, music and dancing on the square, and tops and sepak raga beside it.", "Dari petang hingga malam ada gerai, muzik dan tarian di dataran, serta gasing dan sepak raga di sebelahnya."],
	"sultan": ["早上，黄伞和旗队从王宫走到广场，随后表演马来武术。", "In the morning a yellow parasol and banners go from the Palace to the square, and then silat is shown.", "Pada waktu pagi payung kuning dan panji berarak dari Istana ke dataran, kemudian silat dipersembahkan."],
	"sukan": ["早上跟着旗子和鼓出发。白天赛跑、拔河；有场地的话，还有藤球、射箭和游泳。傍晚给赢的人戴花环。你以村民的身份走路时，也可以下场。",
		"In the morning everyone sets out behind pennants and drums. By day there are a foot race and a tug of war, and sepak raga, archery and swimming where their places are built; in the evening the winners get garlands. Walk as a villager and you can take part.",
		"Pada waktu pagi semua bertolak di belakang panji dan gendang. Siangnya ada lumba lari dan tarik tali, serta sepak raga, memanah dan renang jika ada tempatnya; petangnya pemenang dikalungkan bunga. Berjalanlah sebagai penduduk kampung dan anda boleh turut serta."],
	"founding": ["每个族群举着自己的彩旗，奏着自己的音乐走来。接着有舞蹈和游戏，全村同桌吃饭，最后放烟花。", "Each community comes under a banner of its own colour, with its own music. Then there are dances and games, one long meal for everybody, and fireworks.", "Setiap kaum datang di bawah panji berwarna sendiri, dengan muziknya sendiri. Kemudian ada tarian dan permainan, satu jamuan panjang untuk semua, dan bunga api."],
	"wedding": ["下午，新郎在鼓乐声中走到广场迎接新娘（华人新人一起走）。傍晚行礼，各族邻居一个个上前道贺，带一份小礼回家。马来婚礼的前一晚，新娘家有时会抹指甲花。", "In the afternoon the groom comes to the bride with music, to the square (a Chinese couple walk together). In the evening the wedding is held; neighbours of every community go up one by one, and take a small gift home. On the eve of a Malay wedding there is sometimes a henna evening at the bride's house.", "Pada waktu petang pengantin lelaki berarak dengan muzik ke dataran, menuju pengantin perempuan (pengantin Cina berjalan bersama). Malamnya majlis berlangsung; jiran daripada semua kaum naik seorang demi seorang dan membawa pulang buah tangan. Kadang-kadang ada malam berinai di rumah pengantin perempuan Melayu."],
	"birth": ["白天，邻居带着礼物来看宝宝。孩子大约八天就长大；有空床位的话，就成为新的村民。", "By day neighbours bring gifts for the baby. The child grows up in about eight days and joins the villagers if there is a free bed.", "Pada waktu siang jiran membawa hadiah untuk bayi. Kanak-kanak itu membesar dalam kira-kira lapan hari dan menjadi penduduk kampung jika ada tempat tidur kosong."],
	"funeral": ["早上，家人和邻居送逝者最后一程。这家人今天不用干活，以后也会回来探望。", "In the morning family and neighbours go with them on the last road. The family does not work today, and later comes back to visit.", "Pada waktu pagi keluarga dan jiran mengiringi pemergian terakhir. Keluarga ini tidak bekerja hari ini, dan kemudian akan datang berziarah."],
}

const SAY := {
	"here": ["在这个甘榜", "In this kampung", "Di kampung ini"],
	"today": ["今天", "Today", "Hari ini"],
	"day": ["第 %d 天", "Day %d", "Hari ke-%d"],
	"tap": ["点一个节日，看看它是什么日子。", "Tap a feast to read what it is about.", "Ketik satu perayaan untuk membaca kisahnya."],
	"no_run": ["挑战赛里没有这一天。", "Not kept in a short run.", "Tidak disambut dalam cabaran."],
	"no_pop": ["村里有 %d 个人就会过这一天。", "It is kept once %d people live here.", "Disambut apabila ada %d orang penduduk."],
	"no_comm": ["有 3 位%s住在这里，就会过这个节。", "It is kept once 3 people of this community live here (%s).", "Disambut apabila 3 orang daripada kaum ini tinggal di sini (%s)."],
	"no_place": ["建了%s，就会过这个节。", "It is kept once there is a %s.", "Disambut apabila ada %s."],
}

# The page that is open, kept here because FestUI is made anew when the screen turns: which kind, whose, and how far
# the calendar was scrolled when it was opened.
static var shown := ""
static var shown_comm := ""
static var year_at := 0

static func say(k: String, args: Array = []) -> String:
	var t: String = SAY[k][L.lang]
	return t if args.is_empty() else t % args

## How much of the interface's own measure a fingertip (44 points of the screen) takes. The interface is 720 wide on
## any phone held upright, so on a small one 44 of its units are half a fingertip: the calendar and its pages, which
## have the room, grow with this.
static func finger(ui: UI) -> float:
	var points := ui.main.get_window().size.x / maxf(1.0, DisplayServer.screen_get_scale())
	return clampf(UI.TOUCH * ui._vp.x / maxf(1.0, points), UI.TOUCH, 92.0)

## The size of a text there: larger on a small screen, by as much as its width allows.
static func pt(ui: UI, size: int) -> int:
	return roundi(size * clampf(finger(ui) / UI.TOUCH, 1.0, 1.25 if ui._wide else 1.45))

## Every kind the calendar can show: the feasts of the year, and what happens in the houses.
static func kinds() -> PackedStringArray:
	var out := PackedStringArray()
	for e: Dictionary in Festival.CAL:
		out.append(e["id"])
	out.append_array(HOUSE)
	return out

static func title(id: String) -> String:
	return L.t(("ev_" if HOUSE.has(id) else "fest_") + id)

static func about(id: String, comm := "", lang := -1) -> String:
	var n := L.lang if lang < 0 else lang
	if FROM_CARDS.has(id):
		return Cards.body(Festival.entry(id)["card"], n)
	var k := id if ABOUT.has(id) else id + "_" + comm
	return ABOUT[k][n] if ABOUT.has(k) else ""

static func here(id: String, lang := -1) -> String:
	return HERE[id][L.lang if lang < 0 else lang] if HERE.has(id) else ""

## In how many days: 0 = today, -1 = nobody here keeps it as things stand. Today counts only if it is really being
## kept: a feast whose people came this very morning is next year's.
static func days_to(f: Festival, id: String) -> int:
	if str(f.today.get("id", "")) == id:
		return 0
	for k in range(1, Festival.YEAR + Festival.FIRST_DAY + 1):
		if str(f.on_day(f.g.day + k).get("id", "")) == id:
			return k
	return -1

## Why nobody here keeps it yet, in a sentence ("" = it is kept).
static func why_not(f: Festival, e: Dictionary) -> String:
	var no := f.lacks(e)
	if no == "":
		return ""
	if no == "run":
		return say("no_run")
	if no.is_valid_int():
		return say("no_pop", [int(no)])
	if no == "comm":
		return say("no_comm", [L.t("c_" + str(e["comm"][0]))])
	return say("no_place", [L.t("b_" + no)])

## What would make the feast grander and is not there: buildings first, then cooked meals in the stores (Festival.worth).
static func missing(f: Festival, e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var want: Array = ["balai"]
	if (e["comm"] as Array).size() == 1:
		want.append(Festival.FAITH[e["comm"][0]])
	want.append_array(EXTRA.get(str(e["id"]), []))
	for id: String in want:
		if f.g.find(id) == null:
			out.append(id)
	if float(f.g.res["makanan"]) < 2.0:
		out.append("makanan")
	return out

static func chips(fui: FestUI, id: String, comm: String) -> Array:
	var f := fui.f
	if HOUSE.has(id):
		var on := str(f.events.now.get("kind", "")) == id
		var l: Array = [UI.row("c_" + comm, L.t("c_" + comm))]
		if on:
			l.push_front(UI.row("f_year", say("today")))
			l.append_array(fui._when())
		else:   # the page was left open overnight
			l.append(UI.row("clock", L.t("fest_done")))
		if id == "wedding":
			l.append(UI.row("smile", "+3", "good", "tip_fest_happy"))
		return l
	var e := Festival.entry(id)
	var n := days_to(f, id)
	var rows: Array = [UI.row("f_year", say("day", [int(e["yd"])]))]
	if n == 0:
		rows.append_array(fui._when())
	elif n > 0:
		rows.append(UI.row("clock", L.t("fest_in", [n]) if n > 1 else L.t("fest_tomorrow")))
	var comms: Array = e["comm"]
	rows.append(UI.row("people", L.t("fest_all")) if comms.size() > 1 else UI.row("c_" + str(comms[0]), L.t("c_" + str(comms[0]))))
	if n < 0:
		return rows
	rows.append(UI.row("smile", "+%d" % int(round(float(f.worth(e)[0]))), "good", "tip_fest_happy"))
	if not f.held.has(id):
		rows.append(UI.row("star", "+1", "good", "tip_fest_seri"))
	for m in missing(f, e):
		rows.append(UI.row("up", L.t("b_" + m) if D.B.has(m) else L.t(m), "warn", "tip_fest_more"))
	return rows

## Opens the page of a kind. `comm`: whose wedding, birth or funeral it is.
static func open(fui: FestUI, id: String, comm := "") -> void:
	var ui := fui.ui
	if ui.sheet_kind == "year":
		year_at = ui.sheet_scroll.scroll_vertical
	if ui.sheet_kind != "fest_card" or shown != id or shown_comm != comm:
		ui._open_key = ""   # (another one: from its top)
	shown = id
	shown_comm = comm
	ui._open("fest_card", title(id))
	var head: Label = ui.head_box.get_child(0)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.text = L.soft(head.text)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_size_override("font_size", pt(ui, UI.F_L + 2))
	var top := ui.hbox(UI.GAP + 2)
	ui.sheet_body.add_child(top)
	var pic := ui.pic("f_" + id, pt(ui, 64))
	if ART.has(id):   # the picture of the book, large
		(pic.get_child(0) as Control).free()
		pic.add_child(CardArt.rect(ui, ART[id], pt(ui, 128)))
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(pic)
	var fl := ui.chips_live(func() -> Array: return chips(fui, id, comm), pt(ui, UI.F_M - 1))
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fl)
	# one sentence; the whole text and what is to be seen here wait behind "more"
	var view = Later.of("card_view")
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(UI.PAPER2, UI.R_CHIP, Color(0, 0, 0, 0), 0, 9))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := ui.vbox(2)
	p.add_child(v)
	v.add_child(ui.lbl(say("here"), pt(ui, UI.F_S), UI.MAROON))
	v.add_child(ui.lbl(here(id), pt(ui, UI.F_M - 1), UI.INK, true))
	view.fold(ui, ui.sheet_body, [ui.lbl(view.fest_page(id, comm)["line"], pt(ui, UI.F_M + 1), UI.INK, true)], [ui.lbl(about(id, comm), pt(ui, UI.F_M), UI.INK, true), p])
	if id == Court.DAY and fui.f.g.run == null:   # the treat of that day (not in a Cabaran run)
		ui.sheet_body.add_child(ui.lbl(Court.t("cal"), pt(ui, UI.F_M - 1), UI.MAROON, true))
	if not HOUSE.has(id):
		var why := ui.lbl("", pt(ui, UI.F_S + 1), UI.TEAK, true)
		ui.sheet_body.add_child(why)
		var upd := func() -> void:
			if is_instance_valid(why):
				why.text = why_not(fui.f, Festival.entry(id))
				why.visible = why.text != ""
		ui.updaters.append(upd)
		upd.call()
	var h := ui.hbox(UI.GAP)
	ui.sheet_body.add_child(h)
	var back := ui.ibtn("back", func() -> void: fui.open_year(true), 1, L.t("fest_year"), 24)
	back.set_meta("back", true)
	var see := ui.ibtn("target", fui.open_feast, 2, L.t("fest_watch"), 24)   # the feast's own small sheet, which leaves room to look
	see.set_meta("see", true)
	for b: Button in [back, see]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = finger(ui) + 2.0
		b.add_theme_font_size_override("font_size", pt(ui, 19))
		h.add_child(b)
	var on_now := func() -> void:
		if is_instance_valid(see):
			see.visible = now(fui.f, id)
	ui.updaters.append(on_now)
	on_now.call()

## Is there something of it to be seen at this moment?
static func now(f: Festival, id: String) -> bool:
	var on := str(f.events.now.get("kind", "")) == id and f.today.is_empty() if HOUSE.has(id) else str(f.today.get("id", "")) == id
	return on and str(f.status()[0]) == "on"

## One line of the calendar that opens a page: its picture, its name, when.
static func line(fui: FestUI, id: String, comm: String, when: String) -> PanelContainer:
	var ui := fui.ui
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color("d3ebd6"), UI.R_CHIP, Color(UI.INK, 0.15), 1, 6))
	p.custom_minimum_size = Vector2(0, finger(ui) + 2.0)
	var h := ui.hbox(8)
	p.add_child(h)
	h.add_child(ui.icon("f_" + id, pt(ui, 28)))
	var l := ui.lbl(title(id), pt(ui, UI.F_M))
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(ui.lbl(when, pt(ui, UI.F_S + 1), UI.TEAK))
	h.add_child(ui.icon("right", 18))
	ui.tappable(p, func() -> void: open(fui, id, comm), true)
	p.set_meta("fest", id)
	return p
