class_name Outfits
extends RefCounted
## What people put on besides the dress of their kind (Chars.COSTUMES): the outfit sets of the cloth trade, and
## the working dress of the women who fish, hunt and wash tin.
##
## A set is clothes and headgear together, because hair is dressed to fit under each headcloth, cap or pin. A
## villager owns at most one (Agents.Unit.garb, "" = dressed as ever) and keeps their own face and skin in it.
## Each set is ONE welded figure like every other (Chars._meshes), in three colourways that go with the three
## faces of a kind, so wearing one costs no draw.
##
##   Outfits.id("melayu", true, 1)     the set of a community, for women or men, of a grade: 0 plain, 1 good, 2 fine
##   Outfits.name_of(id)               its name in the player's language
##   Outfits.figure(id)                the set whose figure is drawn for it (all thirty have their own; "" for a set that is not theirs)
##   Outfits.look(kind, garb, woman)   what the figure builder is to make instead of the dress of the kind ({} = that)
##
## The dress follows what was written down between 1433 and 1518 for Melaka (docs/VILLAGERS.md): for everybody an
## unsewn wrap, the short close jacket pulled on and slit at the throat, a square headcloth for Malay men and a hair
## knot for the women; among the Chinese the short jacket and trousers of those who labour, the dark crossed gown,
## the black net cap, the four-cornered gauze cap and hair in a bun; for Indian men the white waistcloth and muslin
## turban of the Coromandel trade or the merchant's long robe, for the women one draped cloth. The Kadazan-Dusun
## and Iban sets are plain, period-safe ones that await a community adviser (see the note above their rows).
## Rank shows in the cloth, not the cut: plain is undyed or one quiet colour, good is dyed with a second colour
## and simple headgear, fine is fine cloth, a richer drape, a better headcloth or ornament. Nothing here is yellow:
## that was the ruler's colour, and gold is a thread at hem, cuff and collar, never a cloth. There is no songkok,
## no kebaya, no head veil and no queue: all of those came later. Headgear has no broad brim: a load on the head
## stands on it, a hand passes it, and its wearer can lie down.

const GRADES := ["plain", "good", "fine"]
const GRADE_NAME := [["素布", "Plain cloth", "Kain polos"], ["染布", "Dyed cloth", "Kain celup"], ["细布", "Fine cloth", "Kain halus"]]

## The sets. comm, fem, grade: whose it is. name: zh, en, ms. top / bottom / cloth: jacket or gown, wrap or
## skirt, and headcloth or sash, one of each for each of the three faces of a kind. cut: how the cloth below the
## waist moves (Chars). trim (plain sets): the one quiet colour of an undyed set: a border, a sash, a tie, of yarn dyed
## with madder, indigo or leaves. body / head: what Outfits.body and Outfits.head make of it (a set without them would have no
## figure and show the everyday dress: the garb check holds that none is). garment / headgear: the same in words.
const SETS := {
	"melayu_m_plain": {"comm": "melayu", "fem": false, "grade": 0, "name": ["素布围裹配头巾", "Plain wrap and headcloth", "Kain polos dan destar"],
		"garment": "undyed wrap to the calf, short close jacket", "headgear": "plain square headcloth tied behind",
		"cut": "sarong", "body": "wrap", "head": "kerchief", "top": ["f0e7d4", "d6bd92", "a4774c"], "bottom": ["cdb48a", "a67c54", "efe8d8"], "cloth": ["f0e8d6", "e2cfa8", "efe6d2"], "trim": ["a24e3a", "3f6485", "5f7a4c"]},
	"melayu_m_good": {"comm": "melayu", "fem": false, "grade": 1, "name": ["花短衣配腰带", "Flowered jacket and sash", "Baju berbunga dan ikat pinggang"],
		"garment": "striped dark wrap, flowered short jacket, sash", "headgear": "coloured headcloth with one fold",
		"cut": "sarong", "body": "wrap", "head": "destar", "top": ["a8402e", "2f6a6e", "7a3a62"], "bottom": ["2c3a5c", "5a2c30", "2e4a44"], "cloth": ["2f5a86", "b04a2c", "3f7a5c"]},
	"melayu_m_fine": {"comm": "melayu", "fem": false, "grade": 2, "name": ["丝绸长衣配短剑", "Silk coat and keris", "Baju sutera dan keris"],
		"garment": "silk wrap, figured silk coat to the thigh, sash and keris", "headgear": "fine folded headcloth with a thread of gold",
		"cut": "sarong", "body": "coat", "head": "tengkolok", "top": ["1f5c50", "7a1f34", "24407a"], "bottom": ["7a1f34", "1f4a6a", "5c2a5a"], "cloth": ["b8322c", "1c6650", "8a2a4a"]},
	"melayu_f_plain": {"comm": "melayu", "fem": true, "grade": 0, "name": ["白围裹配短衣", "White wrap and jacket", "Kain putih dan baju pendek"],
		"garment": "white wrap to the ankle, short close jacket", "headgear": "hair in a knot behind",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["f2ebdc", "c99a68", "e4cda4"], "bottom": ["b5875c", "efe9da", "8a6244"], "cloth": ["a24e3a", "5f7a4c", "3f6485"], "trim": ["a24e3a", "5f7a4c", "3f6485"]},
	"melayu_f_good": {"comm": "melayu", "fem": true, "grade": 1, "name": ["花长衣配披肩布", "Flowered tunic and shoulder cloth", "Baju labuh berbunga dan kain bahu"],
		"garment": "coloured wrap, flowered tunic to the thigh slit at the throat, a broad cloth over the shoulder", "headgear": "knot with a flower",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["b8483a", "2f7a78", "8a4a86"], "bottom": ["2f4a7a", "7a2c3c", "34604a"], "cloth": ["2f5f8a", "c8503c", "3f8a6a"]},
	"melayu_f_fine": {"comm": "melayu", "fem": true, "grade": 2, "name": ["丝绸长衣配细披肩", "Silk tunic and fine scarf", "Baju labuh sutera dan selendang halus"],
		"garment": "silk wrap, silk tunic to the knee piped with a thread of gold, fine scarf over both shoulders", "headgear": "high knot with a gold pin and flowers",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["8a1f3c", "1f5c6a", "6a2e52"], "bottom": ["1f4a5c", "7a2440", "24506a"], "cloth": ["c8324a", "2f8a7a", "a85a78"]},
	"cina_m_plain": {"comm": "cina", "fem": false, "grade": 0, "name": ["短衫长裤", "Short jacket and trousers", "Baju pendek dan seluar"],
		"garment": "short crossed jacket and trousers, rope belt", "headgear": "topknot tied in a cloth",
		"cut": "baju", "body": "jacket", "head": "topknot", "top": ["efe7d3", "cdb182", "a98960"], "bottom": ["8f7a5c", "6f5a44", "e4dac2"], "cloth": ["3f5f80", "9a4a36", "5a7048"], "trim": ["3f5f80", "9a4a36", "5a7048"]},
	"cina_m_good": {"comm": "cina", "fem": false, "grade": 1, "name": ["深色长袍配网巾", "Dark gown and net cap", "Jubah gelap dan topi jala"],
		"garment": "dark crossed-collar gown, wide and pleated", "headgear": "round black net cap over the topknot",
		"cut": "robe", "body": "gown", "head": "netcap", "top": ["2a2c3a", "26364e", "3a2c34"], "bottom": ["d8d0bc", "d8d0bc", "d8d0bc"], "cloth": ["6a7a8c", "8a3a2c", "5a6a4a"]},
	"cina_m_fine": {"comm": "cina", "fem": false, "grade": 2, "name": ["丝绸长袍配方巾", "Silk gown and square cap", "Jubah sutera dan topi persegi"],
		"garment": "figured silk gown with a sash, square-toed shoes", "headgear": "tall four-cornered cap of black gauze",
		"cut": "robe", "body": "gown", "head": "squarecap", "top": ["1f4f7a", "2f6a4a", "6a2440"], "bottom": ["e8e0cc", "e8e0cc", "e8e0cc"], "cloth": ["b8342c", "2c3a5c", "2f6a5a"]},
	"cina_f_plain": {"comm": "cina", "fem": true, "grade": 0, "name": ["素色袄裙", "Plain jacket and skirt", "Baju dan kain polos"],
		"garment": "plain crossed jacket and long skirt", "headgear": "hair in a bun, tied with a cloth",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["f1e9d6", "dac297", "b7966a"], "bottom": ["a8845c", "7d6248", "ebe1cb"], "cloth": ["9a4a56", "48688a", "5f7a4c"], "trim": ["9a4a56", "48688a", "5f7a4c"]},
	"cina_f_good": {"comm": "cina", "fem": true, "grade": 1, "name": ["染色袄配百折裙", "Dyed jacket, pleated skirt", "Baju celup, kain berlipat"],
		"garment": "dyed crossed jacket, pleated skirt", "headgear": "bun with one pin",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["4a78a8", "b85a4a", "5a8a6a"], "bottom": ["2c3a5c", "3a2c44", "5a2c30"], "cloth": ["e8dcc0", "e8dcc0", "e8dcc0"]},
	"cina_f_fine": {"comm": "cina", "fem": true, "grade": 2, "name": ["丝绸袄裙配金发饰", "Silk jacket and gold pins", "Baju sutera dan cucuk sanggul emas"],
		"garment": "silk crossed jacket and skirt with a woven hem", "headgear": "high bun with gold pins",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["c8324a", "2f6a8a", "7a3a6a"], "bottom": ["2f5a4a", "7a2438", "2c3a6a"], "cloth": ["f0e6cc", "f0e6cc", "f0e6cc"]},
	# --- Indian: a white cotton cloth below the waist and a muslin turban for the men of the Coromandel trade, the long
	# robe of the merchants "after the fashion of Cairo"; for the women one cloth, wound and drawn over the shoulder ---
	"india_m_plain": {"comm": "india", "fem": false, "grade": 0, "name": ["白腰布配小头巾", "White waistcloth, small turban", "Kain putih dan serban kecil"],
		"garment": "white waistcloth to the calf, bare chest", "headgear": "small turban of the same cotton",
		"cut": "veshti", "body": "veshti", "head": "turban", "top": ["e6d8b8", "d8c096", "d4c8a8"], "bottom": ["e4d6b0", "e6d2aa", "d0aa7a"], "cloth": ["e8dab8", "ead9b6", "f6f1e4"], "trim": ["9a3f34", "3a5a80", "5a7048"]},
	"india_m_good": {"comm": "india", "fem": false, "grade": 1, "name": ["镶边白布配披肩布", "Bordered cloth, shoulder cloth", "Kain bertepi dan kain bahu"],
		"garment": "white cloth with a woven border, a dyed cloth over the shoulder", "headgear": "white turban, its end hanging behind",
		"cut": "veshti", "body": "veshti", "head": "turban", "top": ["a8322c", "2f5a86", "3f6e4a"], "bottom": ["f4f0e4", "f2ecde", "f6f2ea"], "cloth": ["f6f2e8", "f4efe2", "f7f4ec"]},
	"india_m_fine": {"comm": "india", "fem": false, "grade": 2, "name": ["细布长袍配大头巾", "Muslin robe and great turban", "Jubah kain halus dan serban besar"],
		"garment": "long muslin robe of a merchant, a patterned sash, gold earrings", "headgear": "great turban, white or red",
		"cut": "robe", "body": "jubah", "head": "turban", "top": ["f4f0e6", "efe9da", "f6f3ec"], "bottom": ["2f5a86", "a8322c", "2f6a5a"], "cloth": ["b02a2c", "f6f2e8", "8a2438"]},
	"india_f_plain": {"comm": "india", "fem": true, "grade": 0, "name": ["素棉披裹", "Plain cotton drape", "Kain kapas polos"],
		"garment": "one plain cotton cloth, wound and drawn over the shoulder", "headgear": "a long braid",
		"cut": "sarong", "body": "drape", "head": "braid", "top": ["b8a880", "a89468", "b0907c"], "bottom": ["f0e8d6", "d9bb8e", "b48a60"], "cloth": ["a8443a", "46683f", "34567c"], "trim": ["a8443a", "46683f", "34567c"]},
	"india_f_good": {"comm": "india", "fem": true, "grade": 1, "name": ["镶边彩色披裹", "Bordered coloured drape", "Kain berwarna bertepi"],
		"garment": "dyed drape with a border of another colour, glass bangles", "headgear": "the braid coiled low, jasmine round it",
		"cut": "sarong", "body": "drape", "head": "braid", "top": ["f08a3a", "f3ecd8", "e8563c"], "bottom": ["b8323c", "2f5f8a", "3f7a52"], "cloth": ["2f4a7a", "c8503c", "8a2c44"]},
	"india_f_fine": {"comm": "india", "fem": true, "grade": 2, "name": ["花纹丝绸披裹", "Patterned silk drape", "Kain sutera bercorak"],
		"garment": "patterned silk drape, gold necklace, earrings and bangles", "headgear": "jasmine and flowers in the hair, a jewel in the parting",
		"cut": "sarong", "body": "drape", "head": "braid", "top": ["f3ecd8", "e8563c", "f08a3a"], "bottom": ["7a1f4a", "1f5c6a", "8a2a2a"], "cloth": ["1f5c50", "8a2440", "24407a"]},
	# --- Kadazan-Dusun and Iban: plain, period-safe sets, drawn back from accounts of the 19th century because nothing
	# older was found. No ceremonial dress and no sacred pattern; no black velvet with gold braid and coins, no brass
	# corset and no silver crown, which are of later times. They wait for the eye of a community adviser. ---
	"kadazan_m_plain": {"comm": "kadazan", "fem": false, "grade": 0, "name": ["树皮布围裹配头带", "Bark-cloth wrap and headband", "Kain kulit kayu dan ikat kepala"],
		"garment": "bark-cloth wrap to the knee, open bark-cloth vest, a cord of fibre", "headgear": "bark-cloth band round the brow",
		"cut": "sarong", "body": "kd", "head": "barkband", "top": ["b9824e", "d0a878", "96683e"], "bottom": ["b47a46", "c89c68", "8c5c36"], "cloth": ["8e5a2e", "7e4e28", "b98a5a"], "trim": ["8a3226", "2c3a56", "5c3a24"]},
	"kadazan_m_good": {"comm": "kadazan", "fem": false, "grade": 1, "name": ["靛黑围裹配深色头巾", "Indigo wrap and dark headcloth", "Kain nila dan kain kepala gelap"],
		"garment": "indigo-black wrap to the knee, sleeveless chest cloth, coils of red and black rattan", "headgear": "dark headcloth, knotted at the side",
		"cut": "sarong", "body": "kd", "head": "kdcloth", "top": ["33466a", "2c4a5c", "3a3c66"], "bottom": ["2a3a5c", "24404e", "303258"], "cloth": ["222c48", "1c3040", "262846"]},
	"kadazan_m_fine": {"comm": "kadazan", "fem": false, "grade": 2, "name": ["细布围裹配红边头巾", "Fine wrap, red-edged headcloth", "Kain halus, kain kepala bertepi merah"],
		"garment": "the same in fine cloth with a red hem, a string of beads, a brass ring on each arm", "headgear": "dark headcloth with a red edge",
		"cut": "sarong", "body": "kd", "head": "kdcloth", "top": ["1c2440", "172636", "211d3c"], "bottom": ["171c34", "13212c", "1b1730"], "cloth": ["15192c", "111c26", "181528"]},
	"kadazan_f_plain": {"comm": "kadazan", "fem": true, "grade": 0, "name": ["树皮布围裹配头带", "Bark-cloth wrap and headband", "Kain kulit kayu dan ikat kepala"],
		"garment": "bark-cloth wrap below the knee and a chest cloth, a cord of fibre", "headgear": "bark-cloth band, the hair knotted behind",
		"cut": "sarong", "body": "kd", "head": "barkband", "top": ["c08a56", "d4ac7c", "a06e42"], "bottom": ["a86e3c", "c89c68", "8c5c36"], "cloth": ["7e4e28", "8e5a2e", "b98a5a"], "trim": ["8a3226", "2c3a56", "8a3226"]},
	"kadazan_f_good": {"comm": "kadazan", "fem": true, "grade": 1, "name": ["靛黑围裹配藤圈", "Indigo wrap and rattan coils", "Kain nila dan lilitan rotan"],
		"garment": "indigo-black wrap below the knee and chest cloth, coils of red and black rattan round the hips", "headgear": "dark headcloth laid over the hair and hanging behind",
		"cut": "sarong", "body": "kd", "head": "kdcloth", "top": ["33466a", "2c4a5c", "3a3c66"], "bottom": ["2a3a5c", "24404e", "303258"], "cloth": ["222c48", "1c3040", "262846"]},
	"kadazan_f_fine": {"comm": "kadazan", "fem": true, "grade": 2, "name": ["细布围裹配珠饰铜环", "Fine wrap, beads and brass rings", "Kain halus, manik dan gelang tembaga"],
		"garment": "the same in fine cloth with a red hem, strings of beads, a few brass rings on the arms", "headgear": "dark headcloth with a red edge",
		"cut": "sarong", "body": "kd", "head": "kdcloth", "top": ["1c2440", "172636", "211d3c"], "bottom": ["171c34", "13212c", "1b1730"], "cloth": ["15192c", "111c26", "181528"]},
	"iban_m_plain": {"comm": "iban", "fem": false, "grade": 0, "name": ["树皮腰布配藤带", "Bark loincloth, rattan band", "Cawat kulit kayu dan ikat rotan"],
		"garment": "bark loincloth with its ends hanging before and behind, rattan rings under the knee", "headgear": "band of plaited rattan",
		"cut": "sirat", "body": "ib", "head": "rattanband", "top": ["b47a46", "cea070", "94623a"], "bottom": ["b47a46", "cea070", "94623a"], "cloth": ["94826c", "8a7862", "9c8a74"], "trim": ["9a3428", "2c3a5a", "9a3428"]},
	"iban_m_good": {"comm": "iban", "fem": false, "grade": 1, "name": ["棉腰布配红头巾", "Cotton loincloth, red headcloth", "Cawat kapas dan kain kepala merah"],
		"garment": "dyed cotton loincloth with banded ends, short sleeveless jacket of undyed cotton", "headgear": "red headcloth, one end standing",
		"cut": "sirat", "body": "ib", "head": "labong", "top": ["e6dcc0", "dccfae", "e9e0c8"], "bottom": ["9a2c28", "26365a", "8a2a3a"], "cloth": ["b02c28", "b83a2c", "a82838"]},
	"iban_m_fine": {"comm": "iban", "fem": false, "grade": 2, "name": ["花纹短衣配羽饰藤帽", "Patterned jacket, feathered cap", "Baju bercorak dan topi rotan berbulu"],
		"garment": "jacket woven in bands, loincloth with long banded ends, bead strings and shell armlets", "headgear": "rattan cap with one feather",
		"cut": "sirat", "body": "ib", "head": "rattancap", "top": ["7a241e", "24304e", "6a2230"], "bottom": ["8a2420", "1f2c4e", "7a2030"], "cloth": ["c0392c", "c8503c", "b8323e"]},
	"iban_f_plain": {"comm": "iban", "fem": true, "grade": 0, "name": ["素短裙配藤带", "Plain short skirt, rattan band", "Kain pendek polos dan ikat rotan"],
		"garment": "short plain skirt to the knee and a chest cloth, a cord of fibre", "headgear": "band of plaited rattan, the hair knotted low",
		"cut": "sarong", "body": "ib", "head": "rattanband", "top": ["c69260", "dab488", "a87448"], "bottom": ["b47a46", "c89c68", "8c5c36"], "cloth": ["94826c", "8a7862", "9c8a74"], "trim": ["9a3428", "2c3a5a", "9a3428"]},
	"iban_f_good": {"comm": "iban", "fem": true, "grade": 1, "name": ["条纹裙配短衣", "Striped skirt and short jacket", "Kain berjalur dan baju pendek"],
		"garment": "skirt to the knee woven in stripes, short sleeveless jacket, rattan rings at the waist", "headgear": "red headcloth tied round the hair",
		"cut": "sarong", "body": "ib", "head": "labong", "top": ["26365a", "8a2a26", "2a3a5a"], "bottom": ["8a2a26", "26365a", "7a2a3a"], "cloth": ["b02c28", "b83a2c", "a82838"]},
	"iban_f_fine": {"comm": "iban", "fem": true, "grade": 2, "name": ["花纹衣裙配贝珠饰", "Patterned dress, shells and beads", "Baju bercorak, kerang dan manik"],
		"garment": "jacket and skirt woven in bands, bead strings, shell bangles and a belt of shell discs", "headgear": "beaded band, the hair knotted high with a shell comb and a flower",
		"cut": "sarong", "body": "ib", "head": "beadband", "top": ["1f2c4e", "7a2420", "24304e"], "bottom": ["7a2420", "1f2c4e", "6a2030"], "cloth": ["c0392c", "c8503c", "b8323e"]},
}

## The working dress of women at the three trades whose gear is the job (Agents._kind). The men's stand in
## Chars.COSTUMES under the same names; these go by the same three colourways, so that a jetty reads as one crew.
## A kain hitched to the knee, a short jacket with the sleeves pushed up, the hair knotted and under a cloth or a
## hat against the sun.
const WORK := {
	"nelayan": {"cut": "sarong", "body": "fisher", "head": "suncloth", "top": ["4f93b8", "6fb0a8", "e6e0cc"], "bottom": ["3a4660", "2f5a5c", "5a4a5c"], "cloth": ["d8482e", "f0e6cc", "c8553a"]},
	"pemburu": {"cut": "sarong", "body": "hunter", "head": "huntplait", "top": ["4f7a3c", "7a7034", "3a7058"], "bottom": ["8c4a30", "7a5c34", "6c3c44"], "cloth": ["d23c28", "d23c28", "d23c28"]},
	"pelombong": {"cut": "sarong", "body": "miner", "head": "minerhat", "top": ["5a7a94", "a8703c", "6a7a4a"], "bottom": ["4a4a5a", "5a4438", "4a5240"], "cloth": ["f0e6cc", "d8482e", "d9c7a0"]},
}

# ---------- the table ----------

## The set of a community for women or men at a grade (0 plain, 1 good, 2 fine); "" when there is none.
static func id(comm: String, fem: bool, grade: int) -> String:
	var k := "%s_%s_%s" % [comm, "f" if fem else "m", GRADES[clampi(grade, 0, 2)]]
	return k if SETS.has(k) else ""

static func has(garb: String) -> bool:
	return SETS.has(garb)

## Every set a person of that community and sex may wear, plain first.
static func of(comm: String, fem: bool) -> Array[String]:
	var out: Array[String] = []
	for g in 3:
		var k := id(comm, fem, g)
		if k != "":
			out.append(k)
	return out

static func grade(garb: String) -> int:
	return int(SETS[garb]["grade"]) if SETS.has(garb) else -1

## Was this colour dyed? Cotton as it grows, bark cloth and plaited fibre are whites, creams and warm browns.
static func dyed(c: Color) -> bool:
	return not (c.s < 0.13 or (c.h > 0.035 and c.h < 0.16 and c.s < 0.66)) or c.v < 0.25

## The dress somebody goes about in without a set: [jacket, lower cloth, sash or headcloth] of that look.
static func everyday(kind: String, variant: int, age: int) -> Array[Color]:
	var v := posmod(variant, VillageDress.count(kind, age))
	if v >= 3:
		var row: Array = VillageDress.LOOKS[kind][v - 3]
		return [MB.C(row[0]), MB.C(row[1]), MB.C(row[2])]
	var cs: Dictionary = Chars.COSTUMES[kind]
	var cloths: Array = cs.get("cloth", ["d8482e", "f0e6cc", "e0a83a"])
	return [MB.C(cs["top"][v % (cs["top"] as Array).size()]), MB.C(cs["bottom"][v % (cs["bottom"] as Array).size()]), MB.C(cloths[v % cloths.size()])]

## Is it as plain as a plain set: undyed, but for one of the three?
static func as_plain(kind: String, variant: int, age: int) -> bool:
	var n := 0
	for c in everyday(kind, variant, age):
		n += int(dyed(c))
	return n <= 1

static func name_of(garb: String) -> String:
	return str(SETS[garb]["name"][L.lang]) if SETS.has(garb) else ""

## Has this set a figure of its own?
static func built(garb: String) -> bool:
	return SETS.has(garb) and (SETS[garb] as Dictionary).has("body")

## The set that is drawn for somebody of `kind` who owns `garb`: the set itself; while it has no figure yet, the
## best built one of the same people below it; and "" (the everyday dress) when there is none, or when the set is
## not one of that kind's people at all.
static func figure(garb: String, kind := "") -> String:
	if not SETS.has(garb):
		return ""
	var s: Dictionary = SETS[garb]
	if kind != "" and D.COMM_INFO[s["comm"]]["f" if s["fem"] else "m"] != kind:
		return ""
	for g in range(int(s["grade"]), -1, -1):
		var k := id(s["comm"], s["fem"], g)
		if built(k):
			return k
	return ""

## What the figure builder makes instead of the dress of the kind: a set that is worn, or a woman's working
## dress. {} = nothing: the dress of the kind, as ever.
static func look(kind: String, garb: String, woman: bool) -> Dictionary:
	if garb != "":
		return SETS.get(garb, {})
	if woman and WORK.has(kind):
		return WORK[kind]
	return {}

## Is this a kind that is put on for a trade, over whoever the person is?
static func is_work(kind: String) -> bool:
	return WORK.has(kind) or kind == "baba" or kind == "nyonya"

# ---------- the figures ----------

const UNDYED := Color(0.93, 0.9, 0.82)

static func _torso(woman: bool) -> Chars.Loft:
	if woman:
		return Chars.Loft.new([[0.132, 0, 0.094, 0.083], [0.165, 0.002, 0.088, 0.077], [0.21, 0.003, 0.08, 0.071], [0.25, 0.002, 0.076, 0.066], [0.283, 0, 0.066, 0.057], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
	return Chars.Loft.new([[0.135, 0, 0.09, 0.077], [0.165, 0.002, 0.092, 0.08], [0.21, 0.003, 0.084, 0.073], [0.25, 0.002, 0.088, 0.068], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])

## A long gown from the shoulders to the feet (as Chars._body cuts a robe).
static func _gown_loft() -> Chars.Loft:
	return Chars.Loft.new([[0.028, 0, 0.122, 0.112], [0.06, 0, 0.12, 0.108], [0.11, 0, 0.11, 0.096], [0.165, 0.002, 0.099, 0.085], [0.21, 0.003, 0.091, 0.077], [0.25, 0.002, 0.09, 0.07], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])

## Small flowers strewn over a jacket: a pale bloom with a dark eye, in rows that do not line up.
static func _flowers(b: MB, t: Chars.Loft, col: Color, eye: Color, y0: float, y1: float) -> void:
	for r in 3:
		var y := lerpf(y0, y1, r / 2.0)
		for k in 6:
			var a := Chars.FRONT + (k - 2.5 + 0.5 * (r % 2)) * 1.02
			if absf(wrapf(a - Chars.FRONT, -PI, PI)) < 0.2:
				continue   # (the opening of the jacket)
			t.dot(b, t.uy(y, a), a, 0.0085, 0.0085, col, 0.0052, 5)
			t.dot(b, t.uy(y, a), a, 0.0034, 0.0034, eye, 0.0064, 4)

## Stripes down a wrap, all the way round: pairs of a broad and a fine one.
static func _stripes(b: MB, sl: Chars.Loft, y0: float, y1: float, n: int, col: Color, fine: Color) -> void:
	for k in n:
		var a := TAU * k / n + 0.2
		var um := sl.uy((y0 + y1) * 0.5, a)
		var half := (y1 - y0) * 0.5
		sl.line(b, um, a, [Vector2(0, -half), Vector2(0, 0), Vector2(0, half)], 0.011, col, 0.0036, 1.0, MB.CLOTH)
		sl.line(b, um, a + 0.19, [Vector2(0, -half), Vector2(0, 0), Vector2(0, half)], 0.0038, fine, 0.0036, 1.0, MB.CLOTH)

## The two ends of a sash knotted at the hip, hanging and swinging.
static func _sash_ends(b: MB, x: float, col: Color, tip: Color, mat := MB.COTTON, long := 0.085) -> void:
	var s := signf(x)
	Chars._ball(b, 0.014, x, 0.166, 0.086, col, mat, Vector3.ONE, 5, 3)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.164, 0.086), Vector3(x + s * 0.01, 0.164 - long * 0.5, 0.106), Vector3(x + s * 0.008, 0.164 - long, 0.105)], [0.008, 0.017, 0.012], [col, col, tip], mat, 5)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.164, 0.086), Vector3(x - s * 0.012, 0.164 - long * 0.4, 0.106), Vector3(x - s * 0.016, 0.164 - long * 0.75, 0.108)], [0.008, 0.015, 0.01], [col.darkened(0.1), col.darkened(0.1), tip], mat, 5)

## The body and clothes of a set or of a woman's working dress.
static var _trim := Color.WHITE   # the one colour of the plain set that is being made (SETS.trim)

static func _take_trim(look_: Dictionary, tone: int, other: Color) -> void:
	var l: Array = look_.get("trim", [])
	_trim = other if l.is_empty() else MB.C(l[posmod(tone, l.size())])

static func body(b: MB, look_: Dictionary, grade_: int, woman: bool, top: Color, bot: Color, cloth: Color, skin: Color, tone := 0) -> void:
	_take_trim(look_, tone, cloth)
	match look_["body"]:
		"veshti":
			_veshti_body(b, grade_, top, bot, skin)
		"jubah":
			_jubah_body(b, top, bot)
		"drape":
			_drape_body(b, grade_, tone, top, bot, cloth, skin)
		"kd":
			_kd_body(b, grade_, woman, top, bot, cloth, skin)
		"ib":
			if woman:
				_ib_woman(b, grade_, top, bot, cloth, skin)
			else:
				_ib_man(b, grade_, top, bot, cloth, skin)
		"wrap", "coat":
			_wrap_body(b, look_["body"] == "coat", grade_, woman, top, bot, cloth, skin)
		"jacket":
			_cina_jacket(b, top, bot, cloth)
		"gown":
			_cina_gown(b, grade_, top, bot, cloth)
		"aoqun":
			_aoqun(b, grade_, top, bot, cloth)
		"fisher", "hunter", "miner":
			_work_body(b, look_["body"], top, bot, cloth, skin)

## Malay dress: the wrap and the short close jacket of plain people; a tunic to the thigh for a woman of some means
## and to the knee for one of many, a cloth over the shoulder; for a man of means the coat to the thigh with sash and
## keris. All are pulled on over the head and slit at the throat (no row of buttons down the front: that is the
## kebaya's and the shirt's, both later). Gold is thread: a line at hem, cuff and collar and in the head panel of the
## wrap, never the whole cloth.
static func _wrap_body(b: MB, coat: bool, grade_: int, woman: bool, top: Color, bot: Color, cloth: Color, _skin: Color) -> void:
	var t := _torso(woman)
	var silk := grade_ == 2
	var trim := Chars.GOLD if silk else (_trim if grade_ == 0 else top.lightened(0.38))
	var tmat := MB.GOLD if silk else MB.COTTON
	# the wrap: to the ankle on a woman, to the calf on a man
	var sl := Chars._skirt(b, bot, MB.CLOTH if silk or (grade_ == 1 and woman) else MB.COTTON, 0.03 if woman else 0.046, 0.1 if woman else 0.096)
	var hem := 0.034 if woman else 0.05
	match grade_:
		0:   # undyed, with a border of dyed yarn
			Chars._belt(b, sl, hem, hem + 0.014, _trim, 0.004, Chars._bm)
			Chars._belt(b, sl, hem + 0.019, hem + 0.0225, _trim, 0.004, Chars._bm)
		1:
			if woman:   # a coloured wrap with its head panel and a border
				Chars._belt(b, sl, hem, hem + 0.016, bot.lerp(cloth, 0.7), 0.004, MB.CLOTH)
				var pan: Array = []
				for k in 4:
					pan.append(Vector2(0.0, -0.045 + k * 0.03))
				sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.38, pan, 0.05, bot.lerp(cloth, 0.55), 0.005, 1.0, MB.CLOTH)
			else:   # stripes
				_stripes(b, sl, hem + 0.004, 0.142, 9, bot.lerp(cloth, 0.75), bot.lightened(0.5))
				Chars._belt(b, sl, hem, hem + 0.008, bot.lightened(0.5), 0.004, Chars._bm)
		_:   # silk: a border of another colour, one line of gold thread, and gold thread in the head panel only
			Chars._belt(b, sl, hem, hem + 0.017, bot.lerp(cloth, 0.6), 0.004, MB.CLOTH)
			Chars._belt(b, sl, hem + 0.017, hem + 0.022, Chars.GOLD, 0.0045, MB.GOLD)
			var pan: Array = []
			for k in 4:
				pan.append(Vector2(0.0, -0.045 + k * 0.03))
			sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.38, pan, 0.046, bot.lerp(cloth, 0.6), 0.005, 1.0, MB.SONGKET)
	# where the wrap is folded over at the front
	if grade_ < 2 and not (grade_ == 1 and woman):
		sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.3, [Vector2(0.012, -0.05), Vector2(0.004, -0.015), Vector2(0, 0.02), Vector2(0, 0.045)], 0.006, bot.darkened(0.2), 0.0042, 0.8)
	# the jacket, the tunic or the coat
	var low := 0.134   # where it ends
	if coat or (woman and grade_ >= 1):
		low = 0.084 if coat else (0.1 if grade_ == 1 else 0.074)
		var cl: Chars.Loft
		if woman:
			cl = Chars.Loft.new([[low, 0, 0.106 + (0.1 - low) * 0.1, 0.096 + (0.1 - low) * 0.1], [low + 0.03, 0, 0.103, 0.092], [0.15, 0.001, 0.096, 0.085], [0.178, 0.002, 0.088, 0.077], [0.21, 0.003, 0.08, 0.071], [0.25, 0.002, 0.076, 0.066], [0.283, 0, 0.066, 0.057], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
		else:
			cl = Chars.Loft.new([[0.084, 0, 0.11, 0.1], [0.11, 0, 0.108, 0.097], [0.15, 0.001, 0.099, 0.087], [0.178, 0.002, 0.093, 0.081], [0.21, 0.003, 0.085, 0.074], [0.25, 0.002, 0.088, 0.068], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
		cl.us = 2.0
		cl.skin(b, 13, 7, top, MB.CLOTH if silk else MB.COTTON)
		if silk:   # one line of gold thread above a band of the cloth's own darker weave
			Chars._belt(b, cl, low, low + 0.013, top.darkened(0.26), 0.004, MB.CLOTH)
			Chars._belt(b, cl, low + 0.013, low + 0.018, Chars.GOLD, 0.0045, MB.GOLD)
		else:
			Chars._belt(b, cl, low, low + 0.011, trim, 0.004, MB.COTTON)
		for sd: float in [-1.0, 1.0]:   # slit at the sides, to walk in
			cl.line(b, cl.uy(low + 0.02, Chars.FRONT + sd * PI * 0.5), Chars.FRONT + sd * PI * 0.5, [Vector2(0, -0.02), Vector2(0, 0.0), Vector2(0, 0.022)], 0.0055, top.darkened(0.36), 0.0044, 0.6)
		t = cl
	else:
		t.skin(b, 12, 6, top, Chars._tm)
		t.shell(b, 0.0, TAU, 0.0, t.uy(0.176), 0.012, 12, 1, top, Chars._tm, 0.006)
		Chars._belt(b, t, 0.134, 0.143, trim, 0.0195, tmat)
	# the neck: a narrow band, and the slit down to the breastbone, closed with one knot of thread
	t.shell(b, 0.0, TAU, t.uy(0.303 if silk else 0.299), t.uy(0.312), 0.007, 12, 1, trim, tmat)
	Chars._placket(b, t, 0.258, 0.302, top.darkened(0.42), 0.0075, trim, 0 if grade_ == 0 else 1)
	if grade_ == 1:
		_flowers(b, t, top.lerp(Chars.JASMINE, 0.78), top.darkened(0.45), 0.2, 0.262)
		if woman:
			_flowers(b, t, top.lerp(Chars.JASMINE, 0.78), top.darkened(0.45), 0.124, 0.165)
	elif silk:   # the figure of the silk, in its own colour
		_flowers(b, t, top.lightened(0.24), top.darkened(0.3), 0.2, 0.262)
		_flowers(b, t, top.lightened(0.24), top.darkened(0.3), low + 0.034, 0.165)
	if woman:
		if grade_ == 1:   # the cloth over the left shoulder, broad, an end down the front and one behind
			Chars._ribbon(b, t, [Vector2(0.15, Chars.FRONT + 0.7), Vector2(0.23, Chars.FRONT + 0.7), Vector2(0.284, Chars.FRONT + 0.84), Vector2(0.305, 0.0), Vector2(0.28, 0.82), Vector2(0.215, 1.02)], 0.07, cloth, 0.0125, MB.CLOTH, cloth.lightened(0.45), 0.14)
			Chars._tail(b, Anim.B.SOFT_B, [Vector3(0.062, 0.218, -0.064), Vector3(0.068, 0.17, -0.09), Vector3(0.064, 0.118, -0.094)], [0.022, 0.03, 0.026], [cloth, cloth, cloth.lightened(0.45)], MB.CLOTH, 5)
		elif grade_ == 2:   # the fine scarf over both shoulders, its ends down the front; a thread of gold at each end
			for s: float in [-1.0, 1.0]:
				Chars._ribbon(b, t, [Vector2(0.288, Chars.FRONT + s * 2.3), Vector2(0.304, Chars.FRONT + s * 1.5), Vector2(0.28, Chars.FRONT + s * 0.95), Vector2(0.23, Chars.FRONT + s * 0.8), Vector2(0.158, Chars.FRONT + s * 0.78)], 0.038, cloth, 0.0125, MB.CLOTH, cloth.lightened(0.4), 0.14)
				Chars._ribbon(b, t, [Vector2(0.158, Chars.FRONT + s * 0.78), Vector2(0.151, Chars.FRONT + s * 0.78)], 0.038, Chars.GOLD, 0.0128, MB.GOLD)
			Chars._ball(b, 0.011, 0, 0.292, 0.047, Chars.GOLD, MB.GOLD, Vector3(1.2, 1, 0.6), 6, 3)   # the pin that holds it
	else:
		if grade_ >= 1:
			Chars._belt(b, t, 0.15 if not coat else 0.168, 0.176 if not coat else 0.198, cloth, 0.0135 if not coat else 0.012, MB.CLOTH)
			_sash_ends(b, -0.062, cloth, Chars.GOLD if silk else cloth.darkened(0.2), MB.COTTON, 0.08 if not coat else 0.07)
		else:   # a narrow sash
			Chars._belt(b, t, 0.151, 0.169, _trim, 0.0205, MB.COTTON)
			_sash_ends(b, -0.05, _trim, _trim.lightened(0.3), MB.COTTON, 0.06)
		if coat:
			Chars._sheathed_keris(b, false)

## The short crossed jacket and trousers of a Chinese man who works with his hands: undyed, a rope round the waist.
static func _cina_jacket(b: MB, top: Color, bot: Color, cloth: Color) -> void:
	var t := _torso(false)
	Chars.Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot, Chars._bm)
	t.skin(b, 12, 6, top, Chars._tm)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.175), 0.015, 12, 1, top, Chars._tm, 0.007)
	Chars._belt(b, t, 0.134, 0.142, top.darkened(0.16), 0.0235, Chars._tm)
	Chars._crosscollar(b, t, _trim, UNDYED)
	for k in 2:   # the rope, twice round
		b.torus(0.094 - 0.001 * k, 0.0062, 0, 0.162 + 0.0105 * k, 0.001, UNDYED.darkened(0.3 - 0.08 * k), MB.ROPE, 12, 4)
	Chars._ball(b, 0.0125, 0.05, 0.166, 0.08, cloth, Chars._cm, Vector3.ONE, 5, 3)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.05, 0.164, 0.082), Vector3(0.058, 0.132, 0.1), Vector3(0.056, 0.104, 0.1)], [0.006, 0.0075, 0.011], cloth, Chars._cm, 4)

## The long crossed gown: dark and pleated for a man in trade, of silk with a sash for a rich one.
static func _cina_gown(b: MB, grade_: int, top: Color, bot: Color, cloth: Color) -> void:
	var silk := grade_ == 2
	var t := _gown_loft()
	t.us = 2.0
	t.skin(b, 14, 8, top, MB.CLOTH if silk else MB.COTTON)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.044), 0.006, 16, 1, top.darkened(0.4) if not silk else top.lerp(cloth, 0.7), MB.COTTON if not silk else MB.CLOTH)
	if silk:   # figured silk: roundels in its own colour, and one thread of gold above the hem band
		t.shell(b, 0.0, TAU, t.uy(0.044), t.uy(0.0495), 0.0064, 16, 1, Chars.GOLD, MB.GOLD)
		for r in 3:
			for k in 6:
				var a := Chars.FRONT + (k - 2.5 + 0.5 * (r % 2)) * 1.04
				var y := [0.085, 0.125, 0.235][r] as float
				if r == 2 and absf(wrapf(a - Chars.FRONT, -PI, PI)) < 0.6:
					continue   # (the crossed collar)
				t.dot(b, t.uy(y, a), a, 0.0125, 0.0125, top.lightened(0.2), 0.0052, 6)
				t.dot(b, t.uy(y, a), a, 0.0062, 0.0062, top.darkened(0.25), 0.0062, 5)
	Chars._pleats(b, t, 0.05, 0.146, 9, top.darkened(0.3) if not silk else top.darkened(0.22), 0.0075)
	Chars._crosscollar(b, t, bot if not silk else cloth, bot, 0.185)
	if silk:
		Chars._belt(b, t, 0.158, 0.186, cloth, 0.013, MB.CLOTH)
		Chars._belt(b, t, 0.1695, 0.1745, Chars.GOLD, 0.0152, MB.GOLD)
		_sash_ends(b, 0.03, cloth, cloth.lightened(0.4), MB.SILK, 0.1)
		b.torus(0.011, 0.0045, -0.04, 0.136, 0.108, Color(0.45, 0.82, 0.62), MB.GLAZE, 8, 4, Vector3(PI * 0.5, 0, 0))   # a ring of jade on a cord
		b.tube(PackedVector3Array([Vector3(-0.04, 0.162, 0.1), Vector3(-0.04, 0.147, 0.108)]), 0.0028, cloth.darkened(0.3), Chars._cm, 3)
	else:
		Chars._belt(b, t, 0.16, 0.174, cloth, 0.0125, MB.CLOTH)
		for s: float in [-1.0, 1.0]:   # the cord that ties it
			Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.0, 0.166, 0.099), Vector3(s * 0.011, 0.128, 0.114), Vector3(s * 0.014, 0.092, 0.116)], [0.0055, 0.0055, 0.009], cloth, Chars._cm, 4)

## Jacket and long skirt of a Chinese woman: plain, dyed and pleated, or silk with a woven hem.
static func _aoqun(b: MB, grade_: int, top: Color, bot: Color, cloth: Color) -> void:
	var silk := grade_ == 2
	var t := _torso(true)
	var sl := Chars._skirt(b, bot, MB.CLOTH if silk else MB.COTTON, 0.028, 0.106)
	Chars._belt(b, sl, 0.031, 0.043 if grade_ > 0 else 0.038, bot.lightened(0.42) if not silk else bot.lerp(cloth, 0.75), 0.004, MB.CLOTH if silk else MB.COTTON)
	if silk:   # one thread of gold above the woven hem
		Chars._belt(b, sl, 0.043, 0.048, Chars.GOLD, 0.0045, MB.GOLD)
	Chars._pleats(b, sl, 0.046, 0.155, [5, 9, 9][grade_], bot.darkened(0.2), 0.006 if grade_ == 0 else 0.008)
	if silk:   # blossoms woven above the hem
		for k in 5:
			var a := Chars.FRONT + (k - 2) * 0.55
			sl.dot(b, sl.uy(0.064, a), a, 0.011, 0.011, cloth, 0.005, 5)
			sl.dot(b, sl.uy(0.064, a), a, 0.005, 0.005, Chars.GOLD, 0.0065, 4, MB.GOLD)
	t.skin(b, 12, 6, top, MB.CLOTH if silk else MB.COTTON)
	if silk:   # figured silk: small roundels in its own colour
		for k in 5:
			var a := Chars.FRONT + PI + (k - 2) * 0.62
			t.dot(b, t.uy(0.235, a), a, 0.0105, 0.0105, top.lightened(0.22), 0.0052, 6)
			t.dot(b, t.uy(0.235, a), a, 0.005, 0.005, top.darkened(0.25), 0.0062, 5)
	var edge := _trim if grade_ == 0 else (cloth if not silk else top.lerp(cloth, 0.72))
	Chars._crosscollar(b, t, edge, UNDYED, 0.17)
	Chars._belt(b, t, 0.144, 0.17, _trim if grade_ == 0 else bot.lightened(0.12), 0.012, MB.CLOTH)
	if grade_ > 0:
		Chars._belt(b, t, 0.154, 0.16 if not silk else 0.159, cloth if not silk else Chars.GOLD, 0.0145, MB.COTTON if not silk else MB.GOLD)
	for s: float in [-1.0, 1.0]:   # the ribbons of the waistband
		Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.012, 0.158, 0.092), Vector3(0.014 + s * 0.012, 0.118, 0.11), Vector3(0.014 + s * 0.016, 0.075, 0.11)], [0.006, 0.0095, 0.009], _trim if grade_ == 0 else (cloth if not silk else top), MB.SILK if silk else MB.COTTON, 4)

# ---------- Indian ----------

const WHITE := Color(0.975, 0.955, 0.9)   # washed cotton

## An Indian man as the Coromandel traders went: bare above the waist, a white cotton cloth below, gathered and
## tucked in front. With means, the cloth has a woven border and a dyed cloth lies over the shoulder.
static func _veshti_body(b: MB, grade_: int, top: Color, bot: Color, skin: Color) -> void:
	var t := _torso(false)
	var hem := 0.054 if grade_ == 0 else 0.042   # (a poor man's cloth is the shorter)
	var sl := Chars._skirt(b, bot, Chars._bm, hem - 0.004, 0.097)
	Chars._pleats(b, sl, hem + 0.008, 0.15, 5, bot.darkened(0.17), 0.0065)
	if grade_ == 0:
		Chars._belt(b, sl, hem, hem + 0.01, _trim, 0.004, Chars._bm)
	else:   # the border, and the same border up the free edge of the cloth in front
		Chars._belt(b, sl, hem, hem + 0.016, top, 0.004, Chars._tm)
		Chars._belt(b, sl, hem + 0.02, hem + 0.0245, top.lightened(0.3), 0.004, Chars._tm)
		Chars._ribbon(b, sl, [Vector2(hem + 0.004, Chars.FRONT + 0.56), Vector2(0.095, Chars.FRONT + 0.47), Vector2(0.152, Chars.FRONT + 0.34)], 0.015, top, 0.006, Chars._tm)
	t.skin(b, 12, 6, skin, MB.SKIN)
	Chars._belt(b, t, 0.143, 0.172, bot, 0.012, Chars._bm)   # rolled over at the waist
	Chars._ball(b, 0.017, -0.034, 0.168, 0.088, bot.darkened(0.06), Chars._bm, Vector3(1.35, 0.75, 0.7), 6, 3)   # the end tucked in
	if grade_ == 0:
		return
	# the cloth over the left shoulder: folded lengthwise, an end before and an end behind
	Chars._ribbon(b, t, [Vector2(0.166, PI * 0.5 - 0.5), Vector2(0.27, PI * 0.5 - 0.86), Vector2(0.3065, 0.0), Vector2(0.272, Chars.FRONT + 0.76), Vector2(0.205, Chars.FRONT + 0.66), Vector2(0.15, Chars.FRONT + 0.6)], 0.052, top, 0.0135, Chars._tm, top.lerp(WHITE, 0.7), 0.15)

## The long white robe of a merchant from Gujarat or the Coromandel coast, of muslin so fine that it falls in many
## small folds; a sash of patterned cloth, and a length of the same over the shoulder.
static func _jubah_body(b: MB, top: Color, cloth: Color) -> void:
	var t := _gown_loft()
	t.skin(b, 14, 8, top, Chars._tm)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.04), 0.0055, 16, 1, cloth.lerp(top, 0.12), MB.CLOTH)
	t.shell(b, 0.0, TAU, t.uy(0.042), t.uy(0.0465), 0.0065, 16, 1, Chars.GOLD, MB.GOLD)   # (one thread of gold: no more)
	Chars._pleats(b, t, 0.052, 0.146, 9, top.darkened(0.13), 0.006)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, cloth, Chars._cm)
	Chars._placket(b, t, 0.205, 0.3, cloth, 0.011, Chars.GOLD, 0)
	t.dot(b, t.uy(0.29, Chars.FRONT), Chars.FRONT, 0.007, 0.007, Chars.GOLD, 0.0085, 6, MB.GOLD, 0.003)   # the one button at the throat
	Chars._belt(b, t, 0.155, 0.188, cloth, 0.013, MB.CLOTH)
	_sash_ends(b, 0.04, cloth, cloth.lerp(WHITE, 0.6), MB.CLOTH, 0.095)
	Chars._ribbon(b, t, [Vector2(0.19, PI * 0.5 - 0.42), Vector2(0.275, PI * 0.5 - 0.84), Vector2(0.3065, 0.0), Vector2(0.274, Chars.FRONT + 0.78), Vector2(0.22, Chars.FRONT + 0.7), Vector2(0.192, Chars.FRONT + 0.66)], 0.046, cloth, 0.0145, MB.CLOTH, cloth.lerp(WHITE, 0.65), 0.14)

## An Indian woman: one length of cloth and nothing sewn. Wound round the hips with its folds in front, taken across
## the breast and over the left shoulder, the end falling behind. Plain cotton; dyed, with a border of another
## colour; or silk with small woven sprigs and a narrow gold line.
static func _drape_body(b: MB, grade_: int, tone: int, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(true)
	var silk := grade_ == 2
	var edge := _trim if grade_ == 0 else cloth
	var sl := Chars._skirt(b, bot, Chars._bm)
	match grade_:
		0:
			Chars._belt(b, sl, 0.033, 0.045, edge, 0.004, MB.COTTON)
		1:
			Chars._belt(b, sl, 0.033, 0.054, edge, 0.004, MB.COTTON)
			Chars._belt(b, sl, 0.057, 0.061, edge.lightened(0.35), 0.004, MB.COTTON)
		_:
			Chars._belt(b, sl, 0.033, 0.056, edge, 0.004, MB.CLOTH)
			Chars._belt(b, sl, 0.058, 0.062, Chars.GOLD, 0.0045, MB.GOLD)
			for k in 9:   # sprigs woven into the silk, row above row
				var a := Chars.FRONT + (k - 4) * 0.4
				sl.dot(b, sl.uy(0.082 + 0.034 * (k % 2), a), a + 0.1, 0.0065, 0.0085, top, 0.0048, 4)
				sl.dot(b, sl.uy(0.122 + 0.016 * (k % 2), a), a - 0.1, 0.0055, 0.0075, cloth.lightened(0.3), 0.0048, 4)
	Chars._pleats(b, sl, 0.064 if grade_ > 0 else 0.044, 0.155, 5, bot.darkened(0.24), 0.007)
	t.skin(b, 12, 6, skin, MB.SKIN)
	# across the breast, higher towards the left shoulder
	var up := func(a: float) -> float: return t.uy(lerpf(0.258, 0.3, pow(0.5 + 0.5 * cos(a - 0.2), 1.6)), a)
	t.shell(b, 0.0, TAU, t.uy(0.134), up, 0.0085, 16, 3, bot, Chars._bm)
	t.shell(b, 0.0, TAU, func(a: float) -> float: return float(up.call(a)) - 0.055, up, 0.0105, 16, 1, edge, MB.CLOTH if silk else MB.COTTON)
	Chars._belt(b, t, 0.142, 0.166, bot.darkened(0.07), 0.0115, Chars._bm)
	# the end of the cloth: up over the shoulder, its border to the outside, and down the back
	Chars._ribbon(b, t, [Vector2(0.15, Chars.FRONT - 1.35), Vector2(0.18, Chars.FRONT - 0.6), Vector2(0.225, Chars.FRONT + 0.05), Vector2(0.27, Chars.FRONT + 0.62), Vector2(0.303, 0.0), Vector2(0.27, 0.75), Vector2(0.2, 1.05), Vector2(0.14, 1.15)], 0.066, bot, 0.0125, Chars._bm, edge, 0.24 if grade_ > 0 else 0.1)
	Chars._tail(b, Anim.B.SOFT_B, [Vector3(0.05, 0.15, -0.09), Vector3(0.055, 0.1, -0.122), Vector3(0.05, 0.052, -0.125)], [0.026, 0.034, 0.03], [bot, bot, edge], Chars._bm, 6)
	if silk:
		Chars._beads(b, t, 0.306, 0.036, [Chars.GOLD], 11, 0.007, 0.0115, MB.GOLD)
	elif grade_ == 1:   # a string of glass beads
		Chars._beads(b, t, 0.306, 0.03, [[Color("2f6a8a"), WHITE], [Color("c8503c"), WHITE], [Color("d8a23c"), Color("7a2c44")]][tone % 3], 11, 0.0065, 0.0115)

# ---------- Kadazan-Dusun ----------

const ROTAN_RED := Color(0.67, 0.2, 0.15)    # rattan dyed red
const ROTAN_INK := Color(0.14, 0.12, 0.13)   # ...and black

## Coils of split rattan round the hips, red and black by turns (and one of brass among them for the well-off).
static func _coils(b: MB, n: int, y: float, r: float, brass := -1) -> void:
	for k in n:
		var col := ROTAN_RED if k % 2 == 0 else ROTAN_INK
		b.torus(r - 0.0012 * k, 0.0064, 0, y + 0.0112 * k, 0.001, Chars.BRASS if k == brass else col, MB.GOLD if k == brass else MB.ROPE, 12, 4)

## Kadazan-Dusun dress as far back as it can honestly be drawn: a wrap to the knee and a chest cloth, of beaten
## bark cloth, or of cotton dyed near black with indigo, with coils of rattan round the hips. Fine cloth has a red
## hem, and beads and a few brass rings go with it. No velvet, braid, coins or hat of later times.
static func _kd_body(b: MB, grade_: int, woman: bool, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(woman)
	var hem := (0.05 if woman else 0.066) - (0.014 if grade_ == 2 else 0.0)   # (the more cloth, the richer)
	var sl := Chars._skirt(b, bot, Chars._bm, hem - 0.004, 0.096 if woman else 0.094)
	var seam := bot.darkened(0.26) if grade_ == 0 else bot.lightened(0.22)
	match grade_:
		0:   # bark cloth: beaten soft, never even, the edge left raw
			for k in 9:
				var a := TAU * k / 9.0 + 0.3
				sl.line(b, sl.uy(0.1, a), a, [Vector2(0.004, -0.04 + 0.008 * (k % 3)), Vector2(0, 0.0), Vector2(-0.003, 0.036)], 0.013 + 0.004 * (k % 2), bot.darkened(0.1) if k % 2 == 0 else bot.lightened(0.1), 0.0036, 0.25)
			Chars._belt(b, sl, hem, hem + 0.005, bot.darkened(0.24), 0.004, Chars._bm)
			Chars._belt(b, sl, hem + 0.009, hem + 0.018, _trim, 0.0045, Chars._bm)
		1:
			Chars._belt(b, sl, hem, hem + 0.011, bot.lightened(0.24), 0.004, Chars._bm)
		_:
			_bands(b, sl, [[hem, 0.009, ROTAN_RED], [hem + 0.012, 0.0035, WHITE], [hem + 0.0185, 0.012, bot.lightened(0.26)], [hem + 0.0335, 0.0035, WHITE]])
	# where the wrap closes, to the wearer's right
	sl.line(b, sl.uy(0.105, Chars.FRONT), Chars.FRONT - 0.36, [Vector2(-0.012, -0.04), Vector2(-0.004, -0.012), Vector2(0, 0.014), Vector2(0, 0.04)], 0.0065, seam, 0.0042, 0.8)
	if woman or grade_ == 0:
		t.skin(b, 12, 6, skin, MB.SKIN)
	if woman:   # the chest cloth: wound flat round the breast, the shoulders free
		var up := func(a: float) -> float: return t.uy(0.264 + 0.01 * Chars._facing(a), a)
		t.shell(b, 0.0, TAU, t.uy(0.134), up, 0.009, 16, 3, top, Chars._tm)
		t.shell(b, 0.0, TAU, func(a: float) -> float: return float(up.call(a)) - 0.03, up, 0.011, 16, 1, ROTAN_RED if grade_ == 2 else _trim if grade_ == 0 else top.lightened(0.24), (MB.ROPE if grade_ == 2 else Chars._tm))
	elif grade_ == 0:   # a vest of the same bark cloth, open in front
		t.shell(b, Chars.FRONT + 0.42, Chars.FRONT + TAU - 0.42, t.uy(0.146), t.uy(0.3), 0.0105, 14, 4, top, Chars._tm)
		for s: float in [-1.0, 1.0]:
			Chars._ribbon(b, t, [Vector2(0.148, Chars.FRONT + s * 0.44), Vector2(0.22, Chars.FRONT + s * 0.44), Vector2(0.298, Chars.FRONT + s * 0.6)], 0.011, _trim, 0.0118, Chars._tm)
	else:   # the chest cloth of a man: a close sleeveless jacket, slit at the throat
		t.skin(b, 12, 6, top, Chars._tm)
		t.shell(b, 0.0, TAU, 0.0, t.uy(0.174), 0.012, 12, 1, top, Chars._tm, 0.005)
		t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, ROTAN_RED if grade_ == 2 else top.lightened(0.24), (MB.ROPE if grade_ == 2 else Chars._tm))
		t.dot(b, t.uy(0.288, Chars.FRONT), Chars.FRONT, 0.014, 0.022, skin, 0.0046, 6, MB.SKIN)
		Chars._belt(b, t, 0.134, 0.142, ROTAN_RED if grade_ == 2 else top.lightened(0.24), 0.0185, (MB.ROPE if grade_ == 2 else Chars._tm))
	if grade_ == 0:   # a cord of twisted fibre
		for k in 2:
			b.torus(0.093 - 0.001 * k, 0.0056, 0, 0.156 + 0.0098 * k, 0.001, cloth.lightened(0.1 * k), MB.ROPE, 12, 4)
		Chars._ball(b, 0.0115, 0.04, 0.16, 0.086, cloth, Chars._cm, Vector3.ONE, 5, 3)
		Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.04, 0.158, 0.088), Vector3(0.046, 0.128, 0.1), Vector3(0.044, 0.104, 0.1)], [0.005, 0.0065, 0.009], cloth, Chars._cm, 4)
	else:
		_coils(b, 4 if woman else 3, 0.142 if woman else 0.15, 0.098 if woman else 0.0965, (1 if woman else 2) if grade_ == 2 else -1)
	if grade_ == 2:
		if not woman:   # a length of red trade cloth across the breast from the left shoulder, its ends tucked in at the hip
			var red := ROTAN_RED.darkened(0.06)
			for side: float in [1.0, -1.0]:   # before and behind
				var f := Chars.FRONT if side > 0.0 else Chars.FRONT + PI
				Chars._ribbon(b, t, [Vector2(0.304, f + side * 0.62), Vector2(0.262, f + side * 0.3), Vector2(0.214, f - side * 0.12), Vector2(0.168, f - side * 0.62)], 0.042, red, 0.0142, MB.COTTON, WHITE, 0.14)
			Chars._ribbon(b, t, [Vector2(0.3, Chars.FRONT + 0.62), Vector2(0.31, 0.0), Vector2(0.3, Chars.FRONT + PI - 0.62)], 0.042, red, 0.0142, MB.COTTON)
			_sash_ends(b, -0.058, red, WHITE, MB.COTTON, 0.07)
		var cols := [ROTAN_RED, WHITE, Color("2a4a6e"), WHITE]
		Chars._beads(b, t, 0.305, 0.034, cols, 11, 0.0078, 0.0115 if woman else 0.007)
		if woman:
			Chars._beads(b, t, 0.3, 0.072, [WHITE, ROTAN_RED, WHITE, Color("d8a23c")], 13, 0.0072, 0.0125)

# ---------- Iban ----------

## The working knife every man carries at his hip, in a wooden sheath bound with rattan.
static func _hip_knife(b: MB) -> void:
	Chars._turn(b, Vector3(-0.098, 0.15, 0.015), Vector3(0.75, 0, 0.12))
	Chars._limb(b, [Vector3(0, -0.12, 0), Vector3(0, -0.06, 0), Vector3(0, 0.02, 0)], [0.008, 0.012, 0.012], Chars.TIMBER.lightened(0.05), MB.WOOD, 5)
	for k in 2:
		b.torus(0.013, 0.0045, 0, -0.08 + 0.058 * k, 0, Chars.CANE, MB.ROPE, 6, 3)
	Chars._limb(b, [Vector3(0, 0.024, 0), Vector3(0, 0.052, 0), Vector3(0, 0.066, 0.014)], [0.009, 0.0095, 0.013], Chars.TIMBER.darkened(0.2), MB.WOOD, 5)
	b.reset()

## Bands woven across a cloth all the way round: [height, breadth, colour] each.
static func _bands(b: MB, l: Chars.Loft, rows: Array, off := 0.0042, a0 := 0.0, a1 := TAU) -> void:
	for r: Array in rows:
		l.shell(b, a0, a1, l.uy(float(r[0])), l.uy(float(r[0]) + float(r[1])), off, 14, 1, r[2], MB.COTTON)

## A row of small lozenges, the plainest figure a weaver ties into the thread (no pattern with a meaning).
static func _lozenges(b: MB, l: Chars.Loft, y: float, n: int, col: Color, a0 := 0.0, a1 := TAU, r := 0.0085, off := 0.0052) -> void:
	for k in n:
		var a := lerpf(a0, a1, (k + 0.5) / n)
		l.dot(b, l.uy(y, a), a, r, r * 1.15, col, off, 4)

## An Iban man in what is safe to draw for so early a time: the loincloth, wound round the hips with an end hanging
## before and behind: of bark cloth; of dyed cotton with banded ends under a short open jacket; or with long ends and
## a jacket woven in bands, strings of beads and armlets of shell. No war coat, no shield, no pattern of the pua.
static func _ib_man(b: MB, grade_: int, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(false)
	var pale := Color(0.93, 0.88, 0.74)
	Chars.Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot, Chars._bm)
	t.skin(b, 12, 6, skin, MB.SKIN)
	Chars._belt(b, t, 0.133, 0.171, bot, 0.012, Chars._bm)
	if grade_ > 0:
		Chars._belt(b, t, 0.163, 0.1715, cloth if grade_ == 1 else pale, 0.0135, (Chars._cm if grade_ == 1 else MB.COTTON))
	for q in 2:   # the ends, before and behind
		var z := 1.0 if q == 0 else -1.0
		var lo: float = [0.074, 0.054, 0.04][grade_] if q == 0 else [0.092, 0.08, 0.07][grade_]
		var endc: Color = [_trim, cloth, pale][grade_]
		var mid: Color = bot if grade_ < 2 else cloth
		Chars._tail(b, Anim.B.SOFT_F, [Vector3(0, 0.158, z * 0.088), Vector3(0, 0.115, z * 0.108), Vector3(0, lo + 0.036, z * 0.107), Vector3(0, lo + 0.035, z * 0.107), Vector3(0, lo + 0.019, z * 0.106), Vector3(0, lo + 0.018, z * 0.106), Vector3(0, lo, z * 0.104)],
			[0.022, 0.029, 0.031, 0.031, 0.031, 0.031, 0.03], [bot, bot, bot, mid, mid, endc, endc], MB.COTTON, 4)
	_hip_knife(b)
	if grade_ == 0:
		return
	# the jacket: short, sleeveless, open in front
	var a0 := Chars.FRONT + 0.38
	var a1 := Chars.FRONT + TAU - 0.38
	t.shell(b, a0, a1, t.uy(0.15), t.uy(0.3), 0.011, 14, 4, top, Chars._tm)
	if grade_ == 1:
		_bands(b, t, [[0.153, 0.008, cloth], [0.165, 0.0035, bot.lerp(cloth, 0.3)]], 0.0125, a0, a1)
	else:
		_bands(b, t, [[0.153, 0.007, pale], [0.163, 0.01, cloth], [0.176, 0.004, pale], [0.224, 0.004, pale], [0.2445, 0.004, pale]], 0.0125, a0, a1)
		_lozenges(b, t, 0.236, 11, pale, a0 + 0.1, a1 - 0.1, 0.0068, 0.0132)
		_lozenges(b, t, 0.2, 9, cloth, a0 + 0.12, a1 - 0.12, 0.0085, 0.0132)
	for s: float in [-1.0, 1.0]:
		Chars._ribbon(b, t, [Vector2(0.152, Chars.FRONT + s * 0.4), Vector2(0.22, Chars.FRONT + s * 0.4), Vector2(0.298, Chars.FRONT + s * 0.56)], 0.0095, cloth if grade_ == 1 else pale, 0.0128, (Chars._cm if grade_ == 1 else MB.COTTON))
	if grade_ == 2:
		Chars._beads(b, t, 0.306, 0.028, [ROTAN_RED, WHITE, Color("26364e")], 11, 0.008, 0.008)
		Chars._beads(b, t, 0.302, 0.064, [Chars.JASMINE], 12, 0.0085, 0.008)   # discs of shell

## An Iban woman: a short skirt to the knee and a cloth round the breast, plain; a skirt woven in stripes under a
## short sleeveless jacket; or both woven in bands with rows of small lozenges, bead strings and a belt of shell
## discs. No corset of brass rings and no silver, which are later.
static func _ib_woman(b: MB, grade_: int, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(true)
	var pale := Color(0.93, 0.88, 0.74)
	var hem := 0.066
	var sl := Chars._skirt(b, bot, Chars._bm, hem - 0.004, 0.093)
	match grade_:
		0:
			Chars._belt(b, sl, hem, hem + 0.012, _trim, 0.004, Chars._bm)
			sl.line(b, sl.uy(0.105, Chars.FRONT), Chars.FRONT - 0.36, [Vector2(-0.01, -0.03), Vector2(-0.003, -0.01), Vector2(0, 0.012), Vector2(0, 0.036)], 0.0065, bot.darkened(0.24), 0.0042, 0.8)
		1:
			_bands(b, sl, [[hem, 0.009, cloth], [hem + 0.013, 0.004, pale], [hem + 0.03, 0.012, top], [hem + 0.046, 0.004, pale], [hem + 0.062, 0.009, cloth]])
		_:
			_bands(b, sl, [[hem, 0.006, pale], [hem + 0.009, 0.011, cloth], [hem + 0.023, 0.004, pale], [hem + 0.047, 0.004, pale], [hem + 0.054, 0.011, top], [hem + 0.068, 0.004, pale]])
			_lozenges(b, sl, hem + 0.036, 12, pale)
	if grade_ == 0:   # the chest cloth
		t.skin(b, 12, 6, skin, MB.SKIN)
		var up := func(a: float) -> float: return t.uy(0.264 + 0.01 * Chars._facing(a), a)
		t.shell(b, 0.0, TAU, t.uy(0.134), up, 0.009, 16, 3, top, Chars._tm)
		t.shell(b, 0.0, TAU, func(a: float) -> float: return float(up.call(a)) - 0.026, up, 0.011, 16, 1, _trim, Chars._tm)
		for k in 2:
			b.torus(0.094 - 0.001 * k, 0.0056, 0, 0.152 + 0.0098 * k, 0.001, cloth.darkened(0.12 * k), MB.ROPE, 12, 4)
		return
	# the jacket: short and close, without sleeves, slit at the throat
	t.skin(b, 12, 6, top, Chars._tm)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.172), 0.012, 12, 1, top, Chars._tm, 0.005)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, cloth if grade_ == 1 else pale, (Chars._cm if grade_ == 1 else MB.COTTON))
	t.dot(b, t.uy(0.288, Chars.FRONT), Chars.FRONT, 0.014, 0.022, skin, 0.0046, 6, MB.SKIN)
	if grade_ == 1:
		_bands(b, t, [[0.134, 0.009, cloth], [0.147, 0.0035, pale]], 0.0185)
		for k in 2:   # rings of rattan at the waist
			b.torus(0.094, 0.006, 0, 0.162 + 0.011 * k, 0.001, ROTAN_INK if k == 0 else ROTAN_RED, MB.ROPE, 12, 4)
	else:
		_bands(b, t, [[0.134, 0.007, pale], [0.144, 0.009, cloth]], 0.0185)
		_bands(b, t, [[0.222, 0.0045, pale], [0.234, 0.0045, cloth]], 0.0052)
		Chars._belt(b, t, 0.158, 0.174, cloth, 0.012, Chars._cm)
		for k in 10:   # the belt of shell discs
			var a := Chars.FRONT + (k - 4.5) * 0.33
			t.dot(b, t.uy(0.166, a), a, 0.0098, 0.0098, Chars.JASMINE, 0.0145, 6, MB.COL, 0.003)
		Chars._beads(b, t, 0.304, 0.05, [ROTAN_RED, WHITE, Color("d8a23c"), WHITE], 13, 0.0078, 0.0085)

## A woman dressed for a trade: the kain hitched to the knee and tucked in, a short jacket, and the gear of the
## job where the men carry theirs.
static func _work_body(b: MB, trade: String, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(true)
	var hunt := trade == "hunter"
	var low := 0.05 if hunt else 0.066   # (the huntress keeps her kain to the calf: by its line she is known from far off)
	var sl := Chars._skirt(b, bot, MB.CLOTH, low, 0.101 if hunt else 0.094)
	Chars._belt(b, sl, low + 0.003, low + (0.017 if hunt else 0.013), bot.lightened(0.32 if not hunt else 0.42), 0.004, Chars._bm)
	# the end of the cloth drawn across and tucked in at the hip
	sl.line(b, sl.uy(0.115 if not hunt else 0.1, Chars.FRONT), Chars.FRONT + 0.34, [Vector2(0.02, -0.036), Vector2(0.006, -0.012), Vector2(0, 0.012), Vector2(-0.004, 0.034)], 0.03, bot.lightened(0.16), 0.0046, 0.9, MB.CLOTH)
	t.skin(b, 12, 6, top, Chars._tm)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.174), 0.012, 12, 1, top, Chars._tm, 0.006)
	Chars._belt(b, t, 0.134, 0.142, top.lightened(0.3) if trade != "miner" else top.lerp(Color(0.62, 0.5, 0.38), 0.6), 0.0195, Chars._tm)   # (clay on the hem at the mine)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, top.lightened(0.35), Chars._tm)
	Chars._placket(b, t, 0.2, 0.3, top.lightened(0.35), 0.013, top.darkened(0.35), 2)
	t.dot(b, t.uy(0.292, Chars.FRONT), Chars.FRONT, 0.014, 0.017, skin, 0.0062, 6, MB.SKIN)
	match trade:
		"fisher":   # a cloth belt, and the creel on its cord
			Chars._belt(b, t, 0.146, 0.17, cloth, 0.0125, MB.CLOTH)
			Chars._ball(b, 0.0135, 0.06, 0.158, 0.082, cloth.darkened(0.12), Chars._cm, Vector3(1.2, 0.9, 0.7), 5, 3)
			b.tube(PackedVector3Array([Vector3(0.062, 0.288, 0.03), Vector3(0.0, 0.243, 0.079), Vector3(-0.092, 0.182, 0.05)]), 0.0055, Chars.TIMBER, MB.LEATHER, 4, -1.0, 0.2, false)
			var v0 := b.solid.v.size()
			b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.046, 0.02), Vector2(0.044, 0.05), Vector2(0.03, 0.07), Vector2(0.036, 0.08)]), -0.097, 0.108, -0.05, Chars.CANE, MB.WEAVE, 9)
			Chars._fine(b, v0, 2.4)
			Chars._limb(b, [Vector3(-0.097, 0.178, -0.05), Vector3(-0.102, 0.208, -0.057), Vector3(-0.112, 0.225, -0.065)], [0.013, 0.007, 0.018], Color(0.62, 0.74, 0.82), MB.GLAZE, 5)
		"hunter":   # a hide belt, the baldric and the quiver as the men have them; the pelt not on the shoulders but
			# round the hips over the kain, knotted before the left hip, and a few teeth on a cord at the throat
			Chars._belt(b, t, 0.146, 0.168, Chars.TIMBER.darkened(0.2), 0.0125, MB.LEATHER)
			Chars._ball(b, 0.012, 0, 0.157, 0.096, Chars.STEEL, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			var pelt := Color(0.66, 0.42, 0.22)
			var a0 := Chars.FRONT - 2.5
			var a1 := Chars.FRONT + 0.62
			var ragged := func(a: float) -> float: return sl.uy(0.088 + 0.013 * sin(a * 5.0) + 0.03 * smoothstep(0.1, 0.62, a - Chars.FRONT), a)
			sl.shell(b, a0, a1, ragged, sl.uy(0.15), 0.0085, 14, 2, pelt, MB.FUR, 0.005)
			sl.shell(b, a0, a1, ragged, func(a: float) -> float: return float(ragged.call(a)) + 0.07, 0.0092, 14, 1, Color(0.93, 0.84, 0.66), MB.FUR, 0.005)   # the pale fur of its edge
			for k in 6:   # its spots
				var a := Chars.FRONT - 2.2 + k * 0.5
				sl.dot(b, sl.uy(0.126 + 0.011 * (k % 2), a), a, 0.0095, 0.0075, pelt.darkened(0.36), 0.0098, 5)
			var kp := Vector3(0.062, 0.146, 0.074)
			Chars._ball(b, 0.016, kp.x, kp.y, kp.z + 0.01, pelt.darkened(0.1), MB.FUR, Vector3(1.1, 0.9, 0.8), 6, 4)
			Chars._tail(b, Anim.B.SOFT_F, [kp + Vector3(0, 0, 0.012), kp + Vector3(0.012, -0.03, 0.024), kp + Vector3(0.016, -0.062, 0.026)], [0.008, 0.015, 0.011], [pelt, pelt, Color(0.93, 0.84, 0.66)], MB.FUR, 5)
			Chars._tail(b, Anim.B.SOFT_F, [kp + Vector3(0, 0, 0.012), kp + Vector3(-0.012, -0.026, 0.026), kp + Vector3(-0.018, -0.048, 0.03)], [0.008, 0.013, 0.009], [pelt.darkened(0.08), pelt.darkened(0.08), Color(0.93, 0.84, 0.66)], MB.FUR, 5)
			Chars._beads(b, t, 0.3, 0.03, [Color(0.96, 0.88, 0.7)], 5, 0.0078, 0.0085)
			b.tube(PackedVector3Array([Vector3(-0.07, 0.274, 0.054), Vector3(-0.04, 0.24, 0.086), Vector3(0.004, 0.204, 0.094), Vector3(0.078, 0.157, 0.056)]), 0.008, Chars.TIMBER.darkened(0.1), MB.LEATHER, 4, -1.0, 0.2, false)
			var iq := b.solid.v.size()
			Chars._turn(b, Vector3(0.04, 0.16, -0.1), Vector3(0, 0, 0.42))
			b.lathe(PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.028, 0.02), Vector2(0.028, 0.125), Vector2(0.032, 0.135)]), 0, 0, 0, Chars.CANE.darkened(0.15), MB.WEAVE, 7)
			for k in 3:
				b.cyl(0.007, 0.003, 0.05, (k - 1) * 0.014, 0.13, 0.004 * (k % 2), [Color(0.9, 0.25, 0.18), Color(0.97, 0.94, 0.86), Chars.GOLD][k], MB.COL, 4)
			b.reset()
			Chars._rigid(b, iq, Anim.B.CHEST)
		"miner":   # a tool belt with the ore pouch, and a cloth round the neck
			Chars._belt(b, t, 0.148, 0.168, Chars.TIMBER.darkened(0.25), 0.0145, MB.LEATHER)
			Chars._ball(b, 0.011, 0, 0.158, 0.098, Chars.SILVER, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			Chars._ball(b, 0.026, -0.094, 0.137, 0.03, Chars.CANE.darkened(0.1), MB.WEAVE, Vector3(0.8, 1.2, 1), 7, 4)
			Chars._ball(b, 0.015, -0.094, 0.161, 0.03, Chars.SILVER, MB.GOLD, Vector3(1, 0.6, 1), 5, 3)
			b.torus(0.056, 0.0125, 0, 0.298, 0.002, cloth, Chars._cm, 10, 4, Vector3(0.22, 0, 0))
			Chars._limb(b, [Vector3(-0.04, 0.29, 0.046), Vector3(-0.045, 0.252, 0.074), Vector3(-0.042, 0.21, 0.08)], [0.011, 0.017, 0.013], cloth, Chars._cm, 5)

## One arm of a set or of a woman's working dress (pivoted at the shoulder, as Chars._arm).
static func arm(a: MB, s: float, look_: Dictionary, grade_: int, top: Color, skin: Color, cloth := Color.WHITE, woman := false) -> void:
	var wrist := Vector3(s * 0.026, -0.108, 0.018)
	var elbow := Vector3(s * 0.022, -0.068, 0.002)
	match look_["body"]:
		"veshti":
			Chars._arm(a, s, {"cut": "vest"}, "cina", top, skin)        # bare
		"jubah":
			Chars._arm(a, s, {"cut": "robe"}, "", top, skin)            # long and loose
		"drape":   # bare arms; bangles of glass, or of gold
			Chars._arm(a, s, {"cut": "vest"}, "cina", top, skin)
			var rings: int = [0, 2, 3][grade_]
			for k in rings:
				var p := wrist.lerp(elbow, 0.02 + 0.2 * k)
				a.torus(0.0242 + 0.0006 * k, 0.0052, p.x, p.y, p.z, Chars.GOLD if grade_ == 2 else (cloth if k == 0 else top), MB.GOLD if grade_ == 2 else MB.GLAZE, 6, 3, Vector3(0.4, 0, 0))
		"kd":
			Chars._arm(a, s, {"cut": "vest"}, "cina", top, skin)
			if grade_ == 2 and woman:   # a few rings of brass
				for k in 2:
					var p := wrist.lerp(elbow, 0.04 + 0.26 * k)
					a.torus(0.0245 + 0.0008 * k, 0.0055, p.x, p.y, p.z, Chars.BRASS, MB.GOLD, 6, 3, Vector3(0.4, 0, 0))
			elif grade_ == 2:
				a.torus(0.0305, 0.0066, s * 0.0165, -0.05, 0, Chars.BRASS, MB.GOLD, 7, 3, Vector3(0, 0, s * 0.3))
			elif grade_ == 1:   # one of plaited rattan
				a.torus(0.0318, 0.0052, s * 0.0125, -0.026, 0, ROTAN_INK, MB.ROPE, 7, 3, Vector3(0, 0, s * 0.28))
		"ib":
			Chars._arm(a, s, {"cut": "vest"}, "cina", top, skin)
			if grade_ == 2 and woman:   # bangles cut from shell
				for k in 2:
					var p := wrist.lerp(elbow, 0.04 + 0.26 * k)
					a.torus(0.0245 + 0.0008 * k, 0.006, p.x, p.y, p.z, Chars.JASMINE, MB.COL, 6, 3, Vector3(0.4, 0, 0))
			elif grade_ == 2:
				a.torus(0.0322, 0.007, s * 0.0125, -0.024, 0, Chars.JASMINE, MB.COL, 7, 3, Vector3(0, 0, s * 0.28))
			elif grade_ == 1 and not woman:
				a.torus(0.0318, 0.0052, s * 0.0125, -0.026, 0, ROTAN_INK, MB.ROPE, 7, 3, Vector3(0, 0, s * 0.28))
		"fisher", "miner":
			Chars._arm(a, s, {"cut": "baju"}, "petani", top, skin)      # sleeves to the elbow
		"hunter":
			Chars._arm(a, s, {"cut": "baju"}, "pemburu", top, skin)     # ...and a bracer of hide
		"gown":
			Chars._arm(a, s, {"cut": "robe"}, "ming" if grade_ == 2 else "", top, skin)
		"aoqun":
			Chars._arm(a, s, {"cut": "robe"}, "", top, skin)
		_:   # sleeves to the wrist; on silk a line of gold thread at the cuff
			Chars._arm(a, s, {"cut": "baju"}, "", top, skin)
			if grade_ == 2:
				a.torus(0.0262, 0.0042, wrist.x, wrist.y + 0.012, wrist.z - 0.002, Chars.GOLD, MB.GOLD, 7, 3, Vector3(0.4, 0, 0))

## One leg (pivoted at the hip, as Chars._leg).
static func leg(l: MB, look_: Dictionary, grade_: int, bot: Color, skin: Color, top := Color.WHITE, woman := false) -> void:
	match look_["body"]:
		"veshti":
			Chars._leg(l, {"cut": "sarong"}, "petani" if grade_ == 0 else "", bot, skin)   # barefoot; with means, sandals
		"jubah":
			Chars._leg(l, {"cut": "robe"}, "nakhoda", top.darkened(0.12), skin)            # slippers of red leather
		"drape":
			Chars._leg(l, {"cut": "sarong"}, "petani", bot, skin)
			if grade_ == 2:
				l.torus(0.026, 0.0042, 0, -0.1, 0, Chars.GOLD, MB.GOLD, 8, 3)
		"kd":
			Chars._leg(l, {"cut": "sarong"}, "petani", bot, skin)
		"ib":
			if woman:
				Chars._leg(l, {"cut": "sarong"}, "petani", bot, skin)
			else:
				Chars._folk_leg(l, {"cut": "sirat"}, "iban", bot, skin)                    # bare, rings of black rattan under the knee
		"jacket":
			Chars._leg(l, {"cut": "baju", "rolled": true}, "cina", bot, skin)   # barefoot, the trousers rolled
		"gown":
			Chars._leg(l, {"cut": "robe"}, "baba", bot, skin)                    # cloth shoes
			if grade_ == 2:   # square toes
				l.box(0.05, 0.02, 0.022, 0, -0.127, 0.048, Color(0.17, 0.16, 0.2), MB.COTTON)
		"aoqun":
			Chars._leg(l, {"cut": "sarong"}, "baba", bot, skin)
		"hunter", "miner":
			Chars._leg(l, {"cut": "sarong"}, "", bot, skin)                      # sandals
		_:
			Chars._leg(l, {"cut": "sarong"}, "petani", bot, skin)                # barefoot

# ---------- hair and headgear ----------

## A cloth tied over the hair and knotted at the nape, the knot of hair under it: brow and ears free.
static func _suncloth(h: MB, hl: Chars.Loft, col: Color, skin: Color, edge: Color) -> void:
	Chars._ears(h, skin)
	Chars._hair(h, hl, 0.176, 0.036, Chars._hc, 0.012, true, true)
	hl.line(h, hl.uy(0.192, Chars.FRONT), Chars.FRONT, [Vector2(0, -0.014), Vector2(0, 0.002), Vector2(0, 0.012)], 0.0045, Chars._hc.darkened(0.45), 0.0135, 0.3, MB.HAIR)   # the parting
	var rim := func(a: float) -> float: return hl.uy(lerpf(0.104, 0.2, smoothstep(0.22, 0.8, Chars._facing(a))), a)
	hl.shell(h, 0.0, TAU, rim, 1.0, 0.0195, 22, 5, col, MB.CLOTH, 0.003)
	hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.03, 0.0235, 22, 1, edge, MB.CLOTH)
	Chars._ball(h, 0.05, 0, 0.064, -0.142, Chars._hc, MB.HAIR, Vector3(1.15, 0.85, 0.8), 8, 5)    # the hair, knotted low
	Chars._ball(h, 0.026, 0.0, 0.118, -0.168, col, MB.COTTON, Vector3(1.2, 0.9, 0.9), 6, 4)         # the knot of the cloth
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.012, 0.116, -0.172), Vector3(0.05, 0.078, -0.188), Vector3(0.058, 0.03, -0.18)], [0.01, 0.021, 0.006], col, MB.COTTON, 5)
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(-0.012, 0.116, -0.172), Vector3(-0.04, 0.085, -0.19), Vector3(-0.05, 0.05, -0.184)], [0.01, 0.018, 0.005], edge, MB.COTTON, 5)

## A woman's hair parted and drawn back to a knot at height y behind the head, r big.
static func _knot(h: MB, hl: Chars.Loft, skin: Color, y: float, r: float, ring := false) -> void:
	Chars._ears(h, skin, ring)
	Chars._hair(h, hl, 0.198, 0.04, Chars._hc, 0.016, false, true)   # (drawn back: a high brow)
	Chars._strands(h, hl, 0.222, 0.0195)
	var z := -0.172 + maxf(0.0, y - 0.13) * 0.82
	var i0 := h.solid.v.size()
	Chars._ball(h, r, 0, y, z, Chars._hc, MB.HAIR, Vector3(1.15, 0.94, 0.84), 9, 5)
	Chars._loose(h, i0, Chars.KNOT)

## Hair and headgear of a set or of a woman's working dress.
static func head(h: MB, hl: Chars.Loft, look_: Dictionary, grade_: int, tone: int, top: Color, cloth: Color, skin: Color) -> void:
	var hair := Chars._hc
	_take_trim(look_, tone, cloth)
	match look_["head"]:
		"kerchief":   # a square of plain cotton folded cornerwise: rolled round the brow, the corner over the crown, tied behind
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.176, 0.045, hair, 0.012, true)
			var rim := func(a: float) -> float: return hl.uy(lerpf(0.13, 0.176, smoothstep(0.2, 0.8, Chars._facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.0165, 20, 5, cloth, Chars._cm, 0.003)
			h.torus(0.146, 0.0235, 0, 0.181, -0.006, _trim, Chars._cm, 14, 5, Vector3(0.16, 0, 0.0))
			hl.line(h, hl.uy(0.242, Chars.FRONT), Chars.FRONT + 0.2, [Vector2(-0.07, -0.02), Vector2(-0.02, 0.0), Vector2(0.03, 0.004), Vector2(0.075, -0.012)], 0.005, cloth.darkened(0.22), 0.0185, 0.2)   # where the corner is folded over
			Chars._ball(h, 0.03, 0.05, 0.146, -0.156, cloth.darkened(0.04), Chars._cm, Vector3.ONE, 6, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.144, -0.16), Vector3(0.09, 0.1, -0.182), Vector3(0.096, 0.056, -0.176)], [0.011, 0.023, 0.005], cloth, Chars._cm, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.144, -0.16), Vector3(0.036, 0.1, -0.188), Vector3(0.026, 0.07, -0.184)], [0.011, 0.019, 0.005], _trim, Chars._cm, 5)
		"destar":   # a dyed headcloth wound flat round the head and folded up to one point over the left brow
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.174, 0.045, hair, 0.012, true)
			var edge := top.lerp(Chars.JASMINE, 0.6)
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.012 * Chars._facing(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 16, 4, cloth.darkened(0.14), Chars._cm, 0.003)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.068, 0.0275, 16, 1, cloth, MB.CLOTH, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.013, 0.031, 16, 1, edge, MB.COTTON)
			Chars._fold(h, Vector3(-0.05, 0.195, 0.086), Vector3(-0.3, -0.25, 0.14), 0.098, 0.168, -0.036, cloth, MB.CLOTH, edge)
			Chars._ball(h, 0.026, 0.03, 0.18, -0.152, cloth, Chars._cm, Vector3.ONE, 6, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.062, 0.132, -0.182), Vector3(0.066, 0.082, -0.176)], [0.012, 0.023, 0.006], cloth, Chars._cm, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.012, 0.14, -0.184), Vector3(0.0, 0.106, -0.18)], [0.012, 0.019, 0.005], edge.darkened(0.1), MB.COTTON, 5)
		"tengkolok":   # the fine headcloth: silk, folded to two points and edged with gold thread
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.172, 0.045, hair, 0.012, true)
			var tc := cloth
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.014 * Chars._facing(a) + 0.008 * sin(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 14, 3, tc.darkened(0.12), MB.COTTON, 0.004)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.075, 0.029, 14, 1, tc, MB.CLOTH, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.02, 0.033, 14, 1, tc.lightened(0.16), MB.CLOTH)
			hl.shell(h, 0.0, TAU, func(a: float) -> float: return float(brim.call(a)) + 0.02, func(a: float) -> float: return float(brim.call(a)) + 0.028, 0.0335, 14, 1, Chars.GOLD, MB.GOLD)   # (one thread of gold, not a band of it)
			Chars._fold(h, Vector3(0.045, 0.195, 0.062), Vector3(-0.26, 0.35, -0.42), 0.102, 0.176, -0.042, tc, MB.CLOTH, tc.lightened(0.42))
			Chars._fold(h, Vector3(-0.05, 0.195, 0.088), Vector3(-0.3, -0.25, 0.12), 0.088, 0.142, -0.03, tc.lightened(0.08), MB.CLOTH, Chars.GOLD)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(0.03, 0.13, -0.185), Vector3(0.04, 0.075, -0.18)], [0.012, 0.024, 0.006], tc, MB.COTTON, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(-0.03, 0.14, -0.18), Vector3(-0.045, 0.1, -0.175)], [0.012, 0.02, 0.005], tc.darkened(0.1), MB.COTTON, 5)
		"knot":   # a Malay woman's hair: knotted behind; with a flower; high, with a gold pin and flowers
			match grade_:
				0:
					_knot(h, hl, skin, 0.112, 0.074)
					h.torus(0.05, 0.008, 0, 0.122, -0.148, cloth, Chars._cm, 9, 3, Vector3(PI * 0.5 - 0.25, 0, 0))
				1:
					_knot(h, hl, skin, 0.168, 0.078)
					h.torus(0.053, 0.008, 0, 0.176, -0.136, cloth, Chars._cm, 9, 3, Vector3(PI * 0.5 - 0.45, 0, 0))
					VillageDress._blossom(h, Vector3(-0.07, 0.2, -0.165), Chars.JASMINE, 0.017)
					VillageDress._blossom(h, Vector3(-0.118, 0.19, 0.092), [Color(0.96, 0.3, 0.36), Chars.JASMINE, Color(0.98, 0.62, 0.7)][tone], 0.021)
				_:
					_knot(h, hl, skin, 0.236, 0.07, true)
					h.torus(0.054, 0.009, 0, 0.214, -0.094, Chars.GOLD, MB.GOLD, 10, 3, Vector3(-0.5, 0, 0))
					var i0 := h.solid.v.size()
					h.tube(PackedVector3Array([Vector3(-0.118, 0.262, -0.07), Vector3(0.1, 0.228, -0.105)]), 0.0048, Chars.GOLD, MB.GOLD, 4)
					Chars._ball(h, 0.015, -0.124, 0.264, -0.068, Chars.GOLD, MB.GOLD, Vector3.ONE, 6, 4)
					Chars._loose(h, i0, Chars.KNOT)
					VillageDress._blossom(h, Vector3(-0.12, 0.196, 0.09), Chars.JASMINE, 0.02)
					VillageDress._blossom(h, Vector3(-0.142, 0.166, 0.062), [Color(0.96, 0.3, 0.36), Color(0.98, 0.62, 0.7), Color(0.96, 0.3, 0.36)][tone], 0.016)
		"topknot":   # hair drawn up and tied in a piece of the same cloth
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.182, 0.045, hair, 0.014)
			Chars._strands(h, hl, 0.212, 0.0175)
			Chars._ball(h, 0.044, 0, 0.29, -0.02, top, MB.CLOTH, Vector3(1, 0.95, 1), 8, 5)
			h.torus(0.029, 0.009, 0, 0.264, -0.018, cloth, Chars._cm, 8, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0, 0.268, -0.046), Vector3(0.018, 0.24, -0.096), Vector3(0.024, 0.2, -0.126)], [0.006, 0.013, 0.008], top, Chars._tm, 4)
		"netcap":   # round black cap of knotted horsehair, the topknot showing through at the crown
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.178, 0.045, hair, 0.011, true)
			var net := Color(0.14, 0.14, 0.18)
			var v0 := h.solid.v.size()
			h.lathe(PackedVector2Array([Vector2(0.1575, 0.168), Vector2(0.1595, 0.204), Vector2(0.148, 0.243), Vector2(0.112, 0.273), Vector2(0.056, 0.288), Vector2(0.003, 0.291)]), 0, 0, -0.006, net, MB.WEAVE, 16)
			Chars._fine(h, v0, 5.0)
			h.lathe(PackedVector2Array([Vector2(0.1612, 0.166), Vector2(0.1625, 0.184), Vector2(0.158, 0.186)]), 0, 0, -0.006, net.lightened(0.1), MB.SILK, 16)
			Chars._ball(h, 0.04, 0, 0.292, -0.012, net.lightened(0.07), MB.HAIR, Vector3(1, 0.8, 1), 8, 5)
			h.torus(0.031, 0.006, 0, 0.283, -0.012, cloth, Chars._cm, 8, 3)
			for s: float in [-1.0, 1.0]:   # the cords that draw it tight, knotted behind
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(s * 0.012, 0.176, -0.162), Vector3(s * 0.026, 0.14, -0.176), Vector3(s * 0.03, 0.108, -0.17)], [0.005, 0.0075, 0.005], net.lightened(0.1), MB.SILK, 4)
		"squarecap":   # the tall four-cornered cap of stiff black gauze that a man of standing wears over his topknot (no
			# brim: a pot stands on it, a hand passes it, and he can lie down in it)
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.178, 0.045, hair, 0.011, true)
			var gauze := Color(0.15, 0.15, 0.19)
			h.lathe(PackedVector2Array([Vector2(0.1575, 0.17), Vector2(0.159, 0.2), Vector2(0.146, 0.232)]), 0, 0, -0.006, gauze.lightened(0.05), MB.COTTON, 16)
			h.lathe(PackedVector2Array([Vector2(0.1612, 0.168), Vector2(0.1625, 0.183), Vector2(0.158, 0.185)]), 0, 0, -0.006, cloth, MB.CLOTH, 16)
			h.box(0.238, 0.05, 0.222, 0, 0.247, -0.008, gauze, MB.COTTON)
			h.box(0.256, 0.046, 0.238, 0, 0.295, -0.008, gauze.lightened(0.03), MB.COTTON)
			h.box(0.259, 0.0055, 0.241, 0, 0.272, -0.008, gauze.lightened(0.17))                    # the crease where it folds
			h.cyl(0.05, 0.05, 0.002, 0, 0.3185, -0.008, gauze.lightened(0.05), MB.COTTON, 6)              # (its flat top, where a load stands)
			Chars._ball(h, 0.014, 0, 0.247, 0.104, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3(1, 1.25, 0.5), 6, 4)   # a plaque of jade in front
			for s: float in [-1.0, 1.0]:   # its two bands, hanging behind
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(s * 0.03, 0.226, -0.136), Vector3(s * 0.04, 0.16, -0.172), Vector3(s * 0.044, 0.1, -0.168)], [0.007, 0.012, 0.011], gauze.lightened(0.08), MB.COTTON, 4)
		"bun":   # a Chinese woman's hair: a bun tied in cloth; with a pin; high, with gold pins
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.184, 0.04, hair, 0.015, false, true)
			Chars._strands(h, hl, 0.208, 0.0185)
			var i0 := h.solid.v.size()
			match grade_:
				0:
					Chars._ball(h, 0.058, 0, 0.268, -0.07, hair, MB.HAIR, Vector3(1.1, 0.85, 1), 9, 5)
					h.torus(0.046, 0.0095, 0, 0.244, -0.062, _trim, MB.CLOTH, 10, 3, Vector3(-0.3, 0, 0))
					Chars._loose(h, i0, Chars.KNOT)
				1:
					Chars._ball(h, 0.062, 0, 0.276, -0.058, hair, MB.HAIR, Vector3(1.1, 0.85, 1), 9, 5)
					h.torus(0.049, 0.0085, 0, 0.25, -0.052, top, Chars._tm, 10, 3, Vector3(-0.2, 0, 0))
					h.tube(PackedVector3Array([Vector3(-0.1, 0.264, -0.03), Vector3(0.104, 0.292, -0.05)]), 0.0048, Chars.TIMBER.lightened(0.25), MB.WOOD, 4)
					Chars._ball(h, 0.0125, 0.109, 0.293, -0.05, top.lightened(0.2), MB.GLAZE, Vector3.ONE, 6, 4)
					Chars._loose(h, i0, Chars.KNOT)
				_:
					Chars._ball(h, 0.068, 0, 0.282, -0.05, hair, MB.HAIR, Vector3(1.12, 0.9, 1), 9, 5)
					h.torus(0.053, 0.0085, 0, 0.253, -0.045, Chars.GOLD, MB.GOLD, 10, 3, Vector3(-0.15, 0, 0))
					for k in 3:   # gold pins, fanned
						var f := (k - 1) * 0.62
						var tip := Vector3(sin(f) * 0.118, 0.284 + cos(f) * 0.094, -0.046)
						h.tube(PackedVector3Array([Vector3(0, 0.288, -0.05), tip]), 0.0042, Chars.GOLD, MB.GOLD, 3, -1.0, 0.1, false)
						Chars._ball(h, 0.013, tip.x, tip.y, tip.z, Chars.GOLD if k != 1 else Color(0.45, 0.82, 0.62), MB.GOLD if k != 1 else MB.GLAZE, Vector3.ONE, 5, 3)
					Chars._loose(h, i0, Chars.KNOT)
					VillageDress._blossom(h, Vector3(-0.126, 0.2, 0.066), top.lerp(Color(1, 0.6, 0.66), 0.65), 0.02)
					i0 = h.solid.v.size()
					for s: float in [-1.0, 1.0]:
						Chars._ball(h, 0.0095, s * 0.158, 0.058, 0.0, Chars.GOLD, MB.GOLD, Vector3(1, 1.6, 1), 5, 3)
					Chars._loose(h, i0, 1.0)
		"turban":   # an Indian man's turban of white muslin: small and close; larger, its dyed end hanging; great, white or red
			Chars._ears(h, skin, grade_ == 2)
			Chars._hair(h, hl, 0.178, 0.045, hair, 0.012, true)
			match grade_:
				0:
					hl.shell(h, 0.0, TAU, hl.uy(0.19), 1.0, 0.0165, 12, 3, cloth.darkened(0.09), Chars._cm)
					h.torus(0.14, 0.0225, 0, 0.199, -0.006, cloth, Chars._cm, 12, 5, Vector3(0.14, 0, 0.12))
					hl.line(h, hl.uy(0.243, Chars.FRONT), Chars.FRONT + 0.15, [Vector2(-0.06, -0.018), Vector2(-0.015, 0.0), Vector2(0.03, 0.004), Vector2(0.07, -0.01)], 0.005, cloth.darkened(0.2), 0.0185, 0.2)
					h.torus(0.1385, 0.0085, 0, 0.2165, -0.006, _trim, Chars._cm, 12, 4, Vector3(0.14, 0, 0.12))   # the border of the cloth, wound in
					Chars._ball(h, 0.021, 0.098, 0.203, -0.108, _trim, Chars._cm, Vector3.ONE, 6, 4)
				1:
					Chars._wrap(h, hl, cloth, 2, Chars._cm)
					Chars._ball(h, 0.024, 0.1, 0.2, -0.118, cloth, Chars._cm, Vector3.ONE, 6, 4)
					Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.1, 0.2, -0.12), Vector3(0.128, 0.15, -0.14), Vector3(0.122, 0.088, -0.146)], [0.01, 0.022, 0.014], [cloth, cloth, top], Chars._cm, 5)
				_:
					hl.shell(h, 0.0, TAU, hl.uy(0.178), 1.0, 0.026, 12, 3, cloth.darkened(0.1), Chars._cm)
					for k in 3:
						h.torus(0.151 - k * 0.031, 0.038 - k * 0.003, 0, 0.196 + k * 0.035, -0.006, cloth.darkened(0.07 * (k % 2)), Chars._cm, 13 - k, 5, Vector3(0.12 - k * 0.2, 0, 0.19 * (1.0 if k % 2 == 0 else -1.0)))
					Chars._ball(h, 0.052, 0, 0.294, -0.01, cloth.darkened(0.04), Chars._cm, Vector3(1, 0.6, 1), 8, 4)
					Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.09, 0.2, -0.13), Vector3(0.118, 0.15, -0.155), Vector3(0.114, 0.1, -0.158)], [0.011, 0.024, 0.016], [cloth, cloth, Chars.GOLD], Chars._cm, 5)
		"braid":   # an Indian woman's hair, parted: one long braid; coiled low with jasmine round it; with flowers and a jewel
			Chars._ears(h, skin, grade_ == 2)
			Chars._hair(h, hl, 0.182, 0.04, hair, 0.015, false, true)
			Chars._strands(h, hl, 0.205, 0.0185)
			if grade_ == 0:
				var pts: Array = []
				var rad: Array = []
				var cols: Array = []
				for k in 9:
					var f := k / 8.0
					pts.append(Vector3(0.006 * sin(k * 1.6), lerpf(0.13, -0.118, f), lerpf(-0.134, -0.118, f) - 0.04 * sin(PI * minf(f * 1.6, 1.0))))
					rad.append(lerpf(0.04, 0.019, f) if k < 8 else 0.006)
					cols.append(hair.lightened(0.05 * (k % 2)))
				Chars._tail(h, Anim.B.SOFT_H, pts, rad, cols, MB.HAIR, 6)
				Chars._ball(h, 0.021, 0, -0.092, -0.122, cloth, Chars._cm, Vector3(1.1, 0.7, 1.1), 6, 3)   # tied with a thread
			else:
				var i0 := h.solid.v.size()
				Chars._ball(h, 0.066, 0, 0.122, -0.164, hair, MB.HAIR, Vector3(1.1, 1, 0.85), 9, 5)
				for k in 10:   # jasmine strung round the coil
					var f := TAU * k / 10.0
					Chars._ball(h, 0.016, cos(f) * 0.074, 0.122 + sin(f) * 0.068, -0.152, Chars.JASMINE if (k % 3 != 0 or grade_ == 1) else top, MB.COL, Vector3.ONE, 5, 3)
				Chars._loose(h, i0, Chars.KNOT)
				VillageDress._blossom(h, Vector3(-0.122, 0.192, 0.086), top, 0.019)   # a flower over the ear
				if grade_ == 2:
					VillageDress._blossom(h, Vector3(-0.144, 0.16, 0.058), Chars.JASMINE, 0.015)
					hl.line(h, hl.uy(0.21, Chars.FRONT), Chars.FRONT, [Vector2(0, -0.024), Vector2(0, 0.0), Vector2(0, 0.03)], 0.0055, Chars.GOLD, 0.019, 0.8, MB.GOLD)   # the jewel in the parting
					hl.dot(h, hl.uy(0.184, Chars.FRONT), Chars.FRONT, 0.008, 0.008, Chars.GOLD, 0.0195, 6, MB.GOLD, 0.004)
		"barkband":   # Kadazan-Dusun: a strip of bark cloth round the brow, knotted behind
			var fem: bool = look_["fem"]
			if fem:
				_knot(h, hl, skin, 0.205, 0.072)
			else:
				Chars._ears(h, skin)
				Chars._hair(h, hl, 0.18, 0.04, hair, 0.014)
				Chars._strands(h, hl, 0.214, 0.0175)
			hl.shell(h, 0.0, TAU, hl.uy(0.168), hl.uy(0.197), 0.024 if fem else 0.022, 24, 1, cloth, Chars._cm)
			hl.shell(h, 0.0, TAU, hl.uy(0.179), hl.uy(0.187), 0.025 if fem else 0.023, 24, 1, _trim, Chars._cm)
			Chars._ball(h, 0.022, 0.05, 0.176, -0.158, cloth, Chars._cm, Vector3.ONE, 6, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.174, -0.16), Vector3(0.078, 0.134, -0.178), Vector3(0.082, 0.098, -0.172)], [0.009, 0.017, 0.012], cloth, Chars._cm, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.174, -0.16), Vector3(0.036, 0.14, -0.182), Vector3(0.028, 0.116, -0.178)], [0.009, 0.015, 0.01], cloth.darkened(0.12), Chars._cm, 5)
		"kdcloth":   # Kadazan-Dusun: a dark headcloth; for the well-off with a red edge. (Not the peaked hat of later times.)
			var edge := ROTAN_RED if grade_ == 2 else cloth.lightened(0.26)
			Chars._ears(h, skin)
			if look_["fem"]:   # tied over the hair and knotted at the nape above the knot of hair, its two ends long down the back
				Chars._hair(h, hl, 0.184, 0.036, hair, 0.015, false, true)
				var rim := func(a: float) -> float: return hl.uy(lerpf(0.112, 0.206, smoothstep(0.24, 0.84, Chars._facing(a))), a)
				hl.shell(h, 0.0, TAU, rim, 1.0, 0.0225, 24, 5, cloth, Chars._cm, 0.003)
				hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.03, 0.0275, 24, 1, edge, MB.COTTON)
				h.torus(0.15, 0.0125, 0, 0.214, -0.006, cloth.lightened(0.07), Chars._cm, 14, 4, Vector3(-0.3, 0, 0))   # the fold of the cloth across the crown
				Chars._ball(h, 0.052, 0, 0.07, -0.146, hair, MB.HAIR, Vector3(1.15, 0.85, 0.8), 8, 5)
				Chars._ball(h, 0.028, 0.0, 0.126, -0.17, cloth.lightened(0.05), Chars._cm, Vector3(1.2, 0.9, 0.9), 6, 4)
				for sd: float in [-1.0, 1.0]:
					var i0 := h.solid.v.size()
					Chars._turn(h, Vector3(sd * 0.034, 0.0, 0.0), Vector3(0, 0, sd * 0.1))
					Chars.Loft.new([[-0.06 - 0.02 * sd, -0.138, 0.03, 0.008], [0.03, -0.184, 0.036, 0.011], [0.122, -0.172, 0.022, 0.014]]).skin(h, 6, 3, cloth.lightened(0.03), Chars._cm)
					Chars.Loft.new([[-0.066 - 0.02 * sd, -0.136, 0.031, 0.0095], [-0.05 - 0.02 * sd, -0.144, 0.0315, 0.01]]).skin(h, 6, 1, edge, MB.COTTON)
					h.reset()
					Chars._hang(h, i0, Anim.B.SOFT_H, 0.12, -0.07)
			else:   # wound twice round the head and knotted over the left ear, the two ends hanging there
				Chars._hair(h, hl, 0.176, 0.045, hair, 0.012, true)
				var rim := func(a: float) -> float: return hl.uy(lerpf(0.128, 0.174, smoothstep(0.2, 0.8, Chars._facing(a))), a)
				hl.shell(h, 0.0, TAU, rim, 1.0, 0.017, 20, 5, cloth.darkened(0.1), Chars._cm, 0.003)
				if grade_ == 2:
					hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.02, 0.0205, 20, 1, edge, MB.COTTON)
				h.torus(0.146, 0.0235, 0, 0.188, -0.006, cloth.lightened(0.05), Chars._cm, 14, 5, Vector3(0.14, 0, -0.1))
				h.torus(0.118, 0.022, 0, 0.224, -0.008, cloth, Chars._cm, 12, 5, Vector3(-0.08, 0, 0.16))
				Chars._ball(h, 0.03, 0.152, 0.176, -0.014, cloth.lightened(0.08), Chars._cm, Vector3(0.8, 1, 1), 6, 4)
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.156, 0.17, -0.012), Vector3(0.176, 0.118, -0.004), Vector3(0.174, 0.066, -0.004)], [0.011, 0.021, 0.013], [cloth, cloth, edge], Chars._cm, 5)
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.156, 0.17, -0.02), Vector3(0.168, 0.126, -0.04), Vector3(0.162, 0.09, -0.044)], [0.011, 0.018, 0.011], [cloth.lightened(0.06), cloth.lightened(0.06), edge], Chars._cm, 5)
		"rattanband":   # Iban: a band of plaited rattan round the hair
			var fem: bool = look_["fem"]
			if fem:
				_knot(h, hl, skin, 0.118, 0.074)
			else:
				Chars._ears(h, skin)
				Chars._hair(h, hl, 0.176, 0.02, hair, 0.014)
				Chars._strands(h, hl, 0.216, 0.0175)
			var v0 := h.solid.v.size()
			hl.shell(h, 0.0, TAU, hl.uy(0.171), hl.uy(0.197), 0.0245 if fem else 0.0225, 24, 1, cloth, MB.WEAVE)
			Chars._fine(h, v0, 3.2)
			hl.shell(h, 0.0, TAU, hl.uy(0.1815), hl.uy(0.1865), 0.0255 if fem else 0.0235, 24, 1, ROTAN_INK, MB.ROPE)
		"labong":   # Iban: a headcloth dyed red: wound, with one end standing, for a man; tied round the hair for a woman
			if look_["fem"]:
				_knot(h, hl, skin, 0.17, 0.076)
				hl.shell(h, 0.0, TAU, hl.uy(0.17), hl.uy(0.207), 0.0245, 24, 1, cloth, Chars._cm)
				hl.shell(h, 0.0, TAU, hl.uy(0.186), hl.uy(0.191), 0.0255, 24, 1, cloth.lightened(0.3), Chars._cm)
				Chars._ball(h, 0.024, -0.06, 0.168, -0.15, cloth, Chars._cm, Vector3.ONE, 6, 4)
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(-0.06, 0.166, -0.152), Vector3(-0.092, 0.122, -0.168), Vector3(-0.098, 0.08, -0.16)], [0.01, 0.02, 0.013], cloth, Chars._cm, 5)
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(-0.06, 0.166, -0.152), Vector3(-0.05, 0.128, -0.176), Vector3(-0.044, 0.1, -0.17)], [0.01, 0.017, 0.011], cloth.darkened(0.12), Chars._cm, 5)
			else:
				Chars._ears(h, skin)
				Chars._hair(h, hl, 0.176, 0.03, hair, 0.012, true)
				var brim := func(a: float) -> float: return hl.uy(0.166 + 0.012 * Chars._facing(a), a)
				hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 16, 4, cloth.darkened(0.14), Chars._cm, 0.003)
				h.torus(0.147, 0.027, 0, 0.192, -0.006, cloth, Chars._cm, 14, 5, Vector3(0.1, 0, 0.12))
				h.torus(0.118, 0.024, 0, 0.226, -0.008, cloth.darkened(0.07), Chars._cm, 12, 5, Vector3(-0.08, 0, -0.14))
				Chars._ball(h, 0.028, 0.104, 0.214, -0.094, cloth, Chars._cm, Vector3.ONE, 6, 4)
				Chars._fold(h, Vector3(0.094, 0.222, -0.086), Vector3(0.2, 0.5, -0.4), 0.046, 0.118, -0.03, cloth.lightened(0.05), Chars._cm, cloth.lightened(0.32))
		"rattancap":   # Iban: a cap plaited of rattan, a cloth round its rim and one long feather at the side
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.176, 0.02, hair, 0.014)
			var v0 := h.solid.v.size()
			h.lathe(PackedVector2Array([Vector2(0.16, 0.176), Vector2(0.162, 0.215), Vector2(0.15, 0.25), Vector2(0.11, 0.276), Vector2(0.003, 0.286)]), 0, 0, -0.006, Color(0.6, 0.53, 0.45), MB.WEAVE, 14)   # (old rattan, brown, not straw: the weave warms what it is given)
			Chars._fine(h, v0, 2.0)
			h.lathe(PackedVector2Array([Vector2(0.163, 0.172), Vector2(0.1675, 0.185), Vector2(0.163, 0.198)]), 0, 0, -0.006, cloth, Chars._cm, 14)
			h.torus(0.156, 0.006, 0, 0.24, -0.006, ROTAN_INK, MB.ROPE, 11, 3)
			Chars._feather(h, Vector3(-0.094, 0.208, -0.088), Vector3(-0.42, 0.5, 0.34), 0.205, Color(0.88, 0.76, 0.54), Color(0.36, 0.24, 0.16))   # (a pheasant's: buff, with a dark bar)
		"beadband":   # Iban: a band sewn with beads, the hair knotted high with a comb of shell and a flower
			_knot(h, hl, skin, 0.226, 0.07)
			hl.shell(h, 0.0, TAU, hl.uy(0.172), hl.uy(0.205), 0.0245, 24, 1, cloth, Chars._cm)
			for k in 13:
				var a := Chars.FRONT + (k - 6) * 0.2
				hl.dot(h, hl.uy(0.1885, a), a, 0.0085, 0.0085, [WHITE, Color("26364e"), WHITE, Color("d8a23c")][k % 4], 0.0275, 5, MB.COL, 0.003)
			var i0 := h.solid.v.size()
			for k in 5:   # the comb
				var f := (k - 2) * 0.42
				Chars._ball(h, 0.0145, sin(f) * 0.066, 0.25 + cos(f) * 0.052, -0.096, Chars.JASMINE, MB.COL, Vector3(1, 1, 0.6), 5, 3)
			Chars._loose(h, i0, Chars.KNOT)
			VillageDress._blossom(h, Vector3(-0.122, 0.194, 0.086), Color(0.93, 0.36, 0.3), 0.018)
		"suncloth":   # the fisherwoman's cloth against sun and spray
			_suncloth(h, hl, cloth, skin, cloth.darkened(0.14))
		"huntplait":   # the huntress: the hair parted and plaited, the plait brought forward over her left shoulder and bound
			# with red; a cord round the brow (narrower than the men's band) and one hornbill feather upright at the temple
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.182, 0.04, hair, 0.015, false, true)
			Chars._strands(h, hl, 0.214, 0.0195)
			hl.shell(h, 0.0, TAU, hl.uy(0.177), hl.uy(0.192), 0.0205, 24, 1, cloth, MB.CLOTH)
			var pts := [Vector3(0.098, 0.082, -0.096), Vector3(0.127, 0.038, -0.03), Vector3(0.106, -0.008, 0.046), Vector3(0.08, -0.046, 0.084), Vector3(0.07, -0.078, 0.094), Vector3(0.068, -0.1, 0.095)]
			Chars._tail(h, Anim.B.SOFT_H, pts, [0.031, 0.03, 0.027, 0.024, 0.02, 0.025], [hair, hair.lightened(0.05), hair, hair.lightened(0.05), hair, hair.lightened(0.04)], MB.HAIR, 6)
			Chars._tail(h, Anim.B.SOFT_H, [pts[4] + Vector3(0, 0.01, 0), pts[4] + Vector3(0, -0.006, 0.001)], [0.0235, 0.0235], cloth, Chars._cm, 6)   # bound with red
			Chars._ball(h, 0.036, 0.102, 0.09, -0.1, hair, MB.HAIR, Vector3(1, 1, 0.9), 7, 4)   # (where it is gathered, behind the ear)
			Chars._feather(h, Vector3(0.14, 0.19, 0.048), Vector3(-0.2, 0, -0.3), 0.19)
		"minerhat":   # at the mine: the palm-leaf hat over the knotted hair, or a cloth tied over it
			if tone == 0:
				# the cloth over the hair and the palm-leaf hat pushed back off the brow (worn square, from above the hat alone is anybody's)
				_suncloth(h, hl, cloth, skin, Color("3a5a80"))
				Chars._turn(h, Vector3(0, 0.198, -0.074), Vector3(-0.6, 0, 0))
				var r := 0.212
				h.lathe(PackedVector2Array([Vector2(0.12, 0.012), Vector2(r - 0.004, -0.012), Vector2(r, 0.0)]), 0, 0, 0, Chars.CANE.darkened(0.35), MB.WEAVE, 14)
				var v0 := h.solid.v.size()
				h.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(0.158, 0.038), Vector2(0.102, 0.082), Vector2(0.045, 0.13), Vector2(0.003, 0.158)]), 0, 0, 0, Chars.CANE.lightened(0.12), MB.PANDAN, 14)
				Chars._fine(h, v0, 1.7)
				h.lathe(PackedVector2Array([Vector2(0.163, 0.0375), Vector2(0.145, 0.0545)]), 0, 0, 0, Color(0.72, 0.24, 0.16), MB.COTTON, 14)
				Chars._ball(h, 0.016, 0, 0.158, 0, Color(0.72, 0.24, 0.16), MB.COL, Vector3.ONE, 6, 4)
				h.reset()
				for sd: float in [-1.0, 1.0]:   # chin cord
					h.tube(PackedVector3Array([Vector3(sd * 0.17, 0.225, -0.05), Vector3(sd * 0.158, 0.1, 0.035), Vector3(sd * 0.06, 0.018, 0.092)]), 0.0045, Color(0.72, 0.24, 0.16), MB.ROPE, 3, -1.0, 0.1, false)
			else:
				_suncloth(h, hl, cloth, skin, cloth.lerp(UNDYED, 0.7) if tone == 1 else cloth.darkened(0.32))
