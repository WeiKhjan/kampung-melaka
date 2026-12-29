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
##   Outfits.figure(id)                the set whose figure is drawn for it ("" = none yet: the everyday dress shows)
##   Outfits.look(kind, garb, woman)   what the figure builder is to make instead of the dress of the kind ({} = that)
##
## The dress follows what was written down between 1433 and 1518 for Melaka (docs/VILLAGERS.md): for everybody an
## unsewn wrap, the short close jacket, a square headcloth for Malay men and a hair knot for the women; among the
## Chinese the short jacket and trousers of those who labour, the dark crossed gown, the black net cap, the round
## brimmed hat and hair in a bun. Rank shows in the cloth, not the cut. Nothing here is yellow: that was the
## ruler's colour. There is no songkok, no kebaya, no head veil and no queue: all of those came later.

const GRADES := ["plain", "good", "fine"]
const GRADE_NAME := [["素布", "Plain cloth", "Kain polos"], ["染布", "Dyed cloth", "Kain celup"], ["细布", "Fine cloth", "Kain halus"]]

## The sets. comm, fem, grade: whose it is. name: zh, en, ms. top / bottom / cloth: jacket or gown, wrap or
## skirt, and headcloth or sash, one of each for each of the three faces of a kind. cut: how the cloth below the
## waist moves (Chars). body / head: what Outfits.body and Outfits.head make of it; a set without them has no figure
## yet, and its garment and headgear are written down for whoever builds it. garment / headgear: the same in words.
const SETS := {
	"melayu_m_plain": {"comm": "melayu", "fem": false, "grade": 0, "name": ["素布围裹配头巾", "Plain wrap and headcloth", "Kain polos dan destar"],
		"garment": "undyed wrap to the calf, short close jacket", "headgear": "plain square headcloth tied behind",
		"cut": "sarong", "body": "wrap", "head": "kerchief", "top": ["c4ae82", "b89f72", "cfbd96"], "bottom": ["ebe4d0", "e2d8c0", "eee8d8"], "cloth": ["ddd0b0", "e8dfc8", "cdbd98"]},
	"melayu_m_good": {"comm": "melayu", "fem": false, "grade": 1, "name": ["花短衣配腰带", "Flowered jacket and sash", "Baju berbunga dan ikat pinggang"],
		"garment": "striped dark wrap, flowered short jacket, sash", "headgear": "coloured headcloth with one fold",
		"cut": "sarong", "body": "wrap", "head": "destar", "top": ["a8402e", "2f6a6e", "7a3a62"], "bottom": ["2c3a5c", "5a2c30", "2e4a44"], "cloth": ["2f5a86", "b04a2c", "3f7a5c"]},
	"melayu_m_fine": {"comm": "melayu", "fem": false, "grade": 2, "name": ["丝绸长衣配短剑", "Silk coat and keris", "Baju sutera dan keris"],
		"garment": "silk wrap, coat to the thigh, sash and keris", "headgear": "fine folded headcloth, gold-edged",
		"cut": "sarong", "body": "coat", "head": "tengkolok", "top": ["1f5c50", "7a1f34", "24407a"], "bottom": ["7a1f34", "1f4a6a", "5c2a5a"], "cloth": ["b8322c", "1c6650", "8a2a4a"]},
	"melayu_f_plain": {"comm": "melayu", "fem": true, "grade": 0, "name": ["白围裹配短衣", "White wrap and jacket", "Kain putih dan baju pendek"],
		"garment": "white wrap to the ankle, short close jacket", "headgear": "hair in a knot behind",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["c9b48a", "d4c29c", "bda67a"], "bottom": ["efe9da", "e8dfca", "f1ecdf"], "cloth": ["a8906a", "b8a078", "9c8460"]},
	"melayu_f_good": {"comm": "melayu", "fem": true, "grade": 1, "name": ["花短衣配披肩", "Flowered jacket and scarf", "Baju berbunga dan selendang"],
		"garment": "coloured wrap, flowered jacket, scarf over the shoulder", "headgear": "knot with a flower",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["b8483a", "2f7a78", "8a4a86"], "bottom": ["2f4a7a", "7a2c3c", "34604a"], "cloth": ["2f5f8a", "c8503c", "3f8a6a"]},
	"melayu_f_fine": {"comm": "melayu", "fem": true, "grade": 2, "name": ["丝绸围裹配金边短衣", "Silk wrap, gold-trimmed jacket", "Kain sutera, baju bertepi emas"],
		"garment": "silk wrap, gold-trimmed short jacket, fine scarf", "headgear": "high knot with a gold pin and flowers",
		"cut": "sarong", "body": "wrap", "head": "knot", "top": ["8a1f3c", "1f5c6a", "5a2a7a"], "bottom": ["1f4a5c", "7a2440", "24506a"], "cloth": ["c8324a", "2f8a7a", "8a4aa0"]},
	"cina_m_plain": {"comm": "cina", "fem": false, "grade": 0, "name": ["短衫长裤", "Short jacket and trousers", "Baju pendek dan seluar"],
		"garment": "short crossed jacket and trousers, rope belt", "headgear": "topknot tied in a cloth",
		"cut": "baju", "body": "jacket", "head": "topknot", "top": ["c9b891", "bda87c", "d4c6a2"], "bottom": ["8f8468", "9a8c6c", "857a62"], "cloth": ["6f6450", "7a6c54", "665c4a"]},
	"cina_m_good": {"comm": "cina", "fem": false, "grade": 1, "name": ["深色长袍配网巾", "Dark gown and net cap", "Jubah gelap dan topi jala"],
		"garment": "dark crossed-collar gown, wide and pleated", "headgear": "round black net cap over the topknot",
		"cut": "robe", "body": "gown", "head": "netcap", "top": ["2a2c3a", "26364e", "3a2c34"], "bottom": ["d8d0bc", "d8d0bc", "d8d0bc"], "cloth": ["6a7a8c", "8a3a2c", "5a6a4a"]},
	"cina_m_fine": {"comm": "cina", "fem": false, "grade": 2, "name": ["丝绸长袍配大帽", "Silk gown and brimmed hat", "Jubah sutera dan topi bertepi"],
		"garment": "silk gown with a sash, square-toed shoes", "headgear": "round hat with a wide brim",
		"cut": "robe", "body": "gown", "head": "brimhat", "top": ["1f4f7a", "2f6a4a", "6a2440"], "bottom": ["e8e0cc", "e8e0cc", "e8e0cc"], "cloth": ["b8342c", "2c3a5c", "2f6a5a"]},
	"cina_f_plain": {"comm": "cina", "fem": true, "grade": 0, "name": ["素色袄裙", "Plain jacket and skirt", "Baju dan kain polos"],
		"garment": "plain crossed jacket and long skirt", "headgear": "hair in a bun, tied with a cloth",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["d2c29c", "c6b288", "dccfae"], "bottom": ["9c8f72", "a89a7a", "90846a"], "cloth": ["7a6c54", "6f6450", "857a62"]},
	"cina_f_good": {"comm": "cina", "fem": true, "grade": 1, "name": ["染色袄配百折裙", "Dyed jacket, pleated skirt", "Baju celup, kain berlipat"],
		"garment": "dyed crossed jacket, pleated skirt", "headgear": "bun with one pin",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["4a78a8", "b85a4a", "5a8a6a"], "bottom": ["2c3a5c", "3a2c44", "5a2c30"], "cloth": ["e8dcc0", "e8dcc0", "e8dcc0"]},
	"cina_f_fine": {"comm": "cina", "fem": true, "grade": 2, "name": ["丝绸袄裙配金发饰", "Silk jacket and gold pins", "Baju sutera dan cucuk sanggul emas"],
		"garment": "silk crossed jacket and skirt with a woven hem", "headgear": "high bun with gold pins",
		"cut": "sarong", "body": "aoqun", "head": "bun", "top": ["c8324a", "2f6a8a", "6a3a8a"], "bottom": ["2f5a4a", "7a2438", "2c3a6a"], "cloth": ["f0e6cc", "f0e6cc", "f0e6cc"]},
	# --- written down, not built yet: until then the everyday dress shows (figure) ---
	"india_m_plain": {"comm": "india", "fem": false, "grade": 0, "name": ["白腰布配小头巾", "White waistcloth, small turban", "Kain putih dan serban kecil"],
		"garment": "white waistcloth, bare chest", "headgear": "small white turban"},
	"india_m_good": {"comm": "india", "fem": false, "grade": 1, "name": ["镶边白布配披肩布", "Bordered cloth, shoulder cloth", "Kain bertepi dan kain bahu"],
		"garment": "bordered white cloth, shoulder cloth", "headgear": "white turban"},
	"india_m_fine": {"comm": "india", "fem": false, "grade": 2, "name": ["细布长袍配大头巾", "Muslin robe and great turban", "Jubah kain halus dan serban besar"],
		"garment": "long muslin robe of a merchant, gold earrings", "headgear": "large white or red turban"},
	"india_f_plain": {"comm": "india", "fem": true, "grade": 0, "name": ["素棉披裹", "Plain cotton drape", "Kain kapas polos"],
		"garment": "plain cotton drape over the shoulder", "headgear": "braid or bun"},
	"india_f_good": {"comm": "india", "fem": true, "grade": 1, "name": ["镶边彩色披裹", "Bordered coloured drape", "Kain berwarna bertepi"],
		"garment": "coloured bordered drape", "headgear": "flowers in the hair"},
	"india_f_fine": {"comm": "india", "fem": true, "grade": 2, "name": ["花纹丝绸披裹", "Patterned silk drape", "Kain sutera bercorak"],
		"garment": "patterned silk drape, gold jewellery", "headgear": "flowers in the hair"},
	"kadazan_m_plain": {"comm": "kadazan", "fem": false, "grade": 0, "name": ["树皮布围裹配头带", "Bark-cloth wrap and headband", "Kain kulit kayu dan ikat kepala"],
		"garment": "bark or leaf-fibre wrap", "headgear": "bark headband"},
	"kadazan_m_good": {"comm": "kadazan", "fem": false, "grade": 1, "name": ["靛黑围裹配深色头巾", "Indigo wrap and dark headcloth", "Kain nila dan kain kepala gelap"],
		"garment": "indigo-black wrap and chest cloth, rattan coils", "headgear": "dark headcloth"},
	"kadazan_m_fine": {"comm": "kadazan", "fem": false, "grade": 2, "name": ["细布围裹配红边头巾", "Fine wrap, red-edged headcloth", "Kain halus, kain kepala bertepi merah"],
		"garment": "the same in finer cloth, beads and a few brass rings", "headgear": "red-edged dark headcloth"},
	"kadazan_f_plain": {"comm": "kadazan", "fem": true, "grade": 0, "name": ["树皮布围裹配头带", "Bark-cloth wrap and headband", "Kain kulit kayu dan ikat kepala"],
		"garment": "bark or leaf-fibre wrap and chest cloth", "headgear": "bark headband"},
	"kadazan_f_good": {"comm": "kadazan", "fem": true, "grade": 1, "name": ["靛黑围裹配藤圈", "Indigo wrap and rattan coils", "Kain nila dan lilitan rotan"],
		"garment": "indigo-black wrap and chest cloth, rattan coils", "headgear": "dark headcloth"},
	"kadazan_f_fine": {"comm": "kadazan", "fem": true, "grade": 2, "name": ["细布围裹配珠饰铜环", "Fine wrap, beads and brass rings", "Kain halus, manik dan gelang tembaga"],
		"garment": "the same in finer cloth, beads and a few brass rings", "headgear": "red-edged dark headcloth"},
	"iban_m_plain": {"comm": "iban", "fem": false, "grade": 0, "name": ["树皮腰布配藤带", "Bark loincloth, rattan band", "Cawat kulit kayu dan ikat rotan"],
		"garment": "bark loincloth", "headgear": "rattan band"},
	"iban_m_good": {"comm": "iban", "fem": false, "grade": 1, "name": ["棉腰布配红头巾", "Cotton loincloth, red headcloth", "Cawat kapas dan kain kepala merah"],
		"garment": "cotton loincloth, short jacket", "headgear": "red headcloth"},
	"iban_m_fine": {"comm": "iban", "fem": false, "grade": 2, "name": ["花纹短衣配羽饰藤帽", "Patterned jacket, feathered cap", "Baju bercorak dan topi rotan berbulu"],
		"garment": "patterned jacket, shell and bead ornaments", "headgear": "rattan cap with a feather"},
	"iban_f_plain": {"comm": "iban", "fem": true, "grade": 0, "name": ["素短裙配藤带", "Plain short skirt, rattan band", "Kain pendek polos dan ikat rotan"],
		"garment": "short plain skirt", "headgear": "rattan band"},
	"iban_f_good": {"comm": "iban", "fem": true, "grade": 1, "name": ["条纹裙配短衣", "Striped skirt and short jacket", "Kain berjalur dan baju pendek"],
		"garment": "striped skirt, short jacket", "headgear": "red headcloth"},
	"iban_f_fine": {"comm": "iban", "fem": true, "grade": 2, "name": ["花纹衣裙配贝珠饰", "Patterned dress, shells and beads", "Baju bercorak, kerang dan manik"],
		"garment": "patterned jacket and skirt, shell and bead ornaments", "headgear": "rattan band with a feather"},
}

## The working dress of women at the three trades whose gear is the job (Agents._kind). The men's stand in
## Chars.COSTUMES under the same names; these go by the same three colourways, so that a jetty reads as one crew.
## A kain hitched to the knee, a short jacket with the sleeves pushed up, the hair knotted and under a cloth or a
## hat against the sun.
const WORK := {
	"nelayan": {"cut": "sarong", "body": "fisher", "head": "suncloth", "top": ["4f93b8", "6fb0a8", "e6e0cc"], "bottom": ["3a4660", "2f5a5c", "5a4a5c"], "cloth": ["d8482e", "f0e6cc", "c8553a"]},
	"pemburu": {"cut": "sarong", "body": "hunter", "head": "huntknot", "top": ["4f7a3c", "7a7034", "3a7058"], "bottom": ["5a4028", "4a4030", "604a30"], "cloth": ["d23c28", "d23c28", "d23c28"]},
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
static func _sash_ends(b: MB, x: float, col: Color, tip: Color, mat := MB.COL, long := 0.085) -> void:
	var s := signf(x)
	Chars._ball(b, 0.014, x, 0.166, 0.086, col, mat, Vector3.ONE, 5, 3)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.164, 0.086), Vector3(x + s * 0.01, 0.164 - long * 0.5, 0.106), Vector3(x + s * 0.008, 0.164 - long, 0.105)], [0.008, 0.017, 0.012], [col, col, tip], mat, 5)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(x, 0.164, 0.086), Vector3(x - s * 0.012, 0.164 - long * 0.4, 0.106), Vector3(x - s * 0.016, 0.164 - long * 0.75, 0.108)], [0.008, 0.015, 0.01], [col.darkened(0.1), col.darkened(0.1), tip], mat, 5)

## The body and clothes of a set or of a woman's working dress.
static func body(b: MB, look_: Dictionary, grade_: int, woman: bool, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	match look_["body"]:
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

## Malay dress: the wrap and the short close jacket; for a man of means the coat to the thigh with sash and keris.
static func _wrap_body(b: MB, coat: bool, grade_: int, woman: bool, top: Color, bot: Color, cloth: Color, _skin: Color) -> void:
	var t := _torso(woman)
	var silk := grade_ == 2
	var trim := Chars.GOLD if silk else top.lightened(0.38)
	var tmat := MB.GOLD if silk else MB.COL
	# the wrap: to the ankle on a woman, to the calf on a man
	var sl := Chars._skirt(b, bot, MB.SONGKET if silk else (MB.CLOTH if grade_ == 1 and woman else MB.COL), 0.03 if woman else 0.046, 0.1 if woman else 0.096)
	var hem := 0.034 if woman else 0.05
	match grade_:
		0:   # undyed: a turned hem and the fold of the cloth
			Chars._belt(b, sl, hem, hem + 0.008, bot.darkened(0.14), 0.004)
		1:
			if woman:   # a coloured wrap with its head panel and a border
				Chars._belt(b, sl, hem, hem + 0.016, bot.lerp(cloth, 0.7), 0.004, MB.CLOTH)
				var pan: Array = []
				for k in 4:
					pan.append(Vector2(0.0, -0.045 + k * 0.03))
				sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.38, pan, 0.05, bot.lerp(cloth, 0.55), 0.005, 1.0, MB.CLOTH)
			else:   # stripes
				_stripes(b, sl, hem + 0.004, 0.142, 9, bot.lerp(cloth, 0.75), bot.lightened(0.5))
				Chars._belt(b, sl, hem, hem + 0.008, bot.lightened(0.5), 0.004)
		_:
			Chars._belt(b, sl, hem, hem + 0.014, Chars.GOLD, 0.004, MB.GOLD)
			var pan: Array = []
			for k in 4:
				pan.append(Vector2(0.0, -0.045 + k * 0.03))
			sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.38, pan, 0.05, bot.lerp(Chars.GOLD, 0.45), 0.005, 1.0, MB.SONGKET)
	# where the wrap is folded over at the front
	if grade_ < 2 and not (grade_ == 1 and woman):
		sl.line(b, sl.uy(0.095, Chars.FRONT), Chars.FRONT + 0.3, [Vector2(0.012, -0.05), Vector2(0.004, -0.015), Vector2(0, 0.02), Vector2(0, 0.045)], 0.006, bot.darkened(0.2), 0.0042, 0.8)
	# the jacket
	if coat:
		var cl := Chars.Loft.new([[0.084, 0, 0.11, 0.1], [0.11, 0, 0.108, 0.097], [0.15, 0.001, 0.099, 0.087], [0.178, 0.002, 0.093, 0.081], [0.21, 0.003, 0.085, 0.074], [0.25, 0.002, 0.088, 0.068], [0.283, 0, 0.078, 0.058], [0.305, -0.002, 0.05, 0.044], [0.325, -0.003, 0.036, 0.035]])
		cl.us = 2.0
		cl.skin(b, 13, 7, top, MB.SONGKET)
		Chars._belt(b, cl, 0.086, 0.097, Chars.GOLD, 0.004, MB.GOLD)
		t = cl
	else:
		t.skin(b, 12, 6, top, MB.SONGKET if silk else MB.COL)
		t.shell(b, 0.0, TAU, 0.0, t.uy(0.176), 0.012, 12, 1, top, MB.SONGKET if silk else MB.COL, 0.006)
		Chars._belt(b, t, 0.134, 0.143, trim, 0.0195, tmat)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, trim, tmat)
	Chars._placket(b, t, 0.196 if not coat else 0.1, 0.3, trim, 0.012 if not silk else 0.014, Chars.GOLD if silk else top.darkened(0.35), 3 if silk else (0 if grade_ == 0 else 2))
	if grade_ == 1:
		_flowers(b, t, top.lerp(Chars.JASMINE, 0.78), top.darkened(0.45), 0.2, 0.262)
	if woman:
		if grade_ == 1:   # the scarf over the left shoulder, an end down the front and one behind
			Chars._ribbon(b, t, [Vector2(0.168, Chars.FRONT + 0.72), Vector2(0.23, Chars.FRONT + 0.7), Vector2(0.284, Chars.FRONT + 0.84), Vector2(0.305, 0.0), Vector2(0.28, 0.82), Vector2(0.215, 1.02)], 0.062, cloth, 0.0125, MB.CLOTH, cloth.lightened(0.45), 0.14)
			Chars._tail(b, Anim.B.SOFT_B, [Vector3(0.062, 0.218, -0.064), Vector3(0.068, 0.17, -0.09), Vector3(0.064, 0.118, -0.094)], [0.022, 0.03, 0.026], [cloth, cloth, cloth.lightened(0.45)], MB.CLOTH, 5)
		elif grade_ == 2:   # the fine scarf over both shoulders, its gold ends down the front
			for s: float in [-1.0, 1.0]:
				Chars._ribbon(b, t, [Vector2(0.288, Chars.FRONT + s * 2.3), Vector2(0.304, Chars.FRONT + s * 1.5), Vector2(0.28, Chars.FRONT + s * 0.95), Vector2(0.23, Chars.FRONT + s * 0.8), Vector2(0.172, Chars.FRONT + s * 0.78)], 0.036, cloth, 0.0125, MB.SONGKET, Chars.GOLD, 0.18)
			Chars._ball(b, 0.012, 0, 0.292, 0.047, Chars.GOLD, MB.GOLD, Vector3(1.2, 1, 0.6), 6, 3)   # the pin that holds it
	else:
		if grade_ >= 1:
			Chars._belt(b, t, 0.15 if not coat else 0.168, 0.176 if not coat else 0.198, cloth, 0.0135 if not coat else 0.012, MB.SONGKET if silk else MB.CLOTH)
			_sash_ends(b, -0.062, cloth, Chars.GOLD if silk else cloth.darkened(0.2), MB.SONGKET if silk else MB.COL, 0.08 if not coat else 0.07)
		if coat:
			Chars._sheathed_keris(b, false)

## The short crossed jacket and trousers of a Chinese man who works with his hands: undyed, a rope round the waist.
static func _cina_jacket(b: MB, top: Color, bot: Color, cloth: Color) -> void:
	var t := _torso(false)
	Chars.Loft.new([[0.082, 0, 0.05, 0.045], [0.096, 0, 0.083, 0.068], [0.125, 0, 0.09, 0.076], [0.16, 0, 0.086, 0.074]]).skin(b, 12, 3, bot, MB.COL)
	t.skin(b, 12, 6, top)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.175), 0.015, 12, 1, top, MB.COL, 0.007)
	Chars._belt(b, t, 0.134, 0.142, top.darkened(0.16), 0.0235)
	Chars._crosscollar(b, t, top.darkened(0.18), UNDYED)
	for k in 2:   # the rope, twice round
		b.torus(0.094 - 0.001 * k, 0.0062, 0, 0.162 + 0.0105 * k, 0.001, cloth.lightened(0.08 * k), MB.COL, 12, 4)
	Chars._ball(b, 0.0125, 0.05, 0.166, 0.08, cloth, MB.COL, Vector3.ONE, 5, 3)
	Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.05, 0.164, 0.082), Vector3(0.058, 0.132, 0.1), Vector3(0.056, 0.104, 0.1)], [0.006, 0.0075, 0.011], cloth, MB.COL, 4)

## The long crossed gown: dark and pleated for a man in trade, of silk with a sash for a rich one.
static func _cina_gown(b: MB, grade_: int, top: Color, bot: Color, cloth: Color) -> void:
	var silk := grade_ == 2
	var t := _gown_loft()
	t.us = 2.0
	t.skin(b, 14, 8, top, MB.SONGKET if silk else MB.COL)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.044), 0.006, 16, 1, top.darkened(0.4) if not silk else cloth.lerp(Chars.GOLD, 0.35), MB.COL if not silk else MB.SONGKET)
	Chars._pleats(b, t, 0.05, 0.146, 9, top.darkened(0.3) if not silk else top.darkened(0.22), 0.0075)
	Chars._crosscollar(b, t, bot if not silk else cloth, bot, 0.185)
	if silk:
		Chars._belt(b, t, 0.158, 0.186, cloth, 0.013, MB.SONGKET)
		Chars._belt(b, t, 0.169, 0.175, Chars.GOLD, 0.0155, MB.GOLD)
		_sash_ends(b, 0.03, cloth, Chars.GOLD, MB.SONGKET, 0.1)
		b.torus(0.011, 0.0045, -0.04, 0.136, 0.108, Color(0.45, 0.82, 0.62), MB.GLAZE, 8, 4, Vector3(PI * 0.5, 0, 0))   # a ring of jade on a cord
		b.tube(PackedVector3Array([Vector3(-0.04, 0.162, 0.1), Vector3(-0.04, 0.147, 0.108)]), 0.0028, cloth.darkened(0.3), MB.COL, 3)
	else:
		Chars._belt(b, t, 0.16, 0.174, cloth, 0.0125, MB.CLOTH)
		for s: float in [-1.0, 1.0]:   # the cord that ties it
			Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.0, 0.166, 0.099), Vector3(s * 0.011, 0.128, 0.114), Vector3(s * 0.014, 0.092, 0.116)], [0.0055, 0.0055, 0.009], cloth, MB.COL, 4)

## Jacket and long skirt of a Chinese woman: plain, dyed and pleated, or silk with a woven hem.
static func _aoqun(b: MB, grade_: int, top: Color, bot: Color, cloth: Color) -> void:
	var silk := grade_ == 2
	var t := _torso(true)
	var sl := Chars._skirt(b, bot, MB.SONGKET if silk else MB.COL, 0.028, 0.106)
	Chars._belt(b, sl, 0.031, 0.043 if grade_ > 0 else 0.038, bot.lightened(0.42) if not silk else Chars.GOLD, 0.004, MB.GOLD if silk else MB.COL)
	Chars._pleats(b, sl, 0.046, 0.155, [5, 9, 9][grade_], bot.darkened(0.2), 0.006 if grade_ == 0 else 0.008)
	if silk:   # blossoms woven above the hem
		for k in 5:
			var a := Chars.FRONT + (k - 2) * 0.55
			sl.dot(b, sl.uy(0.064, a), a, 0.011, 0.011, cloth, 0.005, 5)
			sl.dot(b, sl.uy(0.064, a), a, 0.005, 0.005, Chars.GOLD, 0.0065, 4, MB.GOLD)
	t.skin(b, 12, 6, top, MB.SONGKET if silk else MB.COL)
	var edge := top.darkened(0.2) if grade_ == 0 else (cloth if not silk else top.lerp(Chars.GOLD, 0.55))
	Chars._crosscollar(b, t, edge, UNDYED, 0.17)
	Chars._belt(b, t, 0.144, 0.17, bot.lerp(top, 0.25) if grade_ == 0 else bot.lightened(0.12), 0.012, MB.CLOTH)
	if grade_ > 0:
		Chars._belt(b, t, 0.154, 0.16, cloth if not silk else Chars.GOLD, 0.0145, MB.COL if not silk else MB.GOLD)
	for s: float in [-1.0, 1.0]:   # the ribbons of the waistband
		Chars._tail(b, Anim.B.SOFT_F, [Vector3(0.012, 0.158, 0.092), Vector3(0.014 + s * 0.012, 0.118, 0.11), Vector3(0.014 + s * 0.016, 0.075, 0.11)], [0.006, 0.0095, 0.009], bot.lerp(top, 0.25) if grade_ == 0 else (cloth if not silk else top), MB.COL, 4)

## A woman dressed for a trade: the kain hitched to the knee and tucked in, a short jacket, and the gear of the
## job where the men carry theirs.
static func _work_body(b: MB, trade: String, top: Color, bot: Color, cloth: Color, skin: Color) -> void:
	var t := _torso(true)
	var sl := Chars._skirt(b, bot, MB.CLOTH, 0.066, 0.094)
	Chars._belt(b, sl, 0.069, 0.079, bot.lightened(0.32), 0.004)
	# the end of the cloth drawn across and tucked in at the hip
	sl.line(b, sl.uy(0.115, Chars.FRONT), Chars.FRONT + 0.34, [Vector2(0.02, -0.036), Vector2(0.006, -0.012), Vector2(0, 0.012), Vector2(-0.004, 0.034)], 0.03, bot.lightened(0.16), 0.0046, 0.9, MB.CLOTH)
	t.skin(b, 12, 6, top)
	t.shell(b, 0.0, TAU, 0.0, t.uy(0.174), 0.012, 12, 1, top, MB.COL, 0.006)
	Chars._belt(b, t, 0.134, 0.142, top.lightened(0.3) if trade != "miner" else top.lerp(Color(0.62, 0.5, 0.38), 0.6), 0.0195)   # (clay on the hem at the mine)
	t.shell(b, 0.0, TAU, t.uy(0.297), t.uy(0.312), 0.007, 12, 1, top.lightened(0.35))
	Chars._placket(b, t, 0.2, 0.3, top.lightened(0.35), 0.013, top.darkened(0.35), 2)
	t.dot(b, t.uy(0.292, Chars.FRONT), Chars.FRONT, 0.014, 0.017, skin, 0.0062, 6)
	match trade:
		"fisher":   # a cloth belt, and the creel on its cord
			Chars._belt(b, t, 0.146, 0.17, cloth, 0.0125, MB.CLOTH)
			Chars._ball(b, 0.0135, 0.06, 0.158, 0.082, cloth.darkened(0.12), MB.COL, Vector3(1.2, 0.9, 0.7), 5, 3)
			b.tube(PackedVector3Array([Vector3(0.062, 0.288, 0.03), Vector3(0.0, 0.243, 0.079), Vector3(-0.092, 0.182, 0.05)]), 0.0055, Chars.TIMBER, MB.COL, 4, -1.0, 0.2, false)
			var v0 := b.solid.v.size()
			b.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.046, 0.02), Vector2(0.044, 0.05), Vector2(0.03, 0.07), Vector2(0.036, 0.08)]), -0.097, 0.108, -0.05, Chars.CANE, MB.WEAVE, 9)
			Chars._fine(b, v0, 2.4)
			Chars._limb(b, [Vector3(-0.097, 0.178, -0.05), Vector3(-0.102, 0.208, -0.057), Vector3(-0.112, 0.225, -0.065)], [0.013, 0.007, 0.018], Color(0.62, 0.74, 0.82), MB.GLAZE, 5)
		"hunter":   # a hide belt, a pelt over the shoulders, the baldric and the quiver
			Chars._belt(b, t, 0.146, 0.168, Chars.TIMBER.darkened(0.2), 0.0125)
			Chars._ball(b, 0.012, 0, 0.157, 0.096, Chars.STEEL, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			t.shell(b, 0.0, TAU, func(a: float) -> float: return t.uy(0.243 - 0.02 * Chars._facing(a) + 0.011 * sin(a * 6.0), a), t.uy(0.305), 0.014, 15, 2, Color(0.66, 0.42, 0.22), MB.COL, 0.007)
			for k in 6:
				t.dot(b, t.uy(0.268, 0.4 + k), Chars.FRONT + (k - 2.5) * 0.62, 0.0095, 0.0075, Color(0.96, 0.88, 0.7), 0.0215, 5)
			b.tube(PackedVector3Array([Vector3(-0.07, 0.274, 0.054), Vector3(-0.04, 0.24, 0.086), Vector3(0.004, 0.204, 0.094), Vector3(0.078, 0.157, 0.056)]), 0.008, Chars.TIMBER.darkened(0.1), MB.COL, 4, -1.0, 0.2, false)
			var iq := b.solid.v.size()
			Chars._turn(b, Vector3(0.04, 0.16, -0.1), Vector3(0, 0, 0.42))
			b.lathe(PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.028, 0.02), Vector2(0.028, 0.125), Vector2(0.032, 0.135)]), 0, 0, 0, Chars.CANE.darkened(0.15), MB.WEAVE, 7)
			for k in 3:
				b.cyl(0.007, 0.003, 0.05, (k - 1) * 0.014, 0.13, 0.004 * (k % 2), [Color(0.9, 0.25, 0.18), Color(0.97, 0.94, 0.86), Chars.GOLD][k], MB.COL, 4)
			b.reset()
			Chars._rigid(b, iq, Anim.B.CHEST)
		"miner":   # a tool belt with the ore pouch, and a cloth round the neck
			Chars._belt(b, t, 0.148, 0.168, Chars.TIMBER.darkened(0.25), 0.0145)
			Chars._ball(b, 0.011, 0, 0.158, 0.098, Chars.SILVER, MB.GOLD, Vector3(1.2, 1, 0.4), 6, 4)
			Chars._ball(b, 0.026, -0.094, 0.137, 0.03, Chars.CANE.darkened(0.1), MB.WEAVE, Vector3(0.8, 1.2, 1), 7, 4)
			Chars._ball(b, 0.015, -0.094, 0.161, 0.03, Chars.SILVER, MB.GOLD, Vector3(1, 0.6, 1), 5, 3)
			b.torus(0.056, 0.0125, 0, 0.298, 0.002, cloth, MB.COL, 10, 4, Vector3(0.22, 0, 0))
			Chars._limb(b, [Vector3(-0.04, 0.29, 0.046), Vector3(-0.045, 0.252, 0.074), Vector3(-0.042, 0.21, 0.08)], [0.011, 0.017, 0.013], cloth, MB.COL, 5)

## One arm of a set or of a woman's working dress (pivoted at the shoulder, as Chars._arm).
static func arm(a: MB, s: float, look_: Dictionary, grade_: int, top: Color, skin: Color) -> void:
	match look_["body"]:
		"fisher", "miner":
			Chars._arm(a, s, {"cut": "baju"}, "petani", top, skin)      # sleeves to the elbow
		"hunter":
			Chars._arm(a, s, {"cut": "baju"}, "pemburu", top, skin)     # ...and a bracer of hide
		"gown":
			Chars._arm(a, s, {"cut": "robe"}, "ming" if grade_ == 2 else "", top, skin)
		"aoqun":
			Chars._arm(a, s, {"cut": "robe"}, "", top, skin)
		_:
			Chars._arm(a, s, {"cut": "baju", "gold": grade_ == 2}, "", top, skin)

## One leg (pivoted at the hip, as Chars._leg).
static func leg(l: MB, look_: Dictionary, grade_: int, bot: Color, skin: Color) -> void:
	match look_["body"]:
		"jacket":
			Chars._leg(l, {"cut": "baju", "rolled": true}, "cina", bot, skin)   # barefoot, the trousers rolled
		"gown":
			Chars._leg(l, {"cut": "robe"}, "baba", bot, skin)                    # cloth shoes
			if grade_ == 2:   # square toes
				l.box(0.05, 0.02, 0.022, 0, -0.127, 0.048, Color(0.17, 0.16, 0.2))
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
	hl.line(h, hl.uy(0.192, Chars.FRONT), Chars.FRONT, [Vector2(0, -0.014), Vector2(0, 0.002), Vector2(0, 0.012)], 0.0045, Chars._hc.darkened(0.45), 0.0135, 0.3)   # the parting
	var rim := func(a: float) -> float: return hl.uy(lerpf(0.104, 0.2, smoothstep(0.22, 0.8, Chars._facing(a))), a)
	hl.shell(h, 0.0, TAU, rim, 1.0, 0.0195, 22, 5, col, MB.CLOTH, 0.003)
	hl.shell(h, 0.0, TAU, rim, func(a: float) -> float: return float(rim.call(a)) + 0.03, 0.0235, 22, 1, edge, MB.CLOTH)
	Chars._ball(h, 0.05, 0, 0.064, -0.142, Chars._hc, MB.COL, Vector3(1.15, 0.85, 0.8), 8, 5)    # the hair, knotted low
	Chars._ball(h, 0.026, 0.0, 0.118, -0.168, col, MB.COL, Vector3(1.2, 0.9, 0.9), 6, 4)         # the knot of the cloth
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.012, 0.116, -0.172), Vector3(0.05, 0.078, -0.188), Vector3(0.058, 0.03, -0.18)], [0.01, 0.021, 0.006], col, MB.COL, 5)
	Chars._tail(h, Anim.B.SOFT_H, [Vector3(-0.012, 0.116, -0.172), Vector3(-0.04, 0.085, -0.19), Vector3(-0.05, 0.05, -0.184)], [0.01, 0.018, 0.005], edge, MB.COL, 5)

## A woman's hair parted and drawn back to a knot at height y behind the head, r big.
static func _knot(h: MB, hl: Chars.Loft, skin: Color, y: float, r: float, ring := false) -> void:
	Chars._ears(h, skin, ring)
	Chars._hair(h, hl, 0.198, 0.04, Chars._hc, 0.016, false, true)   # (drawn back: a high brow)
	Chars._strands(h, hl, 0.222, 0.0195)
	var z := -0.172 + maxf(0.0, y - 0.13) * 0.82
	Chars._ball(h, r, 0, y, z, Chars._hc, MB.COL, Vector3(1.15, 0.94, 0.84), 9, 5)

## Hair and headgear of a set or of a woman's working dress.
static func head(h: MB, hl: Chars.Loft, look_: Dictionary, grade_: int, tone: int, top: Color, cloth: Color, skin: Color) -> void:
	var hair := Chars._hc
	match look_["head"]:
		"kerchief":   # a square of plain cotton folded cornerwise: rolled round the brow, the corner over the crown, tied behind
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.176, 0.045, hair, 0.012, true)
			var rim := func(a: float) -> float: return hl.uy(lerpf(0.13, 0.176, smoothstep(0.2, 0.8, Chars._facing(a))), a)
			hl.shell(h, 0.0, TAU, rim, 1.0, 0.0165, 20, 5, cloth, MB.COL, 0.003)
			h.torus(0.146, 0.0235, 0, 0.181, -0.006, cloth.darkened(0.07), MB.COL, 14, 5, Vector3(0.16, 0, 0.0))
			hl.line(h, hl.uy(0.242, Chars.FRONT), Chars.FRONT + 0.2, [Vector2(-0.07, -0.02), Vector2(-0.02, 0.0), Vector2(0.03, 0.004), Vector2(0.075, -0.012)], 0.005, cloth.darkened(0.22), 0.0185, 0.2)   # where the corner is folded over
			Chars._ball(h, 0.03, 0.05, 0.146, -0.156, cloth.darkened(0.04), MB.COL, Vector3.ONE, 6, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.144, -0.16), Vector3(0.09, 0.1, -0.182), Vector3(0.096, 0.056, -0.176)], [0.011, 0.023, 0.005], cloth, MB.COL, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.05, 0.144, -0.16), Vector3(0.036, 0.1, -0.188), Vector3(0.026, 0.07, -0.184)], [0.011, 0.019, 0.005], cloth.darkened(0.1), MB.COL, 5)
		"destar":   # a dyed headcloth wound flat round the head and folded up to one point over the left brow
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.174, 0.045, hair, 0.012, true)
			var edge := top.lerp(Chars.JASMINE, 0.6)
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.012 * Chars._facing(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 16, 4, cloth.darkened(0.14), MB.COL, 0.003)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.068, 0.0275, 16, 1, cloth, MB.CLOTH, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.013, 0.031, 16, 1, edge, MB.COL)
			Chars._fold(h, Vector3(-0.05, 0.195, 0.086), Vector3(-0.3, -0.25, 0.14), 0.098, 0.168, -0.036, cloth, MB.CLOTH, edge)
			Chars._ball(h, 0.026, 0.03, 0.18, -0.152, cloth, MB.COL, Vector3.ONE, 6, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.062, 0.132, -0.182), Vector3(0.066, 0.082, -0.176)], [0.012, 0.023, 0.006], cloth, MB.COL, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.03, 0.18, -0.154), Vector3(0.012, 0.14, -0.184), Vector3(0.0, 0.106, -0.18)], [0.012, 0.019, 0.005], edge.darkened(0.1), MB.COL, 5)
		"tengkolok":   # the fine headcloth: silk, folded to two points and edged with gold thread
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.172, 0.045, hair, 0.012, true)
			var tc := cloth
			var brim := func(a: float) -> float: return hl.uy(0.166 + 0.014 * Chars._facing(a) + 0.008 * sin(a), a)
			hl.shell(h, 0.0, TAU, brim, 1.0, 0.019, 14, 3, tc.darkened(0.12), MB.COL, 0.004)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.075, 0.029, 14, 1, tc, MB.SONGKET, 0.002)
			hl.shell(h, 0.0, TAU, brim, func(a: float) -> float: return float(brim.call(a)) + 0.02, 0.035, 14, 1, Chars.GOLD, MB.GOLD)
			Chars._fold(h, Vector3(0.045, 0.195, 0.062), Vector3(-0.26, 0.35, -0.42), 0.102, 0.176, -0.042, tc, MB.SONGKET, Chars.GOLD)
			Chars._fold(h, Vector3(-0.05, 0.195, 0.088), Vector3(-0.3, -0.25, 0.12), 0.088, 0.142, -0.03, tc.lightened(0.08), MB.SONGKET, Chars.GOLD)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(0.03, 0.13, -0.185), Vector3(0.04, 0.075, -0.18)], [0.012, 0.024, 0.006], tc, MB.COL, 5)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0.0, 0.18, -0.15), Vector3(-0.03, 0.14, -0.18), Vector3(-0.045, 0.1, -0.175)], [0.012, 0.02, 0.005], tc.darkened(0.1), MB.COL, 5)
		"knot":   # a Malay woman's hair: knotted behind; with a flower; high, with a gold pin and flowers
			match grade_:
				0:
					_knot(h, hl, skin, 0.112, 0.074)
					h.torus(0.05, 0.008, 0, 0.122, -0.148, cloth, MB.COL, 9, 3, Vector3(PI * 0.5 - 0.25, 0, 0))
				1:
					_knot(h, hl, skin, 0.168, 0.078)
					h.torus(0.053, 0.008, 0, 0.176, -0.136, cloth, MB.COL, 9, 3, Vector3(PI * 0.5 - 0.45, 0, 0))
					VillageDress._blossom(h, Vector3(-0.07, 0.2, -0.165), Chars.JASMINE, 0.017)
					VillageDress._blossom(h, Vector3(-0.118, 0.19, 0.092), [Color(0.96, 0.3, 0.36), Chars.JASMINE, Color(0.98, 0.62, 0.7)][tone], 0.021)
				_:
					_knot(h, hl, skin, 0.236, 0.07, true)
					h.torus(0.054, 0.009, 0, 0.214, -0.094, Chars.GOLD, MB.GOLD, 10, 3, Vector3(-0.5, 0, 0))
					h.tube(PackedVector3Array([Vector3(-0.118, 0.262, -0.07), Vector3(0.1, 0.228, -0.105)]), 0.0048, Chars.GOLD, MB.GOLD, 4)
					Chars._ball(h, 0.015, -0.124, 0.264, -0.068, Chars.GOLD, MB.GOLD, Vector3.ONE, 6, 4)
					VillageDress._blossom(h, Vector3(-0.12, 0.196, 0.09), Chars.JASMINE, 0.02)
					VillageDress._blossom(h, Vector3(-0.142, 0.166, 0.062), [Color(0.96, 0.3, 0.36), Color(0.98, 0.62, 0.7), Color(0.96, 0.3, 0.36)][tone], 0.016)
		"topknot":   # hair drawn up and tied in a piece of the same cloth
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.182, 0.045, hair, 0.014)
			Chars._strands(h, hl, 0.212, 0.0175)
			Chars._ball(h, 0.044, 0, 0.29, -0.02, top, MB.CLOTH, Vector3(1, 0.95, 1), 8, 5)
			h.torus(0.029, 0.009, 0, 0.264, -0.018, cloth, MB.COL, 8, 4)
			Chars._tail(h, Anim.B.SOFT_H, [Vector3(0, 0.268, -0.046), Vector3(0.018, 0.24, -0.096), Vector3(0.024, 0.2, -0.126)], [0.006, 0.013, 0.008], top, MB.COL, 4)
		"netcap":   # round black cap of knotted horsehair, the topknot showing through at the crown
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.178, 0.045, hair, 0.011, true)
			var net := Color(0.14, 0.14, 0.18)
			var v0 := h.solid.v.size()
			h.lathe(PackedVector2Array([Vector2(0.1575, 0.168), Vector2(0.1595, 0.204), Vector2(0.148, 0.243), Vector2(0.112, 0.273), Vector2(0.056, 0.288), Vector2(0.003, 0.291)]), 0, 0, -0.006, net, MB.WEAVE, 16)
			Chars._fine(h, v0, 5.0)
			h.lathe(PackedVector2Array([Vector2(0.1612, 0.166), Vector2(0.1625, 0.184), Vector2(0.158, 0.186)]), 0, 0, -0.006, net.lightened(0.1), MB.COL, 16)
			Chars._ball(h, 0.04, 0, 0.292, -0.012, net.lightened(0.07), MB.COL, Vector3(1, 0.8, 1), 8, 5)
			h.torus(0.031, 0.006, 0, 0.283, -0.012, cloth, MB.COL, 8, 3)
			for s: float in [-1.0, 1.0]:   # the cords that draw it tight, knotted behind
				Chars._tail(h, Anim.B.SOFT_H, [Vector3(s * 0.012, 0.176, -0.162), Vector3(s * 0.026, 0.14, -0.176), Vector3(s * 0.03, 0.108, -0.17)], [0.005, 0.0075, 0.005], net.lightened(0.1), MB.COL, 4)
		"brimhat":   # the round hat for out of doors: a domed crown, a wide brim, a bead on top and a cord under the chin
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.176, 0.045, hair, 0.012, true)
			var felt := Color(0.16, 0.15, 0.19)
			Chars._turn(h, Vector3(0, 0.0, -0.006), Vector3(-0.07, 0, 0))
			h.lathe(PackedVector2Array([Vector2(0.158, 0.186), Vector2(0.155, 0.23), Vector2(0.13, 0.272), Vector2(0.075, 0.296), Vector2(0.003, 0.302)]), 0, 0, 0, felt, MB.COL, 16)
			h.lathe(PackedVector2Array([Vector2(0.15, 0.2), Vector2(0.238, 0.178), Vector2(0.243, 0.186), Vector2(0.15, 0.214)]), 0, 0, 0, felt.lightened(0.05), MB.COL, 18)
			h.lathe(PackedVector2Array([Vector2(0.159, 0.204), Vector2(0.156, 0.226)]), 0, 0, 0, cloth, MB.SONGKET, 16)
			Chars._ball(h, 0.017, 0, 0.312, 0, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3.ONE, 7, 5)
			h.reset()
			for s: float in [-1.0, 1.0]:
				h.tube(PackedVector3Array([Vector3(s * 0.154, 0.186, 0.012), Vector3(s * 0.146, 0.086, 0.046), Vector3(s * 0.062, 0.02, 0.09)]), 0.0042, cloth.darkened(0.2), MB.COL, 3, -1.0, 0.1, false)
			Chars._ball(h, 0.009, 0, 0.012, 0.1, Color(0.45, 0.82, 0.62), MB.GLAZE, Vector3.ONE, 5, 3)
		"bun":   # a Chinese woman's hair: a bun tied in cloth; with a pin; high, with gold pins
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.184, 0.04, hair, 0.015, false, true)
			Chars._strands(h, hl, 0.208, 0.0185)
			match grade_:
				0:
					Chars._ball(h, 0.058, 0, 0.268, -0.07, hair, MB.COL, Vector3(1.1, 0.85, 1), 9, 5)
					h.torus(0.046, 0.0095, 0, 0.244, -0.062, top.darkened(0.25), MB.CLOTH, 10, 3, Vector3(-0.3, 0, 0))
				1:
					Chars._ball(h, 0.062, 0, 0.276, -0.058, hair, MB.COL, Vector3(1.1, 0.85, 1), 9, 5)
					h.torus(0.049, 0.0085, 0, 0.25, -0.052, top, MB.COL, 10, 3, Vector3(-0.2, 0, 0))
					h.tube(PackedVector3Array([Vector3(-0.1, 0.264, -0.03), Vector3(0.104, 0.292, -0.05)]), 0.0048, Chars.TIMBER.lightened(0.25), MB.COL, 4)
					Chars._ball(h, 0.0125, 0.109, 0.293, -0.05, top.lightened(0.2), MB.GLAZE, Vector3.ONE, 6, 4)
				_:
					Chars._ball(h, 0.068, 0, 0.282, -0.05, hair, MB.COL, Vector3(1.12, 0.9, 1), 9, 5)
					h.torus(0.053, 0.0085, 0, 0.253, -0.045, Chars.GOLD, MB.GOLD, 10, 3, Vector3(-0.15, 0, 0))
					for k in 3:   # gold pins, fanned
						var f := (k - 1) * 0.62
						var tip := Vector3(sin(f) * 0.118, 0.284 + cos(f) * 0.094, -0.046)
						h.tube(PackedVector3Array([Vector3(0, 0.288, -0.05), tip]), 0.0042, Chars.GOLD, MB.GOLD, 3, -1.0, 0.1, false)
						Chars._ball(h, 0.013, tip.x, tip.y, tip.z, Chars.GOLD if k != 1 else Color(0.45, 0.82, 0.62), MB.GOLD if k != 1 else MB.GLAZE, Vector3.ONE, 5, 3)
					VillageDress._blossom(h, Vector3(-0.126, 0.2, 0.066), top.lerp(Color(1, 0.6, 0.66), 0.65), 0.02)
					for s: float in [-1.0, 1.0]:
						Chars._ball(h, 0.0095, s * 0.158, 0.062, 0.0, Chars.GOLD, MB.GOLD, Vector3(1, 1.4, 1), 5, 3)
		"suncloth":   # the fisherwoman's cloth against sun and spray
			_suncloth(h, hl, cloth, skin, cloth.darkened(0.14))
		"huntknot":   # the huntress: a band round the brow, the hair knotted high behind, one hornbill feather
			Chars._ears(h, skin)
			Chars._hair(h, hl, 0.182, 0.04, hair, 0.015, false, true)
			hl.shell(h, 0.0, TAU, hl.uy(0.17), hl.uy(0.198), 0.0215, 24, 1, cloth, MB.CLOTH)
			Chars._strands(h, hl, 0.214, 0.0195)
			Chars._ball(h, 0.066, 0, 0.226, -0.146, hair, MB.COL, Vector3(1.16, 0.92, 0.9), 9, 5)   # (behind the crown, not on it as the men tie theirs)
			h.torus(0.046, 0.0105, 0, 0.212, -0.118, cloth, MB.COL, 9, 3, Vector3(-0.9, 0, 0))
			Chars._turn(h, Vector3(-0.07, 0.232, -0.15), Vector3(-0.42, 0, 0.34))
			Chars.Loft.new([[0.0, 0.0, 0.004, 0.004], [0.05, 0.0, 0.006, 0.018], [0.12, -0.006, 0.006, 0.02], [0.165, -0.016, 0.002, 0.003]]).skin(h, 4, 5, Color(0.97, 0.95, 0.9))
			h.box(0.0135, 0.022, 0.044, 0, 0.082, -0.002, Chars.INK)
			h.reset()
		"minerhat":   # at the mine: the palm-leaf hat over the knotted hair, or a cloth tied over it
			if tone == 0:
				# the cloth over the hair and the palm-leaf hat pushed back off the brow (worn square, from above the hat alone is anybody's)
				_suncloth(h, hl, cloth, skin, Color("3a5a80"))
				Chars._turn(h, Vector3(0, 0.198, -0.074), Vector3(-0.6, 0, 0))
				var r := 0.212
				h.lathe(PackedVector2Array([Vector2(0.12, 0.012), Vector2(r - 0.004, -0.012), Vector2(r, 0.0)]), 0, 0, 0, Chars.CANE.darkened(0.35), MB.COL, 14)
				var v0 := h.solid.v.size()
				h.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(0.158, 0.038), Vector2(0.102, 0.082), Vector2(0.045, 0.13), Vector2(0.003, 0.158)]), 0, 0, 0, Chars.CANE.lightened(0.12), MB.PANDAN, 14)
				Chars._fine(h, v0, 1.7)
				h.lathe(PackedVector2Array([Vector2(0.163, 0.0375), Vector2(0.145, 0.0545)]), 0, 0, 0, Color(0.72, 0.24, 0.16), MB.COL, 14)
				Chars._ball(h, 0.016, 0, 0.158, 0, Color(0.72, 0.24, 0.16), MB.COL, Vector3.ONE, 6, 4)
				h.reset()
				for sd: float in [-1.0, 1.0]:   # chin cord
					h.tube(PackedVector3Array([Vector3(sd * 0.17, 0.225, -0.05), Vector3(sd * 0.158, 0.1, 0.035), Vector3(sd * 0.06, 0.018, 0.092)]), 0.0045, Color(0.72, 0.24, 0.16), MB.COL, 3, -1.0, 0.1, false)
			else:
				_suncloth(h, hl, cloth, skin, cloth.lerp(UNDYED, 0.7) if tone == 1 else cloth.darkened(0.32))
