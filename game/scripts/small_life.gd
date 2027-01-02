class_name SmallLife
extends Node3D
## Small life: the animals one finds when looking closely. Doves on the roofs, egrets in the paddy, a kingfisher on
## its post, fish rising, fireflies flashing together along the river at night, and so on (KINDS). Each kind is few,
## lives where the land suits it and is out at its own hours; a place shows at most MOST kinds at once (the cast,
## chosen again every little while, when the hour turns and when rain comes or goes). Each does two or three things
## and reacts when people come near: it steps aside, flies up or slips into the water, so that nobody walks through it.
##
## Nothing here is a task, a cost or a warning, nothing is taken from the stores and nothing is saved. The animals
## only look at the game (where people are, what is built, the hour and the weather) and never write to it, and they
## throw their own dice (_rng): the luck of the kampung is the same with them as without. Not in a short run (Cabaran).
## The cats and the hens of the yards are Kin's (kin.gd), butterflies, the birds crossing the sky and the common
## fireflies are Fx's, the buffalo is Kerbau: those are only named here when tapped.
##
## Drawn cheaply: every pose of a kind is one MultiMesh for all of that kind; nothing on the ground is drawn from far
## off (FAR); in the Saver setting there are half as many of each and fewer kinds at once.
##
## For others:   SmallLife.sights()        where something small is going on now (the camera that sits back)
##               SmallLife.who_is_where()  which kinds live where on this land (the ear)
##               tap(screen point)         the name of the animal under the finger, in a small line
## Every text is [中文, English, Bahasa Melayu].

const MOST := 6          # kinds out at once (MOST_LOW in the Saver setting)
const MOST_LOW := 4
const FAR := 19.0        # zoom from which nothing on the ground is drawn
const RECAST := 45.0     # seconds between two looks at who should be out
const HOURS := ["dawn", "day", "dusk", "night"]

## id -> what it is. n: its name; d: one plain fact; hours: how much it likes to be out at dawn, by day, at dusk, at
## night (0: never); wet: the same in the rain; count: how many; poses: its meshes (SmallArt); fly: the poses that
## beat their wings; shade: whether it throws a shadow; sound: what the ear may make of it; sites: only on these
## places; rare: only on so many of the nights (or days); beat: [pace, glide] of its wings. New ones at the end.
const KINDS := {
	"tekukur": {"n": ["斑鸠", "Spotted Dove", "Tekukur"],
		"d": ["珠颈斑鸠爱停在屋脊上咕咕叫，一有动静就一齐飞起。", "Spotted doves sit cooing on the roof ridge, and all fly up together at a fright.", "Tekukur suka bertenggek di bumbung sambil berkukur, lalu terbang serentak bila terkejut."],
		"hours": [1.0, 0.8, 0.7, 0.0], "wet": 0.2, "count": 5, "poses": ["dove", "dove_fly"], "fly": [1], "shade": true, "sound": "coo"},
	"bangau": {"n": ["白鹭", "Egret", "Bangau"],
		"d": ["白鹭跟在犁后面，捡翻出来的小虫和小鱼。", "Egrets step behind the plough for the worms and small fish it turns up.", "Bangau mengekori bajak untuk mematuk cacing dan anak ikan yang terbongkar."],
		"hours": [0.9, 1.0, 0.6, 0.0], "wet": 0.7, "count": 3, "poses": ["egret", "egret_peck", "egret_fly"], "fly": [2], "shade": true, "sound": ""},
	"ikan": {"n": ["跃水的鱼", "Rising Fish", "Ikan Timbul"],
		"d": ["清晨和傍晚，鱼儿浮上来吃水面的小虫，留下一圈圈水纹。", "At dawn and dusk the fish come up for insects and leave rings on the water.", "Pagi dan senja, ikan timbul menyambar serangga dan meninggalkan riak di air."],
		"hours": [1.0, 0.5, 1.0, 0.4], "wet": 0.6, "count": 2, "poses": ["fish"], "fly": [], "shade": false, "sound": "plop"},
	"raja_udang": {"n": ["翠鸟", "Kingfisher", "Raja Udang"],
		"d": ["翠鸟守在水边的枝头，看准了就一头扎进水里叼鱼。", "A kingfisher waits on a perch over the water, then dives headlong for a fish.", "Raja udang menunggu di ranting tepi air, lalu menjunam menyambar ikan."],
		"hours": [0.8, 1.0, 0.5, 0.0], "wet": 0.3, "count": 1, "poses": ["kingfisher", "kingfisher_fish", "kingfisher_fly"], "fly": [2], "shade": true, "sound": ""},
	"kelip": {"n": ["萤火虫", "Fireflies", "Kelip-kelip"],
		"d": ["河边的萤火虫聚在一棵树上，一齐亮、一齐暗，像一盏灯。", "Kelip-kelip: fireflies that gather in a riverside tree and flash together like one lamp.", "Kelip-kelip berkumpul di pokok tepi sungai dan berkelip serentak seperti sebuah pelita."],
		"hours": [0.0, 0.0, 0.3, 1.0], "wet": 0.0, "count": 5, "poses": [], "fly": [], "shade": false, "sound": ""},
	"ibu_ayam": {"n": ["母鸡带小鸡", "Hen with Chicks", "Ibu Ayam dan Anak"],
		"d": ["母鸡领着一串小鸡在院子里找食，有时排着队穿过小路。", "A hen leads her chicks about the yard, and now and then across the path in a file.", "Ibu ayam membawa anak-anaknya mencari makan di laman, kadang-kadang beratur melintas jalan."],
		"hours": [0.9, 1.0, 0.5, 0.0], "wet": 0.0, "count": 5, "poses": ["hen", "chick"], "fly": [], "shade": true, "sound": "cluck"},
	"itik": {"n": ["鸭子", "Ducks", "Itik"],
		"d": ["鸭子一只跟一只在水塘里游，头朝下找吃的，也上岸理毛。", "Ducks paddle about the pond one behind the other, tip up to feed and come out on the bank to preen.", "Itik berenang beriring di kolam, menjunamkan kepala mencari makan dan naik ke tebing membersih bulu."],
		"hours": [0.8, 1.0, 0.7, 0.0], "wet": 1.0, "count": 4, "poses": ["duck_swim", "duck_stand"], "fly": [], "shade": true, "sound": "quack"},
	"pipit": {"n": ["文鸟", "Munias", "Pipit Uban"],
		"d": ["稻子一黄，成群的白头文鸟就来啄谷，有人走近便一齐飞起。", "White-headed munias come in flocks when the rice turns gold, and rise in a cloud when anybody walks by.", "Pipit uban datang berkawan bila padi menguning, dan terbang serentak bila orang lalu."],
		"hours": [0.8, 1.0, 0.6, 0.0], "wet": 0.2, "count": 8, "poses": ["munia", "munia_fly"], "fly": [1], "shade": false, "sound": "chirp", "beat": [1.9, 0.1]},
	"pepatung": {"n": ["蜻蜓", "Dragonflies", "Pepatung"],
		"d": ["蜻蜓在稻田的水面上停在半空，忽然一闪又换个地方。", "Dragonflies hang in the air over the paddy water, dart a little way and hang again.", "Pepatung terapung di udara di atas air sawah, memecut sedikit lalu terapung semula."],
		"hours": [0.4, 1.0, 0.5, 0.0], "wet": 0.0, "count": 5, "poses": ["dragonfly_red", "dragonfly_blue"], "fly": [], "shade": false, "sound": ""},
	"kera": {"n": ["长尾猴", "Macaques", "Kera"],
		"d": ["长尾猴从林边下来找果子吃，孩子一走近就逃回树上。", "Long-tailed macaques come down from the forest's edge for fruit, and are off into the trees when a child comes near.", "Kera turun dari pinggir hutan mencari buah, dan lari ke pokok bila budak-budak datang."],
		"hours": [0.7, 1.0, 0.6, 0.0], "wet": 0.2, "count": 3, "poses": ["macaque_sit", "macaque_walk"], "fly": [], "shade": true, "sound": "chatter"},
	"tupai": {"n": ["松鼠", "Squirrel", "Tupai"],
		"d": ["松鼠在树干上上下下，见人就绕到树的另一边。", "A squirrel runs up and down the trunk, and slips round to the far side when people come.", "Tupai naik turun batang pokok, dan berpusing ke sebelah sana bila orang datang."],
		"hours": [0.9, 1.0, 0.5, 0.0], "wet": 0.2, "count": 2, "poses": ["squirrel"], "fly": [], "shade": false, "sound": ""},
	"pelanduk": {"n": ["鼠鹿", "Mousedeer", "Pelanduk"],
		"d": ["鼠鹿只有猫那么大，黄昏才从林边探出头来，一有动静就跑回去。", "The mousedeer is no bigger than a cat; it peeps out of the forest at dusk and darts back at the least sound.", "Pelanduk hanya sebesar kucing; ia menjenguk dari pinggir hutan waktu senja dan melompat masuk semula bila terdengar bunyi."],
		"hours": [0.7, 0.0, 1.0, 0.35], "wet": 0.3, "count": 1, "poses": ["mousedeer"], "fly": [], "shade": true, "sound": ""},
	"memerang": {"n": ["水獭", "Otters", "Memerang"],
		"d": ["水獭一家顺着河游，钻到水下捉鱼，也爱上岸打滚。", "An otter family swims along the river, dives for fish and likes to roll on the bank.", "Sekeluarga memerang berenang di sungai, menyelam menangkap ikan dan suka berguling di tebing."],
		"hours": [1.0, 0.6, 0.9, 0.3], "wet": 0.8, "count": 4, "poses": ["otter_swim", "otter_land"], "fly": [], "shade": false, "sound": "squeak"},
	"biawak": {"n": ["巨蜥", "Monitor Lizard", "Biawak"],
		"d": ["巨蜥趴在河岸上晒太阳，人一走近就滑进水里。", "A water monitor suns itself on the bank and slides into the water when people come near.", "Biawak berjemur di tebing dan meluncur ke dalam air bila orang menghampiri."],
		"hours": [0.3, 1.0, 0.4, 0.0], "wet": 0.3, "count": 1, "poses": ["monitor"], "fly": [], "shade": true, "sound": ""},
	"ketam": {"n": ["沙蟹", "Ghost Crabs", "Ketam Angin"],
		"d": ["沙蟹在沙滩上横着跑，稍有动静就钻回洞里。", "Ghost crabs run sideways over the sand and are down their holes at the least stir.", "Ketam angin berlari mengiring di pasir dan masuk ke lubang bila ada gerak-geri."],
		"hours": [0.8, 0.6, 1.0, 0.7], "wet": 0.5, "count": 6, "poses": ["crab"], "fly": [], "shade": false, "sound": ""},
	"belacak": {"n": ["弹涂鱼", "Mudskippers", "Ikan Belacak"],
		"d": ["弹涂鱼是会上岸的鱼，用鳍撑着身子在泥滩上跳，还会竖起背上的鳍。", "Mudskippers are fish that come out on the mud, prop themselves on their fins and put up the sail on their backs.", "Ikan belacak ialah ikan yang naik ke lumpur, bertongkat pada siripnya dan menegakkan sirip belakang."],
		"hours": [0.6, 1.0, 0.7, 0.0], "wet": 1.0, "count": 4, "poses": ["mudskipper", "mudskipper_fin"], "fly": [], "shade": false, "sound": ""},
	"penyu": {"n": ["海龟", "Sea Turtle", "Penyu"],
		"d": ["有的夜里，海龟会爬上热浪岛的沙滩，在沙里下蛋，再回到海里。", "On some nights a green turtle comes up the beach of Redang, lays her eggs in the sand and goes back to the sea.", "Pada malam-malam tertentu, penyu naik ke pantai Redang, bertelur di dalam pasir lalu kembali ke laut."],
		"hours": [0.0, 0.0, 0.0, 1.2], "wet": 0.6, "count": 1, "poses": ["turtle"], "fly": [], "shade": false, "sound": "", "sites": [8], "rare": 0.4},
	"pucung": {"n": ["苍鹭", "Heron", "Pucung"],
		"d": ["黄昏时苍鹭站在浅水里一动不动，等鱼游近了才猛地一啄。", "At dusk a heron stands quite still in the shallows until a fish comes close, and then strikes.", "Waktu senja pucung berdiri kaku di air cetek menunggu ikan hampir, lalu mematuk pantas."],
		"hours": [0.8, 0.15, 1.0, 0.3], "wet": 0.7, "count": 1, "poses": ["heron", "heron_strike", "heron_fly"], "fly": [2], "shade": true, "sound": "", "beat": [0.55, 0.2]},
	"kelawar": {"n": ["蝙蝠", "Bats", "Kelawar"],
		"d": ["天一黑，小蝙蝠就出来，在屋顶上空追着蚊虫飞。", "At nightfall small bats come out to chase insects over the roofs.", "Bila hari gelap, kelawar kecil keluar memburu serangga di atas bumbung."],
		"hours": [0.0, 0.0, 0.9, 0.7], "wet": 0.0, "count": 10, "poses": ["bat"], "fly": [0], "shade": false, "sound": "", "beat": [2.3, 0.0]},
	"layang": {"n": ["燕子", "Swallows", "Layang-layang"],
		"d": ["燕子清晨成群飞出去，白天贴着水面捉虫，黄昏回到屋脊上过夜。", "Swallows leave in a flock at dawn, skim the water for insects by day and come back to roost on the ridge at dusk.", "Layang-layang keluar berkawan waktu subuh, menyambar serangga di permukaan air pada siang hari dan pulang bertenggek di bumbung waktu senja."],
		"hours": [1.0, 0.35, 1.0, 0.45], "wet": 0.2, "count": 8, "poses": ["swallow", "swallow_fly"], "fly": [1], "shade": false, "sound": "twitter", "beat": [1.5, 0.5]},
	"enggang": {"n": ["犀鸟", "Hornbills", "Enggang"],
		"d": ["犀鸟成双成对，高高飞过婆罗洲的森林，翅膀呼呼作响。", "Hornbills go in pairs, crossing high over the forests of Borneo with a rush of wings.", "Enggang terbang berpasangan tinggi di atas hutan Borneo, sayapnya berdesing."],
		"hours": [0.9, 0.6, 0.9, 0.0], "wet": 0.3, "count": 2, "poses": ["hornbill_fly"], "fly": [0], "shade": false, "sound": "wings", "sites": [1, 4, 5, 6], "beat": [0.51, 0.88]},
}
## The ones that others keep, for the name under the finger.
const OTHERS := {
	"kucing": {"n": ["猫", "Cat", "Kucing"],
		"d": ["甘榜的猫白天在台阶上打盹，渔夫一回来就守在码头。", "The kampung cat naps on the steps by day and waits at the jetty when the boats come in.", "Kucing kampung tidur di tangga pada siang hari dan menunggu di jeti bila nelayan pulang."]},
	"ayam": {"n": ["鸡", "Hen", "Ayam"],
		"d": ["家家院子里都养几只鸡，白天自己找食，天黑回窝。", "Every yard keeps a few hens: they scratch about by day and go to roost at dark.", "Setiap laman ada beberapa ekor ayam: mencakar tanah pada siang hari, pulang ke reban bila gelap."]},
}

class Critter:
	var k := 0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var home := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var state := "away"
	var t := 0.0
	var wait := 0.0
	var pose := -1
	var ph := 0.0          # its own phase, 0..1: so that no two move alike
	var n := 0
	var aux := Vector3.ZERO
	var gx := -99.0        # where its footing was last looked up, and what it was
	var gz := -99.0
	var gy := 0.0
	var gwet := false
	var tilt := 0.0      # how far it leans to one side (the height of its right side)
	var over := 0.0        # in the air: how far it climbs on this flight, or the height it keeps now
	var off := false       # no room for it where the others have gone: it is away until they move again

class Band:
	var id := ""
	var def := {}
	var want := false      # in the cast now
	var luck := 0.0        # this turn's share of chance in the choice
	var spots: Array = []  # where it can be on this land (what an entry is depends on the kind)
	var all: Array[Critter] = []
	var mms: Array[MultiMeshInstance3D] = []
	var drawn := false      # are they shown at all? (near enough, and one of them about)
	var props: Array[Node3D] = []
	var state := "away"
	var t := 0.0
	var wait := 0.0
	var at := -1           # which of its spots it is at
	var next := -1
	var stir := 0.0        # seconds left in which it is worth looking at
	var what := ""         # ...and what it is doing then
	var did := {}          # what it has been seen to do, and how often (checks)
	var pushed := 0        # (review) how often one of it was moved out from under somebody
	var lag := 0.0         # time not yet lived through (out of the picture it moves in longer steps)
	var seen := true       # in the picture?
	var ok := true         # is its place still good? (asked every little while)
	var ok_at := -9.0
	var ok_k := -1
	func out() -> bool:
		return state != "away"

static var live: SmallLife      # the one of the kampung on screen (null: none)
static var told := {}           # kind -> true: its fact has been shown (this sitting)

var terrain: Terrain
var game: Game
var rig: CamRig
var sky: DaySky
var main: Node
var bands := {}                 # id -> Band
var clock := 0.0
var low := false
var cost_last := 0              # time spent here in the last frame, in microseconds (checks)
var cost_us := 0                # time spent here, all told, and in how many frames (checks)
var frames := 0
var prof := {}
var worst := {}        # (review) the longest each part took in one frame
var profile := false
var cast_at := ""               # the hour and weather the cast was last chosen for
var hold := PackedStringArray() # review: only these are out, whatever the hour (empty: the usual choice)
var keep_out: Array = []        # [middle, radius] of the feasts' scenes: nobody small goes there
var _rng := RandomNumberGenerator.new()
var _site := -1
var _blds := -1
var _cast_t := 0.0
var _scan_t := 0.0
var _survey_t := 0.0
var _cells := {}                # Vector2i (2 x 2 tiles) -> the people there
var _rings: MultiMeshInstance3D
var _ring_free := 0
var _ring_t := PackedFloat32Array()   # each ring: when it began (-1: not on)
var _ring_at := PackedVector3Array()
var _ring_size := PackedFloat32Array()
var _roofs := {}                # mesh -> where birds can sit on it, in its own frame
var _edges: Array = []          # the forest's edge: [at the edge, hidden among the trees]
var _hovers: Array = []         # where dragonflies hang over the water's edge
var _air_mid := Vector3.ZERO    # the middle of what flies round over the kampung
var _seen_t := 0.11   # (not in the frame in which the people are looked for)
var _kerbau: Array = []         # the buffaloes, looked up every second
var _kerbau_t := 0.0
var _count := -1                # how many buildings there were at the last look
var _rare := {}                 # kind -> whether this is one of its nights
var _hour_was := ""
var _tag: Control
var _tag_t := 0.0
var _tag_for := Vector3.ZERO
var _tag_life := 3.0

const RINGS := 10
const RING_SECS := 2.3

func setup(terrain_: Terrain, game_: Game, rig_: CamRig, sky_: DaySky, main_: Node = null) -> void:
	terrain = terrain_
	game = game_
	rig = rig_
	sky = sky_
	main = main_
	live = self
	low = Prefs.low
	for id: String in KINDS:
		var band := Band.new()
		band.id = id
		band.def = KINDS[id]
		band.lag = COARSE * bands.size() / KINDS.size()   # (each a little after the other, not all of them in one frame)
		bands[id] = band
	_make_rings()
	_begin()

func _exit_tree() -> void:
	if live == self:
		live = null

## Everything anew: another place, or the Saver setting turned on or off.
func _begin() -> void:
	_site = Terrain.site_id
	_rng.seed = 90210 + _site * 7919   # their own dice: the same animals in the same place every time
	clock = 0.0
	for id: String in bands:
		var band: Band = bands[id]
		for mi in band.mms:
			mi.queue_free()
		for n in band.props:
			n.queue_free()
		band.mms.clear()
		band.props.clear()
		band.all.clear()
		band.spots.clear()
		band.state = "away"
		band.want = false
		band.drawn = false
		band.at = -1
		band.next = -1
		band.stir = 0.0
		var n := count_of(id)
		for k in n:
			var c := Critter.new()
			c.k = k
			c.ph = _rng.randf()
			band.all.append(c)
		var fly: Array = band.def["fly"]
		var poses: Array = band.def["poses"]
		for p in poses.size():
			band.mms.append(_swarm(SmallArt.mesh(poses[p]), n, p in fly, bool(band.def["shade"]) and not (p in fly), band.def.get("beat", [1.0, 0.25])))
	_blds = -1
	_survey_t = 0.0
	_cast_t = 0.0
	cast_at = ""
	_hour_was = ""
	_rare.clear()
	_edges.clear()
	_hovers.clear()

## How many of a kind there are: half as many in the Saver setting.
func count_of(id: String) -> int:
	var n := int(KINDS[id]["count"])
	return (n + 1) / 2 if low else n

func set_low(v: bool) -> void:
	if v != low:
		low = v
		_begin()

func _swarm(mesh: Mesh, n: int, flies: bool, shade: bool, beat: Array = [1.0, 0.25]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = flies
	mm.use_colors = flies
	mm.mesh = mesh
	mm.instance_count = n
	for k in n:
		mm.set_instance_transform(k, GONE)
		if flies:
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, Color(_rng.randf(), float(beat[0]) * (1.0 + 0.02 * k), 0.0, float(beat[1])))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(0, -1, 0), Vector3(Terrain.N, 12, Terrain.N))
	mi.layers = Terrain.SMALL
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade and not low else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -50, 0))

# ---------- the frame ----------

func _process(dt: float) -> void:
	if terrain == null or sky == null or dt <= 0.0:
		return
	var us := Time.get_ticks_usec()
	if _site != Terrain.site_id or low != Prefs.low:
		low = Prefs.low
		_begin()
	clock += dt
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = 0.1   # (often: somebody set down by a scene is known before a crab can be seen in them)
		_scan_people()
		_told("people", us)
	_survey_t -= dt
	if game != null and game.blds.size() != _count:   # something was built or pulled down: who sat on it is told at once
		_count = game.blds.size()
		_survey_t = 0.0
	if _survey_t <= 0.0:
		_survey_t = 6.0
		var t0 := Time.get_ticks_usec()
		_survey()
		_told("survey", t0)
	_cast_t -= dt
	if hour() != _hour_was:   # a new hour: is this one of the nights of those that come rarely?
		_hour_was = hour()
		for id: String in bands:
			if KINDS[id].has("rare"):
				_rare[id] = _rng.randf() < float(KINDS[id]["rare"])
	var now := hour() + ("/rain" if sky.raining else "")
	if _cast_t <= 0.0 or now != cast_at:
		_cast_t = RECAST
		cast_at = now
		var t0 := Time.get_ticks_usec()
		_cast()
		_told("cast", t0)
	var near := rig == null or rig.zoom < FAR
	_seen_t -= dt
	var look := _seen_t <= 0.0
	if look:
		_seen_t = 0.5
	for id: String in bands:
		var band: Band = bands[id]
		band.stir = maxf(0.0, band.stir - dt)
		var about := band.want or band.out()
		if band.drawn != (near and about):   # (of the twenty-odd kinds four to six are about: the others take no draw)
			band.drawn = not band.drawn
			for mi in band.mms:
				mi.visible = band.drawn
		if not about:
			continue
		if band.spots.is_empty():   # its last place has gone
			if band.out():
				_hide(band)
			continue
		if look:
			band.seen = near and _in_view(band)
		band.lag += dt
		if not band.seen and band.lag < COARSE:
			continue   # out of the picture: in longer steps
		var step := band.lag
		band.lag = 0.0
		var t0 := Time.get_ticks_usec() if profile else 0
		match id:
			"tekukur": _doves(band, step)
			"bangau": _egrets(band, step)
			"ikan": _fish(band, step)
			"raja_udang": _kingfisher(band, step)
			"kelip": _kelip(band, step)
			"ibu_ayam": _hen(band, step)
			"itik": _ducks(band, step)
			"pipit": _munias(band, step)
			"pepatung": _dragonflies(band, step)
			"kera": _macaques(band, step)
			"tupai": _squirrels(band, step)
			"pelanduk": _mousedeer(band, step)
			"memerang": _otters(band, step)
			"biawak": _monitor(band, step)
			"ketam": _crabs(band, step)
			"belacak": _mudskippers(band, step)
			"penyu": _turtle(band, step)
			"pucung": _heron(band, step)
			"kelawar": _bats(band, step)
			"layang": _swallows(band, step)
			"enggang": _hornbills(band, step)
		if id in GROUND:
			_make_way(band)
		if profile:
			_told(id, t0)
	_run_rings(dt)
	_run_tag(dt)
	cost_last = Time.get_ticks_usec() - us
	cost_us += cost_last
	frames += 1

const COARSE := 0.2   # seconds between two steps of a kind that nobody can see

## (review) Adds what one part took since t0 to the tally, and keeps the longest it ever took.
func _told(what: String, t0: int) -> void:
	if profile:
		var d := Time.get_ticks_usec() - t0
		prof[what] = int(prof.get(what, 0)) + d
		worst[what] = maxi(int(worst.get(what, 0)), d)

## Is any of a band in the picture (or a little outside it)?
func _in_view(band: Band) -> bool:
	if rig == null:
		return true
	var vp := rig.vp_size()
	var box := Rect2(-vp * 0.15, vp * 1.3)
	for c in band.all:
		if c.pose >= 0 and box.has_point(rig.screen_of(c.pos)):
			return true
	for n in band.props:
		if box.has_point(rig.screen_of(n.position)):
			return true
	if band.at >= 0 and band.at < band.spots.size():
		return box.has_point(rig.screen_of(_spot_mid(band, band.at)))
	return false

## The hour as the animals know it.
func hour() -> String:
	var t := sky.t
	if t < 0.07 or t >= 0.965:
		return "dawn"
	if t < 0.43:
		return "day"
	if t < 0.56:
		return "dusk"
	return "night"

## How much a kind wants to be out now (0: not at all).
func liking(id: String) -> float:
	var band: Band = bands[id]
	if band.spots.is_empty():
		return 0.0
	if band.def.has("sites") and not (_site in (band.def["sites"] as Array)):
		return 0.0
	if band.def.has("rare") and not bool(_rare.get(id, false)):
		return 0.0
	if id == "pipit" and _ripe_fields(band).is_empty():
		return 0.0   # (they come for the ripe rice only)
	var w := float(band.def["hours"][HOURS.find(hour())])
	if sky.raining:
		w *= float(band.def["wet"])
	return w

## Who is out: the kinds that like the hour best, MOST of them at the most. Whoever is out already stays if it can
## (nobody is sent home for a whim), and a little chance turns the rest round from one look to the next.
func _cast() -> void:
	var most := MOST_LOW if low else MOST
	if not hold.is_empty():
		for id: String in bands:
			(bands[id] as Band).want = id in hold and not (bands[id] as Band).spots.is_empty()
		return
	var list: Array = []
	for id: String in bands:
		var band: Band = bands[id]
		band.luck = _rng.randf() * 0.35
		var w := liking(id)
		if w <= 0.0:
			band.want = false
			continue
		list.append([w + band.luck + (0.25 if band.want else 0.0), id])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for k in list.size():
		(bands[list[k][1]] as Band).want = k < most

## Which kinds are out now (in the cast, or still on their way home).
func cast() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in bands:
		if (bands[id] as Band).want:
			out.append(id)
	return out

# ---------- people ----------

## Where everybody is, in squares of two tiles: asked many times a second by the animals.
func _scan_people() -> void:
	_cells.clear()
	keep_out.clear()
	if game == null or game.agents == null:
		return
	for l: Array in game.agents._everyone:
		for u: Agents.Unit in l:
			if u.gone or u.dead or u.node == null or not is_instance_valid(u.node) or not u.node.visible:
				continue
			var c := Vector2i(floori(u.pos.x * 0.5), floori(u.pos.y * 0.5))
			if not _cells.has(c):
				_cells[c] = []
			(_cells[c] as Array).append(u)
	# a feast's great scene: its people in a ring, and room around them
	if game.fest != null:
		for a: Festival.Act in game.fest.acts:
			if a.over or a.parts.size() < 3:
				continue
			var mid := Vector2.ZERO
			var n := 0
			for p: Festival.Part in a.parts:
				if p.u != null:
					mid += p.u.pos
					n += 1
			if n < 3:
				continue
			mid /= n
			var r := 0.0
			for p: Festival.Part in a.parts:
				if p.u != null:
					r = maxf(r, p.u.pos.distance_to(mid))
			keep_out.append([mid, minf(r, 6.0) + 1.5])

## The nearest of the people within r of a point (null: nobody). moving: only those on the move.
func person_near(p: Vector2, r: float, moving := false, slack := 0.0) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := r * r
	# (slack: people are sorted into their squares only now and then; one who has walked on since is still found)
	var c0 := Vector2i(floori((p.x - r - slack) * 0.5), floori((p.y - r - slack) * 0.5))
	var c1 := Vector2i(floori((p.x + r + slack) * 0.5), floori((p.y + r + slack) * 0.5))
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var l: Variant = _cells.get(Vector2i(cx, cy))
			if l == null:
				continue
			for u: Agents.Unit in l:
				var d := u.pos.distance_squared_to(p)
				if d < bd and (not moving or u.vel > 0.05):
					bd = d
					best = u
	return best

const BODY := 0.115       # as near as this to the middle of a person is inside them
const BODY_OUT := 0.135   # ...and this far is beside them
## Kinds that go on the ground, the bank, the mud or the water among people's feet.
const GROUND := ["bangau", "ibu_ayam", "itik", "kera", "pelanduk", "memerang", "biawak", "ketam", "belacak", "penyu", "pucung"]
## What one of them is doing while it is off the ground (a flap, a leap, a dive): nobody stands in its way then.
const ALOFT := ["up", "fly", "hop", "flit", "dart", "off", "leap", "dive", "skim", "hover", "plop", "out", "skip"]

## Whoever stands right on a point (null: nobody).
func _body_at(p: Vector2) -> Agents.Unit:
	return person_near(p, BODY, false, 0.7)

## Nobody small is ever drawn inside a person. One that somebody has come to stand on (set down there by a scene, or
## walking faster than it gives way) is out from under them in the same step: beside them, on the side that is free
## and on its own side of the water's edge. What it does about them after that is its own affair.
func _make_way(band: Band) -> void:
	if band.state == "up" or band.state == "away":
		return
	for c in band.all:
		if c.pose < 0 or c.state in ALOFT:
			continue
		var p := _flat(c.pos)
		var who := _body_at(p)
		if who == null:
			continue
		var away := p - who.pos
		away = away.normalized() if away.length_squared() > 0.000001 else Vector2.from_angle(c.ph * TAU)
		var wet := Terrain.water_dist(p.x, p.y) < 0.03
		var q := who.pos + away * BODY_OUT
		for turn: float in [0.0, 1.0, -1.0, 2.0, -2.0, PI]:
			var t := who.pos + away.rotated(turn) * BODY_OUT
			if (Terrain.water_dist(t.x, t.y) < 0.03) == wet and terrain.bars(t, 0.03).is_empty() and _body_at(t) == null \
					and (game == null or not game.grid.is_point_solid(Vector2i(floori(t.x), floori(t.y)))):
				q = t
				break
		var d := Vector3(q.x - c.pos.x, 0, q.y - c.pos.z)
		c.pos += d
		var mm := band.mms[c.pose].multimesh
		var xf := mm.get_instance_transform(c.k)
		xf.origin += d
		mm.set_instance_transform(c.k, xf)
		band.pushed += 1

## Inside a feast's scene?
func in_scene(p: Vector2) -> bool:
	for e: Array in keep_out:
		if (e[0] as Vector2).distance_to(p) < float(e[1]):
			return true
	return false

# ---------- the ground ----------

## Open ground where a small animal may be: dry, no trunk or stone, nothing built, clear of every wall, post and step.
func free_at(p: Vector2, wide := 3) -> bool:
	if p.x < 0.6 or p.y < 0.6 or p.x > Terrain.N - 0.6 or p.y > Terrain.N - 0.6:
		return false
	if Terrain.water_dist(p.x, p.y) < 0.12:
		return false
	var t := Vector2i(floori(p.x), floori(p.y))
	if terrain.tile(t.x, t.y) in [Terrain.ROCK, Terrain.WATER, Terrain.ORE, Terrain.CAVE, Terrain.GORGE]:
		return false
	if not terrain.bars(p, 0.1).is_empty():
		return false
	if game != null:
		var on: Game.Bld = game.occ.get(t)
		if on != null and on.id != "jalan":
			return false
		if game.grid.is_point_solid(t) or not game.agents._room_at(p, wide):
			return false
	return true

func ground_y(p: Vector2) -> float:
	return terrain.height(p.x, p.y)

## Open water a little way out from the bank (a river, a pond, a lake: not the sea), clear of bridges, boats and piers.
func calm_water(p: Vector2, deep := 0.25) -> bool:
	if p.x < 1.0 or p.y < 1.0 or p.x > Terrain.N - 1.0 or p.y > Terrain.SEA_Z - 1.5:
		return false
	var wd := Terrain.water_dist(p.x, p.y)
	if wd > -deep or Terrain.sea_w(p.x, p.y, wd) > 0.2:
		return false
	var f := Terrain.fall_at()
	if f.distance_to(p) < 3.0:
		return false   # (the pool under the falls is all foam)
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var t := Vector2i(floori(p.x), floori(p.y)) + d
		if terrain.bridge.has(t) or terrain.ferry.has(t) or (game != null and game.occ.has(t)):
			return false
	for s: Vector3 in terrain.snags:
		if Vector2(s.x, s.y).distance_to(p) < s.z + 0.4:
			return false
	return true

# ---------- drawing ----------

func _xf(c: Critter, s := 1.0, pitch := 0.0, roll := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, c.yaw)
	if pitch != 0.0:
		b = b * Basis(Vector3.RIGHT, pitch)
	if roll != 0.0:
		b = b * Basis(Vector3.BACK, roll)
	return Transform3D(b.scaled(Vector3(s, s, s)) if s != 1.0 else b, c.pos)

## Shows one of a band in a pose (-1: not at all).
func _show(band: Band, c: Critter, pose: int, xf := Transform3D.IDENTITY) -> void:
	if c.pose != pose:
		if c.pose >= 0:
			band.mms[c.pose].multimesh.set_instance_transform(c.k, GONE)
		c.pose = pose
	if pose >= 0:
		band.mms[pose].multimesh.set_instance_transform(c.k, xf)
		c.tilt = xf.basis.x.normalized().y

## Along the way it flies: a bird's frame at p, looking where it goes.
func _flying(p: Vector3, ahead: Vector3, s := 1.0, bank := 0.0) -> Transform3D:
	var d := ahead
	if d.length_squared() < 0.000001:
		d = Vector3.FORWARD
	d = d.normalized()
	if absf(d.y) > 0.92:
		d = (d + Vector3(0.3, 0, 0.3)).normalized()
	var b := Basis.looking_at(-d, Vector3.UP)
	if bank != 0.0:
		b = b * Basis(Vector3.BACK, bank)
	return Transform3D(b.scaled(Vector3(s, s, s)) if s != 1.0 else b, p)

const LEAN := 0.6          # radians: no bird or bat tips further over than this in a turn

## How far a flier leans into a turn, by its heading now and a moment later.
static func lean(d: Vector3, e: Vector3, much := 1.0) -> float:
	if Vector2(d.x, d.z).length_squared() < 1e-8 or Vector2(e.x, e.z).length_squared() < 1e-8:
		return 0.0
	return clampf(-angle_difference(atan2(d.x, d.z), atan2(e.x, e.z)) * much, -LEAN, LEAN)

const HEADS := 1.0         # above the ground: over the heads of people and what they carry there

## What a flier has to stay above at a place: the heads of people, a roof, a hill.
func below(p: Vector3) -> float:
	var y := maxf(ground_y(Vector2(p.x, p.z)), 0.0)
	var b: Game.Bld = game.occ.get(Vector2i(floori(p.x), floori(p.z))) if game != null else null
	if b != null and b.mesh != null and is_instance_valid(b.mesh) and b.mesh.mesh != null and not D.flat(b.id):
		return y + maxf(HEADS, b.mesh.mesh.get_aabb().end.y)
	return y + HEADS

## How high a bow from a to b has to rise to clear all that lies between the two (but for the climb and the landing themselves).
func clear_lift(a: Vector3, b: Vector3, lift: float, swirl: float, ph: float) -> float:
	var out := lift
	# (a long way is asked about every half tile, and nearer to its ends: a heron right across the kampung went through the
	# roof of a longhouse that stood between two of the eleven places looked at)
	var far := Vector2(a.x - b.x, a.z - b.z).length()
	var steps := maxi(10, ceili(far * 2.0))
	var end := minf(0.14, sqrt(0.3 / maxf(far, 0.1)))
	for k in steps + 1:
		var u := lerpf(end, 1.0 - end, float(k) / steps)
		var p := arc(a, b, u, 0.0, swirl, ph)
		if Vector2(p.x - a.x, p.z - a.z).length() > 0.5 and Vector2(p.x - b.x, p.z - b.z).length() > 0.5:
			out = maxf(out, (below(p) + 0.25 - p.y) / sin(u * PI))
	return minf(out, 6.0)

## From a to b through the air: up, a turn round and down again. u 0..1.
static func arc(a: Vector3, b: Vector3, u: float, lift: float, swirl: float, ph: float) -> Vector3:
	var e := u * u * (3.0 - 2.0 * u)
	var p := a.lerp(b, e)
	var s := sin(u * PI)
	p.y += lift * s
	if swirl > 0.0:
		var ang := ph * TAU + u * TAU
		p += Vector3(cos(ang) - cos(ph * TAU), 0, sin(ang) - sin(ph * TAU)) * swirl * s
	return p

func _note(band: Band, what: String, secs := 4.0) -> void:
	band.did[what] = int(band.did.get(what, 0)) + 1
	band.what = what
	band.stir = maxf(band.stir, secs)

# ---------- rings on the water ----------

func _make_rings() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = SmallArt.mesh("ring")
	mm.instance_count = RINGS
	_ring_t.resize(RINGS)
	_ring_at.resize(RINGS)
	_ring_size.resize(RINGS)
	for k in RINGS:
		_ring_t[k] = -1.0
		mm.set_instance_transform(k, GONE)
		mm.set_instance_color(k, Color(1, 1, 1, 0))
	_rings = MultiMeshInstance3D.new()
	_rings.multimesh = mm
	_rings.custom_aabb = AABB(Vector3(0, -1, 0), Vector3(Terrain.N, 2, Terrain.N))
	_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rings)

## A ring spreads on the water at p.
func ring(p: Vector3, size := 0.55, y := INF) -> void:
	var k := _ring_free
	_ring_free = (_ring_free + 1) % RINGS
	_ring_t[k] = 0.0
	_ring_at[k] = Vector3(p.x, Terrain.WATER_Y + 0.016 if y == INF else y, p.z)   # (y: the water of a paddy field lies higher)
	_ring_size[k] = size

func _run_rings(dt: float) -> void:
	var mm := _rings.multimesh
	var dim := 1.0 - 0.55 * sky.night
	for k in RINGS:
		if _ring_t[k] < 0.0:
			continue
		_ring_t[k] += dt
		var u := _ring_t[k] / RING_SECS
		if u >= 1.0:
			_ring_t[k] = -1.0
			mm.set_instance_transform(k, GONE)
			continue
		var s := _ring_size[k] * (0.15 + 0.85 * sqrt(u))
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(s, 1, s)), _ring_at[k]))
		mm.set_instance_color(k, Color(0.9, 0.96, 1.0, (1.0 - u * u) * 0.9 * dim))

# ---------- where each kind can be ----------

## Looks the land over: once for what the land itself gives (water, banks), and again whenever something has been
## built or pulled down, for what stands on it (roofs, paddies).
func _survey() -> void:
	var first := (bands["ikan"] as Band).spots.is_empty() and _blds < 0
	if first:
		_survey_water()
		_survey_land()
	var n := game.blds.size() if game != null else 0
	var sig := n
	if game != null:
		for b in game.blds:
			sig = (sig * 31 + b.i * 7 + b.j * 13 + b.lvl + int(b.rot * 10.0) + b.uid * 3) % 1000003
	if sig != _blds or first:
		_blds = sig
		_survey_built()

## Still and running fresh water for the fish, posts for the kingfisher, trees on the bank for the fireflies.
func _survey_water() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711 + _site
	var fish: Array = []
	var posts: Array = []
	var trees: Array = []
	for k in 2600:
		var p := Vector2(rng.randf_range(1.5, Terrain.N - 1.5), rng.randf_range(2.0, Terrain.SEA_Z - 1.5))
		var wd := Terrain.water_dist(p.x, p.y)
		if wd < -0.3 and fish.size() < 60 and calm_water(p, 0.3):
			fish.append(Vector3(p.x, Terrain.WATER_Y, p.y))
		elif wd < -0.1 and wd > -0.28 and posts.size() < 24 and calm_water(p, 0.1) and _bank_dir(p) != Vector2.ZERO:
			var ok := true
			for e: Array in posts:
				if Vector2(e[0].x, e[0].z).distance_to(p) < 2.2:
					ok = false
			if ok:
				var out := -_bank_dir(p)   # towards the open water
				var w := p + out * 0.75
				if calm_water(w, 0.3):
					posts.append([Vector3(p.x, Terrain.WATER_Y, p.y), Vector3(w.x, Terrain.WATER_Y, w.y), rng.randf() * TAU])
		elif wd > 0.15 and wd < 0.9 and trees.size() < 40 and Terrain.has_river() and Terrain.river_dist(p.x, p.y) < 1.0 and p.y > Terrain.SEA_Z - Terrain.LAND * 0.75 and free_at(p):
			trees.append(Vector3(p.x, maxf(ground_y(p), 0.0), p.y))
	(bands["ikan"] as Band).spots = fish
	(bands["raja_udang"] as Band).spots = posts
	_plant_posts(bands["raja_udang"])
	(bands["kelip"] as Band).spots = _spread(trees, 3.0, 9)

## The way to the nearest dry land from a point on the water (zero: none within a tile).
func _bank_dir(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := -99.0
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		var wd := Terrain.water_dist(p.x + d.x * 0.5, p.y + d.y * 0.5)
		if wd > bd:
			bd = wd
			best = d
	return best if bd > 0.05 else Vector2.ZERO

## Some of the points, none nearer to another than `apart`.
func _spread(pts: Array, apart: float, most: int) -> Array:
	var out: Array = []
	for p: Vector3 in pts:
		var ok := true
		for q: Vector3 in out:
			if Vector2(p.x - q.x, p.z - q.z).length() < apart:
				ok = false
				break
		if ok:
			out.append(p)
			if out.size() >= most:
				break
	return out

## What has been built: roofs for the doves and the swallows, bunds for the egrets, ripe rice for the munias, paddy
## water for the dragonflies, yards for the hen and her chicks.
func _survey_built() -> void:
	var roofs: Array = []
	var fields: Array = []
	var rice: Array = []
	var yards: Array = []
	var hovers: Array = _hovers.duplicate()
	if game != null:
		for b in game.blds:
			if not stands(b):
				continue
			if b.id in ["rumah", "rumah_panjang", "gudang"] and roofs.size() < 14:
				var pts := _roof(b)
				if pts.size() >= 3:   # (a small house has room for three on its ridge: the rest stay away)
					roofs.append([b, pts])
			elif b.id == "sawah" and fields.size() < 8:
				var xf := b.node.transform
				var pts := PackedVector3Array()
				for q: Vector3 in BUND:
					pts.append(xf * q)
				fields.append([b, pts])
				var in_it := PackedVector3Array()   # the middles of the four plots, the scarecrow's two shoulders, the middle
				for r: Rect2 in Paddy.PLOTS:
					in_it.append(xf * Vector3(r.get_center().x, 0.27, r.get_center().y))
				in_it.append(xf * Vector3(0.43, 0.597, 2.355))
				in_it.append(xf * Vector3(0.81, 0.597, 2.285))
				in_it.append(xf * Vector3(1.5, 0.3, 1.5))
				rice.append([b, in_it])
				hovers.append([xf * Vector3(1.93, 0.38, 0.77), 0.5, true])
				hovers.append([xf * Vector3(1.11, 0.38, 2.2), 0.5, true])
			if b.id == "rumah" and yards.size() < 24:
				var door := game.door(b)
				for k in 5:
					var q := door + Vector2.from_angle(k * 1.3 + b.i * 0.7) * (0.9 + 0.35 * k)
					if free_at(q) and not game.occ.has(Vector2i(floori(q.x), floori(q.y))) and _clear(door, q):
						yards.append([Vector3(q.x, ground_y(q), q.y), Vector3(door.x, ground_y(door), door.y)])
	var hens: Band = bands["ibu_ayam"]
	var yard: Variant = hens.spots[hens.at] if hens.at >= 0 and hens.at < hens.spots.size() else null
	hens.spots = yards
	if yard != null:   # (the yard she is in keeps its number; or it has gone with its house, and she with it)
		hens.at = yards.size()
		for k in yards.size():
			if (yards[k][0] as Vector3).distance_to((yard as Array)[0]) < 0.05:
				hens.at = k
	(bands["pepatung"] as Band).spots = hovers
	for e: Array in [["tekukur", roofs], ["bangau", fields], ["layang", roofs], ["pipit", rice]]:
		var band: Band = bands[e[0]]
		var on: Game.Bld = band.spots[band.at][0] if band.at >= 0 and band.at < band.spots.size() else null
		var to: Game.Bld = band.spots[band.next][0] if band.next >= 0 and band.next < band.spots.size() else null
		band.spots = e[1]
		var at := -1
		var next := -1
		for k in band.spots.size():
			if band.spots[k][0] == on:
				at = k
			if band.spots[k][0] == to:
				next = k
		if band.state == "up":
			band.next = next   # (the roof they were making for has gone: away, and back another time)
		elif band.state == "sit":
			band.at = at
			if at < 0:   # the roof or the field they were on has gone: up and off to another
				_flush(band, "moved")

## Where an egret stands on the bunds of a paddy, in the field's own frame: along the left and the back, away from
## the lane the buffalo walks, the hut and the places of the farmers. Three stretches (from, to): one to a bird.
const BUND: Array[Vector3] = [Vector3(0.09, 0.09, 0.4), Vector3(0.09, 0.09, 1.25), Vector3(0.5, 0.09, 0.09), Vector3(1.9, 0.09, 0.09), Vector3(0.09, 0.09, 1.72), Vector3(0.09, 0.09, 2.6)]

## Where birds can sit on a building's roof: the highest broad part of its mesh (the ridge), not a finial or a pole.
## The mesh is looked at once (in its own frame) and the answer kept.
func _roof(b: Game.Bld) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mi := b.mesh
	if mi == null or not is_instance_valid(mi) or mi.mesh == null or not mi.is_inside_tree():
		return out
	var m := mi.mesh
	if not _roofs.has(m):
		_roofs[m] = _ridge(m)
	var xf := mi.global_transform
	for p: Vector3 in _roofs[m]:
		out.append(xf * p)
	return out

const RIDGE_CELL := 0.03

## The ridge of a mesh: its triangles near the top are drawn into a small height map, and the highest cells that have
## neighbours as high as themselves along some line are taken, a hand apart.
static func _ridge(m: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	var box := m.get_aabb()
	if box.size.y < 0.4:
		return out
	var tris: Array = []   # [a, b, c] of the upper part
	var from := box.end.y - maxf(0.35, box.size.y * 0.3)
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		if idx == null or (idx as PackedInt32Array).is_empty():
			continue
		var ix: PackedInt32Array = idx
		for k in range(0, ix.size() - 2, 3):
			var a := v[ix[k]]
			var c := v[ix[k + 1]]
			var d := v[ix[k + 2]]
			if maxf(a.y, maxf(c.y, d.y)) < from:
				continue
			var nrm := (c - a).cross(d - a)
			if absf(nrm.y) < 0.2 * nrm.length():
				continue   # (a wall, a post: nothing to sit on)
			tris.append([a, c, d])
	var w := int(box.size.x / RIDGE_CELL) + 1
	var d2 := int(box.size.z / RIDGE_CELL) + 1
	var h := PackedFloat32Array()
	h.resize(w * d2)
	h.fill(-99.0)
	for t: Array in tris:
		var a: Vector3 = t[0]
		var c: Vector3 = t[1]
		var e: Vector3 = t[2]
		var x0 := int((minf(a.x, minf(c.x, e.x)) - box.position.x) / RIDGE_CELL)
		var x1 := int((maxf(a.x, maxf(c.x, e.x)) - box.position.x) / RIDGE_CELL)
		var z0 := int((minf(a.z, minf(c.z, e.z)) - box.position.z) / RIDGE_CELL)
		var z1 := int((maxf(a.z, maxf(c.z, e.z)) - box.position.z) / RIDGE_CELL)
		var den := (c.z - e.z) * (a.x - e.x) + (e.x - c.x) * (a.z - e.z)
		if absf(den) < 0.0000001:
			continue
		for cz in range(maxi(z0, 0), mini(z1, d2 - 1) + 1):
			var pz := box.position.z + (cz + 0.5) * RIDGE_CELL
			for cx in range(maxi(x0, 0), mini(x1, w - 1) + 1):
				var px := box.position.x + (cx + 0.5) * RIDGE_CELL
				var l1 := ((c.z - e.z) * (px - e.x) + (e.x - c.x) * (pz - e.z)) / den
				var l2 := ((e.z - a.z) * (px - e.x) + (a.x - e.x) * (pz - e.z)) / den
				var l3 := 1.0 - l1 - l2
				if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
					continue
				var y := l1 * a.y + l2 * c.y + l3 * e.y
				if y > h[cz * w + cx]:
					h[cz * w + cx] = y
	# cells that are a top (nothing higher close by) and part of something broad (not a spike)
	var cand: Array = []
	for cz in range(2, d2 - 2):
		for cx in range(2, w - 2):
			var y := h[cz * w + cx]
			if y < from:
				continue
			var top := true
			var along := 0
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var q := h[(cz + dz) * w + cx + dx]
					if q > y + 0.004:
						top = false
					if q > y - 0.02 and (dx != 0 or dz != 0):
						along += 1
			if top and along >= 3:
				cand.append(Vector3(box.position.x + (cx + 0.5) * RIDGE_CELL, y, box.position.z + (cz + 0.5) * RIDGE_CELL))
	cand.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y > q.y)
	for p: Vector3 in cand:
		if not out.is_empty() and p.y < out[0].y - 0.1:
			break
		var ok := true
		for q in out:
			if Vector2(p.x - q.x, p.z - q.z).length() < 0.24:
				ok = false
				break
		if ok:
			out.append(p)
			if out.size() >= 8:
				break
	return out

# ---------- birds that sit together and fly up together ----------

## Sends a band up: to another of its spots (to: that one), or away for good (next = -1) when it is no longer wanted.
func _flush(band: Band, why: String, to := -2) -> void:
	var n := band.spots.size()
	band.next = -1
	if to > -2:
		band.next = to   # (the caller knows where)
	elif band.want and n > 0:
		band.next = _rng.randi() % n
		if band.next == band.at and n > 1:
			band.next = (band.next + 1 + _rng.randi() % (n - 1)) % n
	band.state = "up"
	band.t = 0.0
	for c in band.all:
		c.from = c.pos
		c.state = "up"
		c.n = -1
		c.t = -_rng.randf() * 0.5   # not all in the same instant
	if why != "":
		_note(band, why, 5.0)

## Somewhere off the land to come from and go to: over the forest in the north.
func _afar(near: Vector3) -> Vector3:
	return Vector3(clampf(near.x + _rng.randf_range(-8.0, 8.0), 2.0, Terrain.N - 2.0), 7.0, maxf(near.z - 14.0, -3.0))

## The birds of a band in the air, each along its own bow from where it sat to where it will sit (`perch`: the place
## of each at the spot they are going to). True when all are down.
func _in_air(band: Band, dt: float, fly_pose: int, perch: Callable, speed: float, lift: float, swirl: float, s := 1.0) -> bool:
	var down := true
	for c in band.all:
		if c.state != "up":
			continue
		c.t += dt
		if c.t < 0.0:
			down = false
			continue
		if c.n == -1:   # just off: where to, and how long it takes
			c.to = perch.call(c) if band.next >= 0 else Vector3.INF
			c.off = c.to == Vector3.INF   # (nowhere to go, or no room for it there: off over the forest)
			if c.off:
				c.to = _afar(c.from)
			c.n = -2
			c.over = clear_lift(c.from, c.to, lift, swirl, c.ph)
			c.wait = maxf(1.2, (c.from.distance_to(c.to) + c.over - lift) / speed + swirl * 2.0)
		var u := c.t / c.wait
		if u >= 1.0:
			c.pos = c.to
			c.state = "away" if c.off else "sit"
			c.n = 0
			c.t = 0.0
			c.wait = _rng.randf_range(1.0, 5.0)
			c.yaw = _rng.randf() * TAU
			c.aux = Vector3(0, c.yaw, 0)
			if c.off:
				_show(band, c, -1)
			continue
		down = false
		var p := arc(c.from, c.to, u, c.over, swirl, c.ph)
		var q := arc(c.from, c.to, minf(u + 0.02, 1.0), c.over, swirl, c.ph)
		c.pos = p
		_show(band, c, fly_pose, _flying(p, q - p, s, lean(q - p, arc(c.from, c.to, minf(u + 0.04, 1.0), c.over, swirl, c.ph) - q, 3.0) * smoothstep(1.0, 0.9, u) if swirl > 0.0 else 0.0))
	return down

## Comes in from afar to one of its spots.
func _arrive(band: Band, to := -1) -> void:
	band.at = -1
	band.next = to if to >= 0 else _rng.randi() % band.spots.size()
	band.state = "up"
	band.t = 0.0
	var from := _afar(_spot_mid(band, band.next))
	for c in band.all:
		c.from = from + Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.4, 0.4), _rng.randf_range(-1.0, 1.0))
		c.pos = c.from
		c.state = "up"
		c.n = -1
		c.t = -_rng.randf() * 0.8

func _spot_mid(band: Band, k: int) -> Vector3:
	var e: Variant = band.spots[k]
	if e is Vector3:
		return e
	var first: Variant = (e as Array)[0]
	if first is Vector3:
		return first
	var pts: PackedVector3Array = (e as Array)[1]
	return pts[pts.size() / 2]

# ---------- the kinds ----------

## Tekukur on a roof ridge: they sit, turn about, bob and preen; when somebody comes walking under the eaves, and
## now and then for no reason at all, they clap up together, wheel round and come down on another roof.
func _doves(band: Band, dt: float) -> void:
	if band.state == "away":
		if band.want:
			_arrive(band)
		return
	if band.state == "up":
		var perch := func(c: Critter) -> Vector3:
			var pts: PackedVector3Array = band.spots[band.next][1]
			return pts[c.k] if c.k < pts.size() else Vector3.INF
		if band.next >= band.spots.size():
			band.next = -1
		if _in_air(band, dt, 1, perch, 2.6, 1.1, 0.9):
			band.at = band.next
			band.state = "sit" if band.at >= 0 else "away"
			band.wait = _rng.randf_range(25.0, 60.0)
			band.t = 0.0
		return
	if band.at >= band.spots.size():
		_flush(band, "moved")
		return
	band.wait -= dt
	var mid := _spot_mid(band, band.at)
	var who := person_near(Vector2(mid.x, mid.z), 0.9, true) if band.t > 12.0 else null
	if not band.want or band.wait <= 0.0 or who != null:
		_flush(band, "flush" if who != null else ("leave" if not band.want else "wheel"))
		return
	band.t += dt
	for c in band.all:
		if c.state != "sit":
			continue
		c.t += dt
		c.wait -= dt
		if c.wait <= 0.0:   # a turn on the ridge, then a bob or a preen
			c.wait = _rng.randf_range(2.0, 7.0)
			c.aux.y = c.yaw + _rng.randf_range(-1.6, 1.6)
			c.n = _rng.randi() % 3
			c.t = 0.0
			_note(band, ["turn", "bob", "preen"][c.n], 0.0)
		c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 5.0)) if c.aux.y != 0.0 else c.yaw
		var bob := 0.0
		var roll := 0.0
		if c.n == 1 and c.t < 1.6:
			bob = 0.45 * maxf(0.0, sin(c.t * 9.0))        # the cooing bow
		elif c.n == 2 and c.t < 2.0:
			roll = 0.5 * sin(minf(c.t, 2.0) * PI * 0.5) * sin(c.t * 7.0)   # a beak under the wing
		_show(band, c, 0, _xf(c, 1.0, bob, roll))

## Egrets in a paddy: each keeps to a stretch of bund, stands, steps along it and stabs at the mud; while the buffalo
## ploughs they are down in the furrow behind the plough; they lift off together when somebody comes close, and
## come down in another field.
func _egrets(band: Band, dt: float) -> void:
	if band.state == "away":
		if band.want:
			_arrive(band)
		return
	if band.state == "up":
		var perch := func(c: Critter) -> Vector3:
			var run: PackedVector3Array = band.spots[band.next][1]
			return run[(c.k % 3) * 2].lerp(run[(c.k % 3) * 2 + 1], c.ph)
		if band.next >= band.spots.size():
			band.next = -1
		if _in_air(band, dt, 2, perch, 2.2, 1.0, 0.7):
			band.at = band.next
			band.state = "sit" if band.at >= 0 else "away"
			band.wait = _rng.randf_range(50.0, 110.0)
			band.t = 0.0
			for c in band.all:
				c.aux = c.pos
		return
	if band.at >= band.spots.size():
		_flush(band, "moved")
		return
	var b: Game.Bld = band.spots[band.at][0]
	var run: PackedVector3Array = band.spots[band.at][1]
	if not stands(b):   # the field has been pulled down under them: up and off to another
		_flush(band, "moved")
		return
	band.wait -= dt
	band.t += dt
	var plough: Kerbau = null
	if is_inside_tree():
		if clock - _kerbau_t > 1.0 or clock < _kerbau_t:
			_kerbau_t = clock
			_kerbau = get_tree().get_nodes_in_group("kerbau")
		for kb: Variant in _kerbau:
			var ox := _buffalo(kb)
			if ox != null and ox.b == b and ox.pulling():
				plough = ox
	var scare := false
	if plough == null and band.t > 10.0:
		for c in band.all:
			if person_near(Vector2(c.pos.x, c.pos.z), 0.5, true) != null:
				scare = true
	if not band.want or band.wait <= 0.0 or scare:
		_flush(band, "flush" if scare else ("leave" if not band.want else "wheel"))
		return
	for c in band.all:
		c.t += dt
		if c.state == "hop":   # a flap and a glide over the rice, to the furrow or back to the bund
			var u := c.t / 1.1
			if u >= 1.0:
				c.state = "sit"
				c.pos = c.to
				c.t = 0.0
			else:
				var p := arc(c.from, c.to, u, 0.35, 0.0, 0.0)
				var q := arc(c.from, c.to, minf(u + 0.03, 1.0), 0.35, 0.0, 0.0)
				c.pos = p
				_show(band, c, 2, _flying(p, q - p))
			continue
		c.wait -= dt
		var a := run[(c.k % 3) * 2]
		var e := run[(c.k % 3) * 2 + 1]
		var goal := c.aux
		var pace := 0.12
		if plough != null and c.n == 8:   # it has made way for the ploughman: on the bund for a moment
			goal = c.pos
			if c.wait <= 0.0:
				c.n = 0
		elif plough != null:   # in the furrow behind the plough and the ploughman, one after the other
			var w := plough.where() - plough.heading() * (1.15 + 0.32 * c.k) + plough.heading().orthogonal() * (0.2 if c.k % 2 == 0 else -0.18)
			var in_it := b.node.transform.affine_inverse() * Vector3(w.x, 0, w.y)
			var plot: Rect2 = Paddy.PLOTS[1].grow(-0.1)   # (the plot that is ploughed)
			goal = b.node.transform * Vector3(clampf(in_it.x, plot.position.x, plot.end.x), 0.04, clampf(in_it.z, plot.position.y, plot.end.y))
			pace = 0.45
			if person_near(Vector2(c.pos.x, c.pos.z), 0.3) != null:   # the ploughman turns back on it: up onto the bund
				c.n = 8
				c.wait = 5.0
				c.state = "hop"
				c.from = c.pos
				c.to = a.lerp(e, c.ph)
				c.t = 0.0
				_note(band, "hop", 2.0)
				continue
			if person_near(Vector2(goal.x, goal.z), 0.3) != null:
				goal = c.pos
			if c.n != 9:
				c.n = 9
				_note(band, "plough", 8.0)
		elif c.n == 9 or c.n == 8:   # the ploughing is over: back up onto the bund
			c.n = 0
			c.aux = a.lerp(e, c.ph)
			goal = c.aux
		elif c.wait <= 0.0:   # a few steps along the bund, or a stab at the mud
			c.wait = _rng.randf_range(2.5, 7.0)
			c.n = _rng.randi() % 3
			c.t = 0.0
			if c.n == 2:
				var along := clampf((c.pos - a).dot(e - a) / (e - a).length_squared() + _rng.randf_range(-0.45, 0.45), 0.0, 1.0)
				c.aux = a.lerp(e, along)
				goal = c.aux
			_note(band, ["stand", "peck", "step"][c.n], 0.0)
		if plough == null:
			for kb: Variant in _kerbau:   # the buffalo comes to stand where it is: a flap to the other end of its bund
				var ox := _buffalo(kb)
				if ox == null or ox.where().distance_to(Vector2(c.pos.x, c.pos.z)) > 0.34:
					continue
				var w: Vector2 = ox.where()
				var far := a if _flat(a).distance_to(w) > _flat(e).distance_to(w) else e
				if _flat(far).distance_to(w) > 0.45:
					c.aux = far
					goal = far
					c.state = "hop"
					c.from = c.pos
					c.to = far
					c.t = 0.0
					_note(band, "hop", 2.0)
			if c.state == "hop":
				continue
		var flat := Vector2(goal.x - c.pos.x, goal.z - c.pos.z)
		if flat.length() > 0.75:
			c.state = "hop"
			c.from = c.pos
			c.to = goal
			c.t = 0.0
			_note(band, "hop", 2.0)
			continue
		var walking := flat.length() > 0.02
		if walking and plough != null and person_near(Vector2(c.pos.x, c.pos.z) + flat.normalized() * 0.12, 0.16) != null:
			walking = false   # (somebody stands in the way: it waits)
		if walking:
			c.pos += Vector3(flat.x, 0, flat.y).normalized() * minf(flat.length(), pace * dt)
			c.pos.y = move_toward(c.pos.y, goal.y, dt * 0.3)
			c.yaw = lerp_angle(c.yaw, atan2(flat.x, flat.y), minf(1.0, dt * 6.0))
		elif c.n == 2:
			c.n = 0
		var peck := (c.n == 1 and c.t < 1.3 and fmod(c.t, 0.65) < 0.4) or (plough != null and fmod(clock * 0.7 + c.ph * 3.0, 2.2) < 0.5)
		var bob := absf(sin(clock * 9.0 + c.ph * 6.0)) * 0.012 if walking else 0.0   # a lift with each step
		_show(band, c, 1 if peck else 0, Transform3D(Basis(Vector3.UP, c.yaw), c.pos + Vector3(0, bob, 0)))

## Fish rising: a ring spreads where one has taken an insect, and now and then one leaps clear of the water.
## Where people stand at the bank or wade, the fish keep away.
func _fish(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.state = "on"
		band.wait = 1.0
	var busy := false
	for c in band.all:
		if c.state != "leap":
			continue
		busy = true
		c.t += dt
		var u := c.t / 0.75
		if u >= 1.0:
			c.state = "away"
			_show(band, c, -1)
			ring(c.to, 0.7)
			continue
		var p := c.from.lerp(c.to, u) + Vector3.UP * (0.3 * sin(u * PI) - 0.03)
		c.pos = p
		var dir := c.to - c.from
		c.yaw = atan2(dir.x, dir.z)
		# on its side in the mesh: turned upright, the nose along the bow of the leap
		_show(band, c, 0, Transform3D(Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, -cos(u * PI) * 1.1) * Basis(Vector3.BACK, PI * 0.5), p))
	band.wait -= dt
	if band.wait > 0.0:
		return
	if not band.want:
		if not busy:
			band.state = "away"
		return
	band.wait = _rng.randf_range(1.6, 5.0) * (0.6 if hour() != "day" else 1.0) * (1.6 if low else 1.0)
	var p := _water_in_view(band.spots)
	if p == Vector3.INF or person_near(Vector2(p.x, p.z), 1.1) != null:
		return
	if _rng.randf() < 0.3:
		for c in band.all:
			if c.state == "away":
				var a := _rng.randf() * TAU
				var q := p + Vector3(cos(a), 0, sin(a)) * 0.34
				if Terrain.water_dist(q.x, q.z) < -0.15:
					c.state = "leap"
					c.t = 0.0
					c.from = p
					c.to = q
					ring(p, 0.4)
					_note(band, "leap", 3.0)
					band.at = band.spots.find(p)
				return
	ring(p, _rng.randf_range(0.4, 0.75))
	band.at = band.spots.find(p)
	_note(band, "rise", 2.0)

## One of the water places that the picture shows (any, when none is in it or nobody is looking).
func _water_in_view(spots: Array) -> Vector3:
	if spots.is_empty():
		return Vector3.INF
	if rig != null and rig.zoom < FAR:
		var reach := rig.zoom * 0.9 + 1.0
		for k in 8:
			var p: Vector3 = spots[_rng.randi() % spots.size()]
			if absf(p.x - rig.target.x) < reach and absf(p.z - rig.target.z) < reach:
				return p
	return spots[_rng.randi() % spots.size()]

## The kingfisher: on its post it bobs and looks down; it dives, comes back with a fish and swallows it; and it is
## off to its other post when somebody comes along the bank.
func _kingfisher(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.props.is_empty():
		return
	if band.state == "away":
		if not band.want:
			return
		band.at = 0
		c.from = _afar(band.props[0].position)
		c.to = _top(band, 0)
		c.state = "fly"
		c.t = 0.0
		band.state = "on"
	c.t += dt
	match c.state:
		"sit", "fish":
			c.pos = _top(band, band.at)
			c.wait -= dt
			var e: Array = band.spots[_post(band, band.at)]
			var water: Vector3 = e[1]
			c.yaw = lerp_angle(c.yaw, atan2(water.x - c.pos.x, water.z - c.pos.z) + 0.5 * sin(clock * 0.4), minf(1.0, dt * 4.0))
			var bob := 0.25 * maxf(0.0, sin(clock * 5.0)) if fmod(clock + c.ph * 5.0, 6.0) < 1.2 else 0.0
			# Settle on the post, dip the catch and tip the bill up to swallow.
			if c.state == "fish" or (c.n == 1 and c.t < 3.45):
				bob = 0.18 * Anim.hill(c.t, 0.0, 0.12, 0.18, 0.43) + 0.22 * Anim.hill(c.t, 2.1, 2.4, 2.48, 2.75)
				bob -= 0.49 * Anim.hill(c.t, 2.57, 2.94, 3.07, 3.45)
			_show(band, c, 1 if c.state == "fish" else 0, _xf(c, 1.0, bob))
			if c.state == "fish" and c.t > 3.0:
				c.state = "sit"
				c.n = 1   # finishing the swallow
				_note(band, "swallow", 0.0)
			var who := person_near(Vector2(c.pos.x, c.pos.z), 1.3, true)
			if not band.want or (who != null and c.t > 3.0 and band.props.size() > 1):
				c.from = c.pos
				c.state = "fly"
				c.t = 0.0
				if band.want:
					band.at = 1 - band.at
					c.to = _top(band, band.at)
					_note(band, "flit", 4.0)
				else:
					band.at = -1
					c.to = _afar(c.pos)
			elif c.wait <= 0.0 and c.state == "sit":
				c.wait = _rng.randf_range(9.0, 22.0)
				if person_near(Vector2(water.x, water.z), 1.0) == null:
					c.state = "dive"
					c.t = 0.0
					c.from = c.pos
					c.to = water
					_note(band, "dive", 5.0)
		"dive":
			var u := c.t / 1.5
			if u >= 1.0:
				c.state = "fish"
				c.t = 0.0
				c.pos = c.from
			elif u < 0.4:   # down like a dart
				var q := u / 0.4
				c.pos = c.from.lerp(c.to, q * q) + Vector3.UP * 0.12 * sin(q * PI)
				_show(band, c, 2, _flying(c.pos, c.to - c.from + Vector3.DOWN * q))
				if u + dt / 1.5 >= 0.4:
					ring(c.to, 0.6)
			elif u < 0.52:   # under
				_show(band, c, -1)
			else:
				var q := (u - 0.52) / 0.48
				c.pos = c.to.lerp(c.from, q) + Vector3.UP * 0.25 * sin(q * PI)
				_show(band, c, 2, _flying(c.pos, c.from - c.to + Vector3.UP * (1.0 - q)))
		"fly":
			var secs := maxf(1.2, c.from.distance_to(c.to) / 3.2)
			var u := c.t / secs
			if u >= 1.0:
				if band.at < 0:
					c.state = "away"
					band.state = "away"
					_show(band, c, -1)
				else:
					c.state = "sit"
					c.t = 0.0
					c.wait = _rng.randf_range(4.0, 10.0)
					c.n = 0
					c.pos = c.to
				return
			var p := arc(c.from, c.to, u, 0.25, 0.0, 0.0)
			var q := arc(c.from, c.to, minf(u + 0.02, 1.0), 0.25, 0.0, 0.0)
			c.pos = p
			_show(band, c, 2, _flying(p, q - p))

## The kingfisher's two posts stand in the water whether it is out or not.
func _plant_posts(band: Band) -> void:
	for k in mini(2, band.spots.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = SmallArt.mesh("stake")
		var e: Array = band.spots[_post(band, k)]
		mi.position = e[0]
		mi.rotation.y = float(e[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		band.props.append(mi)

## Which of the water's posts is this band's k-th: two that are some way apart, near the middle of the land.
func _post(band: Band, k: int) -> int:
	if band.next < 0:   # chosen once: the one nearest the palace, and its nearest neighbour
		var s: Dictionary = Terrain.site()
		var heart := Vector3(float(s["istana"][0]) + 2.0, 0, float(s["istana"][1]) + 3.0)
		var bd := 1e9
		for i in band.spots.size():
			var d: float = (band.spots[i][0] as Vector3).distance_to(heart)
			if d < bd:
				bd = d
				band.next = i
		bd = 1e9
		band.wait = band.next
		for i in band.spots.size():
			var d: float = (band.spots[i][0] as Vector3).distance_to(band.spots[band.next][0])
			if i != band.next and d < bd:
				bd = d
				band.wait = i
	return band.next if k == 0 else int(band.wait)

func _top(band: Band, k: int) -> Vector3:
	var n := band.props[mini(k, band.props.size() - 1)]
	return n.transform * SmallArt.STAKE_TOP

## Kelip-kelip: at night the fireflies of a riverside tree flash together, all the trees in one time; now and then
## the trees answer one another for a while. They go dark when people come close, and light up again when it is quiet.
func _kelip(band: Band, dt: float) -> void:
	const EACH := 46
	if band.props.is_empty():
		var n := mini(count_of("kelip"), band.spots.size())
		for k in n:
			var mid: Vector3 = band.spots[k]
			var crown := Vector3(0.5, 0.75, 1.0)   # half width, half height, height of the middle
			var tile := Vector2i(floori(mid.x), floori(mid.z))
			for e: Array in terrain._measure_crowns(tile.y * Terrain.N + tile.x):
				mid = Vector3(e[0].x, mid.y, e[0].y)
				crown = Vector3(minf(float(e[1]), 0.8), (float(e[2]) - float(e[3])) * 0.3, float(e[3]) + (float(e[2]) - float(e[3])) * 0.62)
				break
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = SmallArt.mesh("glow")
			mm.instance_count = EACH / 2 if low else EACH
			for i in mm.instance_count:
				var a := _rng.randf() * TAU
				var r := _rng.randf_range(0.8, 1.12)   # (on the outside of the crown, where they can be seen)
				var y := _rng.randf_range(-1.0, 1.0)
				var p := Vector3(cos(a) * r * crown.x * sqrt(1.0 - y * y * 0.6), crown.z + y * crown.y, sin(a) * r * crown.x * sqrt(1.0 - y * y * 0.6))
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.6, 1.0)), p))
				mm.set_instance_color(i, Color(1, 1, 1, _rng.randf_range(0.55, 1.0)))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = Vector3(mid.x, mid.y, mid.z)
			mi.material_override = SmallArt.glow().duplicate()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			mi.set_meta(&"lit", 0.0)
			add_child(mi)
			band.props.append(mi)
	if band.state == "away":
		if not band.want:
			return
		band.state = "on"
	var night := smoothstep(0.55, 0.9, sky.night)
	var beat := pow(maxf(0.0, sin(clock * TAU / 0.95)), 3.0)   # short flashes, all in one time
	var any := false
	band.wait -= dt
	if band.wait <= 0.0:   # for a while the trees answer one another, each flashing in the other's dark
		band.wait = _rng.randf_range(22.0, 40.0)
		band.t = 7.0
		_note(band, "answer", 7.0)
	band.t = maxf(0.0, band.t - dt)
	var off := pow(maxf(0.0, sin(clock * TAU / 0.95 + PI)), 3.0)
	for mi: MultiMeshInstance3D in band.props:
		var quiet := person_near(Vector2(mi.position.x, mi.position.z), 1.5, true) == null
		var lit: float = move_toward(float(mi.get_meta(&"lit")), night if band.want and quiet else 0.0, dt * (0.25 if quiet else 1.5))
		if not quiet and float(mi.get_meta(&"lit")) > 0.5:
			_note(band, "dark", 0.0)
		mi.set_meta(&"lit", lit)
		mi.visible = lit > 0.01
		if mi.visible:
			any = true
			var mine := off if band.t > 0.0 and band.props.find(mi) % 2 == 1 else beat
			(mi.material_override as StandardMaterial3D).albedo_color = Color(1.9, 2.1, 0.7, lit * (0.12 + 0.88 * mine))
			mi.position.y = float(band.spots[band.props.find(mi)].y) + 0.03 * sin(clock * 0.6 + mi.position.x)
	if any and beat > 0.9:
		_note(band, "flash", 2.0)
	if not any and not band.want:
		band.state = "away"

# ---------- the land, looked over once ----------

var _crown := {}   # mesh of a tree -> [how high its leaves begin, how far they reach from the trunk down there]

## How high above its foot the trunk of a tile's tree stands in plain view: up to where its own crown comes between
## it and an eye that looks down from the side (0: not known).
func _bare(key: int) -> float:
	var e: Array = terrain._timber.get(key, [])
	if e.size() < 5:
		return 0.0
	var mm: MultiMesh = (e[4] as Array)[0]
	var m: Mesh = terrain._woods[mm][0] if terrain._woods.has(mm) else mm.mesh   # (the whole tree, not its far view)
	if not _crown.has(m):
		var ys := PackedFloat32Array()
		var leaves: Array[PackedVector3Array] = []
		for q in m.get_surface_count():
			if m.surface_get_material(q) in [MB.mat_leaf, MB.mat_leaf_see, MB.mat_crown, MB.mat_crown_see]:
				var v: PackedVector3Array = m.surface_get_arrays(q)[Mesh.ARRAY_VERTEX]
				leaves.append(v)
				for p in v:
					ys.append(p.y)
		var low := 0.0
		var reach := 0.0
		if ys.size() >= 20:
			ys.sort()
			@warning_ignore("integer_division")
			low = ys[ys.size() / 20]   # (one sprig that hangs lower is not the crown)
			var mid: Vector2 = terrain._girth[m][0] if terrain._girth.has(m) else Vector2.ZERO
			for v in leaves:
				for p in v:
					if p.y < low + (ys[-1] - low) * 0.35:
						reach = maxf(reach, Vector2(p.x, p.z).distance_to(mid))
		_crown[m] = [low, reach]
	var k := (e[3] as Transform3D).basis.get_scale().x
	return maxf(0.0, (float(_crown[m][0]) - float(_crown[m][1]) * 0.5) * k)

## Does no tree stand between a tile and the eye (which looks from the side of rising x and z)?
func _open_front(t: Vector2i) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		var q := t + d
		if q.x >= Terrain.N or q.y >= Terrain.N:
			continue
		if terrain.tall_plant(q.x, q.y):
			return false
	return true

## No tree over a tile, nor over the tiles beside it?
func _open_sky(t: Vector2i) -> bool:
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var q := t + Vector2i(di, dj)
			if q.x < 0 or q.y < 0 or q.x >= Terrain.N or q.y >= Terrain.N:
				continue
			if terrain.tile(q.x, q.y) == Terrain.JUNGLE or terrain.has_trunk(q.x, q.y):
				return false
	return true

## The direction from a point on land to the nearest water (zero: none within reach).
func _water_dir(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := 99.0
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		var wd := Terrain.water_dist(p.x + d.x * 0.35, p.y + d.y * 0.35)
		if wd < bd:
			bd = wd
			best = d
	return best

## What the land itself gives besides water: the forest's edge, trunks, banks, shallows, mud, sand. Looked at once
## for each place; whether a spot is still free (something may have been built there) is asked again when it is used.
func _survey_land() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1543 + _site
	var s: Dictionary = Terrain.site()
	var heart := Vector2(float(s["istana"][0]) + 2.0, float(s["istana"][1]) + 3.0)
	var edges: Array = []     # [at the edge, hidden among the trees]
	var trunks: Array = []    # [foot, radius, how high the bare trunk goes, tile]
	var banks: Array = []     # [on the bank, in the water, along the bank]
	var sunny := 0            # how many of them lie under the open sky (these come first)
	var clear := 0            # how many of the trunks stand in plain view (these come first)
	var wades: Array = []     # [in the shallows, facing the water]
	var sands: Array = []     # on the beach
	var muds: Array = []      # [at the water's edge, in the water]
	var lanes: Array = []     # [in the sea, up the beach]
	var swims: Array = []     # [on still water, on its bank]
	var runs: Array = []      # [in the river, on its bank]
	var hovers: Array = []    # [over the water's edge, radius, false]
	var seen := {}
	for k in 5200:
		var p := Vector2(rng.randf_range(1.5, Terrain.N - 1.5), rng.randf_range(1.5, Terrain.N - 1.5))
		var wd := Terrain.water_dist(p.x, p.y)
		var sea := Terrain.sea_w(p.x, p.y, wd)
		var t := Vector2i(floori(p.x), floori(p.y))
		if wd < 0.0:
			if sea > 0.5:
				if _site == 8 and Terrain.sea_beach() and wd < -0.2 and wd > -0.45 and lanes.size() < 10:
					var d := _bank_dir(p)
					var nest := p + d * (-wd + 1.0)
					if d != Vector2.ZERO and terrain.tile(floori(nest.x), floori(nest.y)) == Terrain.SAND and free_at(nest):
						lanes.append([Vector3(p.x, Terrain.WATER_Y - 0.03, p.y), Vector3(nest.x, ground_y(nest), nest.y)])
				continue
			if not calm_water(p, 0.04):
				continue
			var d := _bank_dir(p)
			if wd > -0.16 and wd < -0.05 and wades.size() < 24 and d != Vector2.ZERO:
				wades.append([Vector3(p.x, Terrain.WATER_Y - 0.04, p.y), atan2(-d.x, -d.y)])
				if hovers.size() < 10:
					hovers.append([Vector3(p.x - d.x * 0.3, Terrain.WATER_Y + 0.13, p.y - d.y * 0.3), 0.4, false])
			elif wd < -0.35 and wd > -1.0 and swims.size() < 30:
				var bank := Vector3.INF
				var q := p + d * (-wd + 0.35)
				if d != Vector2.ZERO and free_at(q):
					bank = Vector3(q.x, ground_y(q), q.y)
				var e := [Vector3(p.x, Terrain.WATER_Y, p.y), bank]
				if Terrain.pond_dist(p.x, p.y) < 0.0:
					swims.push_front(e)   # a pond before a river
				else:
					swims.append(e)
			if Terrain.has_river() and Terrain.river_dist(p.x, p.y) < -0.3 and runs.size() < 46:
				var bank := Vector3.INF
				var q := p + d * (-wd + 0.4)
				if d != Vector2.ZERO and wd > -0.9 and free_at(q):
					bank = Vector3(q.x, ground_y(q), q.y)
				runs.append([Vector3(p.x, Terrain.WATER_Y, p.y), bank, PackedInt32Array()])
			continue
		var kind := terrain.tile(t.x, t.y)
		if wd > 0.03 and wd < 0.115:
			if muds.size() < 30 and kind != Terrain.ROCK and terrain.bars(p, 0.1).is_empty() and (sea < 0.5 or not Terrain.sea_beach()) \
					and (p.y > Terrain.SEA_Z - 9.0 or Terrain.pond_dist(p.x, p.y) < 0.3 or sea > 0.5):
				var d := _water_dir(p)
				var w := p + d * (wd + 0.3)
				if d != Vector2.ZERO and Terrain.water_dist(w.x, w.y) < -0.1:
					muds.append([Vector3(p.x, maxf(ground_y(p), Terrain.WATER_Y + 0.004), p.y), Vector3(w.x, Terrain.WATER_Y, w.y)])
			continue
		if wd > 0.15 and wd < 0.5 and sea < 0.3 and banks.size() < 24 and free_at(p):
			var d := _water_dir(p)
			var w := p + d * (wd + 0.4)
			if d != Vector2.ZERO and calm_water(w, 0.2):
				var e := [Vector3(p.x, ground_y(p), p.y), Vector3(w.x, Terrain.WATER_Y, w.y), atan2(d.x, d.y) + PI * 0.5]
				if _open_sky(t):
					banks.push_front(e)   # (in the sun, where it can be seen: before those under the trees)
					sunny += 1
				else:
					banks.append(e)
				continue
		if sea > 0.6 and Terrain.sea_beach() and wd > 0.3 and wd < 1.3 and kind == Terrain.SAND and sands.size() < 40 and free_at(p):
			sands.append(Vector3(p.x, ground_y(p), p.y))
			continue
		var f := Terrain.forest(p.x, p.y)
		if f > -1.1 and f < -0.3 and edges.size() < 40 and kind in [Terrain.GRASS, Terrain.SAND, Terrain.CLEARED] and free_at(p):
			var g := Vector2(Terrain.forest(p.x + 0.4, p.y) - Terrain.forest(p.x - 0.4, p.y), Terrain.forest(p.x, p.y + 0.4) - Terrain.forest(p.x, p.y - 0.4))
			if g.length() < 0.05:
				continue
			g = g.normalized()
			var h := p + g * (-f + 0.9)
			if h.x > 1.0 and h.y > 1.0 and h.x < Terrain.N - 1.0 and h.y < Terrain.N - 1.0 and terrain.tile(floori(h.x), floori(h.y)) == Terrain.JUNGLE and Terrain.water_dist(h.x, h.y) > 0.3 and Terrain.forest(h.x, h.y) > 0.2:
				edges.append([Vector3(p.x, ground_y(p), p.y), Vector3(h.x, ground_y(h), h.y)])
		elif f > 0.0 and f < 1.3 and trunks.size() < 60 and not seen.has(t) and terrain.has_trunk(t.x, t.y):
			seen[t] = true
			var crowns := terrain._measure_crowns(t.y * Terrain.N + t.x)
			if crowns.is_empty():
				continue
			var tr: Array = terrain.trunk(t.x, t.y)
			var foot := float(crowns[0][3])
			var top := float(crowns[0][2])
			var at: Vector2 = tr[0]
			var bare := _bare(t.y * Terrain.N + t.x)   # (how much of the trunk the eye sees under its own crown)
			var e := [Vector3(at.x, foot, at.y), clampf(float(tr[1]), 0.04, 0.2), clampf(bare if bare > 0.0 else (top - foot) * 0.4, 0.35, 1.2), t]
			if _open_front(t) and bare >= 0.35:
				trunks.push_front(e)   # (no tree between it and the eye: before those behind other crowns)
				clear += 1
			else:
				trunks.append(e)
	# the otters' way along the river: from each place in it, the others that can be swum to in a straight line
	for i in runs.size():
		var a: Vector3 = runs[i][0]
		var near := PackedInt32Array()
		for j in runs.size():
			var b: Vector3 = runs[j][0]
			var d := a.distance_to(b)
			if i == j or d > 3.2 or d < 0.8:
				continue
			var ok := true
			for q in 7:
				var m := a.lerp(b, (q + 1) / 8.0)
				if Terrain.water_dist(m.x, m.z) > -0.15:
					ok = false
					break
			if ok:
				near.append(j)
		runs[i][2] = near
	var crabs: Array = []     # [middle, the holes]
	for mid: Vector3 in _spread(sands, 3.0, 8):
		var holes := PackedVector3Array([mid])
		for k in 16:
			var q := Vector2(mid.x, mid.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.1)
			var wd := Terrain.water_dist(q.x, q.y)
			if wd > 0.25 and wd < 1.4 and terrain.tile(floori(q.x), floori(q.y)) == Terrain.SAND and free_at(q):
				var ok := true
				for h in holes:
					if Vector2(h.x - q.x, h.z - q.y).length() < 0.3:
						ok = false
				if ok:
					holes.append(Vector3(q.x, ground_y(q), q.y))
					if holes.size() >= 6:
						break
		if holes.size() >= 3:
			crabs.append([mid, holes])
	_edges = edges
	_hovers = hovers
	(bands["kera"] as Band).spots = edges
	(bands["pelanduk"] as Band).spots = edges
	(bands["tupai"] as Band).spots = trunks.slice(0, clear) if clear >= 2 else trunks
	(bands["biawak"] as Band).spots = banks.slice(0, sunny) if sunny >= 3 else banks
	(bands["pucung"] as Band).spots = wades
	(bands["ketam"] as Band).spots = crabs
	(bands["belacak"] as Band).spots = muds
	(bands["penyu"] as Band).spots = lanes
	var landing: Array = swims.filter(func(e: Array) -> bool: return e[1] != Vector3.INF)
	(bands["itik"] as Band).spots = landing if not landing.is_empty() else swims   # (where they can come out to preen, if anywhere)
	(bands["memerang"] as Band).spots = runs
	(bands["kelawar"] as Band).spots = [Vector3(heart.x, 0, heart.y)]
	(bands["enggang"] as Band).spots = [Vector3(heart.x, 0, heart.y)]

## Is a spot of a band still good to be at? (Something may have been built on it since the land was looked over.)
func _spot_ok(band: Band, k: int) -> bool:
	if k < 0 or k >= band.spots.size():
		return false
	var mid := _spot_mid(band, k)
	var p := Vector2(mid.x, mid.z)
	match band.id:
		"kera", "pelanduk", "biawak", "ibu_ayam", "ketam":
			return free_at(p) and not in_scene(p)
		"penyu":
			var nest: Vector3 = band.spots[k][1]
			return free_at(Vector2(nest.x, nest.z))
		"itik", "memerang", "pucung":
			return calm_water(p, 0.02)
		"belacak":
			return game == null or not game.occ.has(Vector2i(floori(p.x), floori(p.y)))
		"tupai":
			var t: Vector2i = band.spots[k][3]
			return terrain.has_trunk(t.x, t.y)
	return true

## The same, asked no more than every two seconds (for what is asked in every frame).
func _home_ok(band: Band, k: int) -> bool:
	if k != band.ok_k or clock - band.ok_at > 2.0 or clock < band.ok_at:
		band.ok_k = k
		band.ok_at = clock
		band.ok = _spot_ok(band, k)
	return band.ok

## One of a band's spots to go to: one that the picture shows if there is any, else any (-1: none is good).
func _near_spot(band: Band, avoid := -1) -> int:
	var n := band.spots.size()
	if n == 0:
		return -1
	var start := _rng.randi() % n
	var any := -1
	var reach := rig.zoom * 0.8 + 2.0 if rig != null and rig.zoom < FAR else -1.0
	for i in n:
		var k := (start + i) % n
		if k == avoid or not _spot_ok(band, k):
			continue
		if any < 0:
			any = k
		var p := _spot_mid(band, k)
		if reach > 0.0 and absf(p.x - rig.target.x) < reach and absf(p.z - rig.target.z) < reach:
			return k
	return any

## The turtle's lane whose nest lies farthest from every house and lamp (it comes up where the beach is dark).
func _dark_spot(band: Band) -> int:
	var best := -1
	var far := -1.0
	for k in band.spots.size():
		if not _spot_ok(band, k):
			continue
		var p := _flat((band.spots[k] as Array)[1])   # (where it would nest)
		var d := 99.0
		if game != null:
			for b in game.blds:
				if b.id != "jalan":
					d = minf(d, p.distance_to(_flat(b.center())))
		if d > far:
			far = d
			best = k
	return best

## The spots of a band within `reach` of its spot k, the nearest first (k itself is the first): for those that
## keep together, each at its own place.
func _spots_by(band: Band, k: int, reach: float) -> PackedInt32Array:
	var mid := _spot_mid(band, k)
	var found: Array = []
	for i in band.spots.size():
		var d := _flat(_spot_mid(band, i)).distance_to(_flat(mid))
		if (d < reach and _spot_ok(band, i)) or i == k:
			found.append([d if i != k else -1.0, i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out := PackedInt32Array()
	for e: Array in found:
		out.append(e[1])
	return out

## Everybody of a band gone at once (its place has been built on, or the land has changed).
func _hide(band: Band) -> void:
	for c in band.all:
		_show(band, c, -1)
		c.state = "away"
	band.state = "away"
	band.at = -1

# ---------- on the ground ----------

## A step towards a goal, at `pace` tiles a second. True when there.
func _step(c: Critter, goal: Vector3, pace: float, dt: float, turn := 8.0, round := false) -> bool:
	var flat := Vector2(goal.x - c.pos.x, goal.z - c.pos.z)
	var d := flat.length()
	if d < 0.012:
		return true
	if round and d > 0.1:   # in a hurry: round whoever stands in its way, not through them
		var here := Vector2(c.pos.x, c.pos.z)
		var who := person_near(here + flat / d * 0.14, 0.2)
		if who != null:
			var away := here - who.pos
			var side := (flat / d).orthogonal()
			if side.dot(away) < 0.0:
				side = -side
			flat = (side + away.normalized() * 0.5).normalized() * d
	var s := minf(d, pace * dt)
	c.pos.x += flat.x / d * s
	c.pos.z += flat.y / d * s
	c.yaw = lerp_angle(c.yaw, atan2(flat.x, flat.y), minf(1.0, dt * turn))
	return d - s < 0.012

## On the ground where it stands; on the water where that is higher.
func _settle(c: Critter, swims := false) -> bool:
	if absf(c.pos.x - c.gx) > 0.004 or absf(c.pos.z - c.gz) > 0.004:   # (looked up only when it has moved)
		c.gx = c.pos.x
		c.gz = c.pos.z
		c.gwet = Terrain.water_dist(c.pos.x, c.pos.z) < 0.0
		c.gy = maxf(ground_y(Vector2(c.pos.x, c.pos.z)), Terrain.WATER_Y - 0.03)
	c.pos.y = Terrain.WATER_Y if c.gwet and swims else c.gy
	return c.gwet

## Is the straight way between two points free ground all along?
func _clear(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for k in range(1, n + 1):
		if not free_at(a.lerp(b, float(k) / n)):
			return false
	return true

## Free ground within r of a home that can be walked to in a straight line from where one is (else: stay).
func _roam(from: Vector3, home: Vector3, r: float) -> Vector3:
	for k in 6:
		var q := Vector2(home.x, home.z) + Vector2.from_angle(_rng.randf() * TAU) * r * sqrt(_rng.randf())
		if free_at(q) and _clear(Vector2(from.x, from.z), q):
			return Vector3(q.x, ground_y(q), q.y)
	return from

## Which way to give way at a point: away from the nearest of the people within r, or out of a feast's scene
## (zero: there is no need).
func _shy(p: Vector2, r: float, moving := false) -> Vector2:
	var who := person_near(p, r, moving)
	if who != null:
		var d := p - who.pos
		return d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
	for e: Array in keep_out:
		var d: Vector2 = p - (e[0] as Vector2)
		if d.length() < float(e[1]):
			return d.normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT
	return Vector2.ZERO

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## A hen with her chicks in a yard: she scratches and pecks, the chicks about her; now and then she leads them in a
## file to another part of the yard, across the path if it lies between; they run aside when somebody comes along.
func _hen(band: Band, dt: float) -> void:
	var hen: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		var e: Array = band.spots[band.at]
		for c in band.all:   # out from under the house, the hen first
			c.pos = (e[1] as Vector3) + Vector3(0.03 * c.k, 0, 0.02 * c.k)
			c.yaw = hen.ph * TAU
			c.state = "walk"
			c.t = 0.0
			c.wait = 1.0 + c.ph * 3.0
			c.aux = c.pos
		hen.to = e[0]
		band.state = "on"
		band.t = 0.0
		_note(band, "out", 4.0)
	if band.at >= band.spots.size():
		_hide(band)
		return
	band.t += dt
	var home: Array = band.spots[band.at]
	var p2 := _flat(hen.pos)
	var grow := clampf(band.t / 0.7, 0.0, 1.0)
	if band.state == "leave":   # home under the house
		grow = clampf(hen.pos.distance_to(hen.to) / 0.4, 0.0, 1.0)
		if _step(hen, hen.to, 0.4, dt):
			_hide(band)
			return
	else:
		var away := _shy(p2, 0.75)
		if away != Vector2.ZERO and hen.state != "run":
			for turn: float in [0.5, -0.5, 1.2, -1.2, 0.0, 2.0, -2.0]:   # aside, whichever way is free
				var q := p2 + away.rotated(turn) * (0.9 if absf(turn) < 1.5 else 0.5)
				if free_at(q) and _clear(p2, q) and person_near(q, 0.5) == null:
					hen.to = Vector3(q.x, 0, q.y)
					hen.state = "run"
					_note(band, "aside", 3.0)
					break
		match hen.state:
			"run":
				if _step(hen, hen.to, 1.1, dt, 14.0, true):
					hen.state = "sit"
					hen.wait = 3.0
					hen.t = 0.0
			"walk":
				if _step(hen, hen.to, 0.3, dt):
					hen.state = "sit"
					hen.wait = _rng.randf_range(6.0, 14.0)
					hen.t = 0.0
			_:
				hen.t += dt
				hen.wait -= dt
				if not band.want:
					band.state = "leave"
					hen.to = home[1]
					hen.state = "walk"
				elif hen.wait <= 0.0:   # to another part of the yard
					hen.wait = 4.0
					var start := _rng.randi() % band.spots.size()
					for i in mini(band.spots.size(), 8):
						var k := (start + i) % band.spots.size()
						var q: Vector3 = band.spots[k][0]
						var d := _flat(q).distance_to(p2)
						if k == band.at or d > 4.5 or d < 0.5 or not _clear(p2, _flat(q)) or person_near(_flat(q), 0.8) != null:
							continue
						var crosses := false
						for m in int(d / 0.25) + 1:
							var w := p2.lerp(_flat(q), m / (d / 0.25 + 1.0))
							var on: Game.Bld = game.occ.get(Vector2i(floori(w.x), floori(w.y))) if game != null else null
							if on != null and on.id == "jalan":
								crosses = true
						band.at = k
						hen.to = q
						hen.state = "walk"
						_note(band, "cross" if crosses else "stroll", 6.0)
						break
	_settle(hen)
	var moving := hen.state == "walk" or hen.state == "run"
	var peck := 0.55 if not moving and fmod(hen.t, 2.6) < 0.5 else 0.0
	if peck > 0.0 and fmod(hen.t, 2.6) < dt:
		_note(band, "peck", 0.0)
	_show(band, hen, 0, _xf_at(hen, grow, peck, absf(sin(clock * 11.0)) * 0.01 if moving else 0.0))
	for k in range(1, band.all.size()):
		var c: Critter = band.all[k]
		var lead: Critter = band.all[k - 1]
		var went := false
		if moving:   # in a file behind her
			var back := lead.pos - Vector3(sin(lead.yaw), 0, cos(lead.yaw)) * 0.1
			if _flat(back).distance_to(_flat(c.pos)) > 0.025:
				_step(c, back, 1.4 if hen.state == "run" else 0.55, dt, 14.0)
				went = true
		else:        # round her, each pecking where it likes
			c.wait -= dt
			if c.wait <= 0.0:
				c.wait = _rng.randf_range(1.5, 4.0)
				var a := _rng.randf() * TAU
				var q := hen.pos + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.09, 0.2)
				if free_at(_flat(q), 2):
					c.aux = q
			went = not _step(c, c.aux, 0.3, dt, 14.0) if c.aux.distance_to(c.pos) < 0.6 else false
		_settle(c)
		var nod := 0.6 if not went and fmod(clock + c.ph * 7.0, 1.9) < 0.35 else 0.0
		_show(band, c, 1, _xf_at(c, grow * 1.15, nod, absf(sin(clock * 16.0 + c.ph * 6.0)) * 0.008 if went else 0.0))

## A critter's frame where it stands: grown by s, nodding by `pitch`, lifted by `up`.
func _xf_at(c: Critter, s := 1.0, pitch := 0.0, up := 0.0, roll := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, c.yaw)
	if pitch != 0.0:
		b = b * Basis(Vector3.RIGHT, pitch)
	if roll != 0.0:
		b = b * Basis(Vector3.BACK, roll)
	return Transform3D(b.scaled(Vector3(s, s, s)) if s != 1.0 else b, c.pos + Vector3(0, up, 0))

## Ducks on a pond: they paddle about one behind the other, tip up to feed, and come out on the bank to preen; when
## somebody comes to the water's edge they paddle off to the far side, and from the bank they are back in at once.
const DUCK := 1.2   # how big a duck is drawn

func _ducks(band: Band, dt: float) -> void:
	var lead: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		var w: Vector3 = band.spots[band.at][0]
		for c in band.all:
			c.pos = w + Vector3(0.1 * c.k, 0, 0.07 * (c.k % 2))
			c.yaw = lead.ph * TAU
			c.aux = c.pos
			c.wait = 1.0
			c.n = 0
		band.state = "swim"
		band.t = 0.0
		band.wait = _rng.randf_range(25.0, 50.0)
		band.stir = 0.0
		lead.t = 0.0
	if not _home_ok(band, band.at):
		_hide(band)
		return
	band.t += dt
	band.wait -= dt
	var water: Vector3 = band.spots[band.at][0]
	var bank: Vector3 = band.spots[band.at][1]
	var grow := clampf(band.t / 0.8, 0.0, 1.0)
	var scare := _shy(_flat(lead.pos), 1.1)
	match band.state:
		"swim":
			lead.wait -= dt
			if scare != Vector2.ZERO and lead.n != 2:   # off to the far side
				for far: float in [0.7, 0.45, 0.25]:
					var q := _flat(water) + scare * far
					if calm_water(q, 0.12):
						lead.aux = Vector3(q.x, Terrain.WATER_Y, q.y)
						lead.n = 2
						lead.wait = 4.0
						_note(band, "paddle", 4.0)
						break
			elif lead.wait <= 0.0:
				lead.wait = _rng.randf_range(3.0, 8.0)
				lead.n = 1
				for tries in 5:
					var q := _flat(water) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, 0.9)
					if calm_water(q, 0.15) and person_near(q, 1.0) == null:
						lead.aux = Vector3(q.x, Terrain.WATER_Y, q.y)
						if q.distance_to(_flat(lead.pos)) > 0.45:
							_note(band, "line", 3.0)   # across the water, one behind the other
						break
			if not band.want:
				band.state = "leave"
				band.t = 0.0
			elif band.wait <= 0.0 and bank != Vector3.INF and scare == Vector2.ZERO and _shy(_flat(bank), 1.6) == Vector2.ZERO and free_at(_flat(bank)):
				band.state = "bank"
				band.wait = _rng.randf_range(16.0, 30.0)
				_note(band, "ashore", 6.0)
		"bank":
			if band.wait <= 0.0 or not band.want or _shy(_flat(bank), 1.0) != Vector2.ZERO:
				if band.wait > 0.0 and band.want:
					_note(band, "splash", 4.0)
				band.state = "swim"
				band.wait = _rng.randf_range(30.0, 60.0)
				lead.aux = water
				lead.wait = 5.0
				lead.n = 2
		"leave":
			grow = clampf(1.0 - band.t / 0.8, 0.0, 1.0)
			if grow <= 0.0:
				_hide(band)
				return
	for c in band.all:
		var goal := c.aux
		var pace := 0.2 if lead.n != 2 else 0.6
		if band.state == "bank":
			goal = bank + Vector3(cos(c.k * 2.1), 0, sin(c.k * 2.1)) * (0.18 if c.k > 0 else 0.0)
			pace = 0.3
		elif c.k > 0:
			var before: Critter = band.all[c.k - 1]
			goal = before.pos - Vector3(sin(before.yaw), 0, cos(before.yaw)) * 0.2
		var there := _step(c, goal, pace, dt, 5.0) if _flat(goal).distance_to(_flat(c.pos)) > (0.02 if c.k == 0 or band.state == "bank" else 0.05) else true
		var wet := _settle(c, true)
		if wet:
			var dab := fmod(clock * 0.5 + c.ph * 11.0, 7.0)
			var tip := sin(dab / 0.8 * PI) * 1.2 if there and dab < 0.8 and band.state == "swim" else 0.0   # tail up, head down
			if tip > 0.0 and dab < dt * 0.5:
				ring(c.pos, 0.3)
				_note(band, "dabble", 0.0)
			_show(band, c, 0, _xf_at(c, grow * DUCK, tip, 0.004 * sin(clock * 2.0 + c.ph * 6.0)))
		else:
			var preen := 0.5 * sin(clock * 6.0) if there and fmod(clock + c.ph * 9.0, 6.0) < 1.6 else 0.0
			if preen != 0.0:
				_note(band, "preen", 0.0)
			_show(band, c, 1, _xf_at(c, grow * DUCK, 0.0, absf(sin(clock * 9.0 + c.ph * 6.0)) * 0.008 if not there else 0.0, preen))

## Does a building still stand (it may have been pulled down a moment ago, with its node not yet gone)?
func stands(b: Game.Bld) -> bool:
	return b != null and b.node != null and is_instance_valid(b.node) and not b.node.is_queued_for_deletion()

## A buffalo that is still there, on a building that still stands (null: it has gone, or goes with its field or pen
## at the end of this frame).
func _buffalo(kb: Variant) -> Kerbau:
	if kb == null or not is_instance_valid(kb) or not (kb is Kerbau) or (kb as Kerbau).is_queued_for_deletion():
		return null
	return kb if stands((kb as Kerbau).b) else null

# ---------- in the ripe rice ----------

## Is the rice of a field gold and still standing?
func _ripe(b: Game.Bld) -> bool:
	return stands(b) and b.prog > Game.RICE_GOLD - 0.12 and b.prog < 0.95

## Which of the fields stand ripe now.
func _ripe_fields(band: Band) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in band.spots.size():
		if _ripe(band.spots[k][0]):
			out.append(k)
	return out

## Somewhere in the standing rice of a field (in the map).
func _in_rice(b: Game.Bld) -> Vector3:
	var r: Rect2 = Paddy.PLOTS[_rng.randi() % Paddy.PLOTS.size()]
	return b.node.transform * Vector3(r.position.x + r.size.x * _rng.randf_range(0.15, 0.85), 0.27, r.position.y + r.size.y * _rng.randf_range(0.15, 0.85))

## Munias in the ripe rice: most of them are down among the ears, two sit on the scarecrow's arm; one or two flit up
## and drop in again; when somebody walks by, and now and then of themselves, they all rise in a cloud, wheel and
## come down in the rice again, here or in another field.
func _munias(band: Band, dt: float) -> void:
	var ripe := _ripe_fields(band)
	if band.state == "away":
		if band.want and not ripe.is_empty():
			_arrive(band, ripe[_rng.randi() % ripe.size()])
		return
	if band.state == "up":
		if band.next >= band.spots.size() or (band.next >= 0 and not _ripe(band.spots[band.next][0])):
			band.next = ripe[0] if not ripe.is_empty() and band.want else -1
		var perch := func(c: Critter) -> Vector3:
			var e: Array = band.spots[band.next]
			var pts: PackedVector3Array = e[1]
			return pts[4 + c.k] if c.k < 2 else _in_rice(e[0])
		if _in_air(band, dt, 1, perch, 3.0, 0.9, 0.55):
			band.at = band.next
			band.state = "sit" if band.at >= 0 else "away"
			band.wait = _rng.randf_range(14.0, 34.0)
			band.t = 0.0
			for c in band.all:
				c.state = "sit" if c.k < 2 else "in"
				if c.k >= 2:
					_show(band, c, -1)
		return
	if band.at >= band.spots.size():
		_hide(band)
		return
	var e: Array = band.spots[band.at]
	var b: Game.Bld = e[0]
	var mid: Vector3 = (e[1] as PackedVector3Array)[6]
	band.t += dt
	band.wait -= dt
	var gone := not _ripe(b)
	var who := person_near(_flat(mid), 1.9, true) if band.t > 14.0 else null
	if gone or not band.want or band.wait <= 0.0 or who != null:
		for c in band.all:   # up out of the rice, wherever each was
			if c.state == "in":
				c.pos = _in_rice(b) if not gone else c.pos
		var to := -1
		if band.want and not ripe.is_empty():
			to = ripe[_rng.randi() % ripe.size()]
		_flush(band, "rise" if who != null else ("leave" if to < 0 else "wheel"), to)
		return
	for c in band.all:
		c.t += dt
		c.wait -= dt
		match c.state:
			"sit":   # on the scarecrow's arm
				if c.wait <= 0.0:
					c.wait = _rng.randf_range(1.5, 5.0)
					c.aux.y = c.yaw + _rng.randf_range(-1.8, 1.8)
					c.t = 0.0
				c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 6.0))
				_show(band, c, 0, _xf_at(c, 1.0, 0.4 * maxf(0.0, sin(c.t * 10.0)) if c.t < 0.9 else 0.0))
			"in":
				if c.wait <= 0.0:
					c.wait = _rng.randf_range(5.0, 16.0)
					c.from = _in_rice(b)
					c.to = c.from + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5))
					c.state = "flit"
					c.t = 0.0
					_note(band, "flit", 0.0)
			"flit":
				var u := c.t / 0.8
				if u >= 1.0:
					c.state = "in"
					_show(band, c, -1)
				else:
					var p := arc(c.from, c.to, u, 0.28, 0.0, 0.0)
					c.pos = p
					_show(band, c, 1, _flying(p, arc(c.from, c.to, minf(u + 0.04, 1.0), 0.28, 0.0, 0.0) - p))

## Dragonflies over the paddy water and the shallows: each hangs in the air, darts a little way and hangs again;
## now and then one chases another; they dart up and away from anybody who wades through.
func _dragonflies(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		var close := _spots_by(band, band.at, 2.4)   # (all over the same water, not one here and one there)
		for c in band.all:
			var e: Array = band.spots[close[c.k % close.size()]]
			c.home = e[0]
			c.aux = Vector3(float(e[1]), 0.335 if bool(e[2]) else 0.11, 0)   # how far round its home it goes, how far under it the water lies
			c.from = c.home + Vector3(0, 2.5, 0)
			c.pos = c.from
			c.to = _hover(c)
			c.state = "dart"
			c.t = -c.ph * 2.0
			c.wait = 1.1
		band.state = "on"
	var left := 0
	for c in band.all:
		if c.state == "away":
			continue
		left += 1
		c.t += dt
		if c.t < 0.0:
			continue
		match c.state:
			"dart", "off":
				var u := c.t / c.wait
				if u >= 1.0:
					c.pos = c.to
					if c.state == "off":
						c.state = "away"
						_show(band, c, -1)
						continue
					c.state = "hover"
					c.wait = _rng.randf_range(0.6, 2.8)
					c.t = 0.0
					if c.aux.z > 0.0:   # it has touched the water
						c.aux.z = 0.0
						c.wait = 0.05
						ring(c.pos, 0.22, c.pos.y + 0.004)
				else:
					var e := u * u * (3.0 - 2.0 * u)
					c.pos = c.from.lerp(c.to, e)
					var d := c.to - c.from
					if Vector2(d.x, d.z).length_squared() > 0.0004:
						c.yaw = lerp_angle(c.yaw, atan2(d.x, d.z), minf(1.0, dt * 20.0))
			"hover":
				c.wait -= dt
				var away := _shy(_flat(c.pos), 0.6)
				var next := Vector3.INF
				var secs := 0.25
				if not band.want:
					next = c.pos + Vector3(0, 2.5, 0)
					secs = 1.2
					c.state = "off"
				elif away != Vector2.ZERO:
					next = c.pos + Vector3(away.x * 0.7, 0.35, away.y * 0.7)
					_note(band, "dart", 2.0)
				elif c.wait <= 0.0:
					if _rng.randf() < 0.22 and band.all.size() > 1:   # after another
						var other: Critter = band.all[(c.k + 1) % band.all.size()]
						if other.state == "hover" and other.pos.distance_to(c.pos) < 2.5:
							next = other.pos + Vector3(0.06, 0.03, 0.05)
							secs = 0.5
							_note(band, "chase", 3.0)
					if next == Vector3.INF and _rng.randf() < 0.3:   # down to touch the water, and up again
						next = Vector3(c.pos.x, c.home.y - c.aux.y, c.pos.z)
						secs = 0.3
						c.aux.z = 1.0
						_note(band, "dip", 2.0)
					if next == Vector3.INF:
						next = _hover(c)
						_note(band, "hover", 0.0)
				if next != Vector3.INF:
					c.from = c.pos
					c.to = next
					if c.state != "off":
						c.state = "dart"
					c.t = 0.0
					c.wait = maxf(secs, c.from.distance_to(c.to) * 0.4)
		var jig := Vector3(sin(clock * 31.0 + c.ph * 9.0), sin(clock * 23.0 + c.ph * 5.0), cos(clock * 27.0 + c.ph * 3.0)) * 0.005
		_show(band, c, c.k % 2, Transform3D(Basis(Vector3.UP, c.yaw).scaled(Vector3.ONE * 1.35), c.pos + jig))
	if left == 0:
		band.state = "away"

## A place in the air round a dragonfly's home.
func _hover(c: Critter) -> Vector3:
	var a := _rng.randf() * TAU
	var r := c.aux.x * sqrt(_rng.randf())
	return c.home + Vector3(cos(a) * r, _rng.randf_range(0.0, 0.2), sin(a) * r)

# ---------- at the forest's edge ----------

## Macaques at the forest's edge: they come down out of the trees one after another, sit and eat what they have
## found, move a few steps and sit again. A child need only come near and they are off into the trees (grown people
## must come closer); nothing is taken from anybody. After a while they come out again, here or further along.
func _macaques(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band, (bands["pelanduk"] as Band).at)
		if band.at < 0:
			return
		band.state = "hide"
		band.wait = _rng.randf_range(1.0, 4.0)
		return
	if band.at >= band.spots.size():
		_hide(band)
		return
	var edge: Vector3 = band.spots[band.at][0]
	var hide: Vector3 = band.spots[band.at][1]
	var e2 := _flat(edge)
	band.wait -= dt
	match band.state:
		"hide":
			if not band.want:
				band.state = "away"
				band.at = -1
			elif band.wait <= 0.0:
				if _spot_ok(band, band.at) and _shy(e2, 2.8) == Vector2.ZERO:
					band.state = "out"
					band.t = 0.0
					band.wait = _rng.randf_range(40.0, 80.0)
					for c in band.all:
						c.pos = hide + Vector3(0.12 * c.k, 0, 0.05 * c.k)
						c.to = _roam(edge, edge, 0.55) if c.k > 0 else edge
						c.state = "walk"
						c.t = -1.2 * c.k
					_note(band, "come", 6.0)
				else:   # somebody is there: further along, later
					band.wait = 6.0
					band.at = maxi(_near_spot(band, band.at), 0)
		"out":
			band.t += dt
			var who := person_near(e2, 2.5)
			var close := who != null and (who.age == 0 or who.pos.distance_to(e2) < 1.6)
			if close or in_scene(e2) or band.wait <= 0.0 or not band.want or not _home_ok(band, band.at):
				band.state = "flee"
				for c in band.all:
					c.state = "run"
					c.to = hide
				_note(band, ("shooed" if who.age == 0 else "flee") if close else "back", 5.0)
			else:
				for c in band.all:
					c.t += dt
					if c.t < 0.0:
						continue
					if c.state == "walk":
						if _step(c, c.to, 0.45, dt):
							c.state = "sit"
							c.wait = _rng.randf_range(4.0, 11.0)
							c.t = 0.0
							_note(band, "eat", 0.0)
						_settle(c)
						_show(band, c, 1, _xf_at(c, 1.2, 0.0, absf(sin(clock * 10.0 + c.ph * 6.0)) * 0.012))
					else:
						c.wait -= dt
						if c.wait <= 0.0:
							if _rng.randf() < 0.5:   # a few steps to something else
								c.to = _roam(c.pos, edge, 0.75)
								c.state = "walk"
								_note(band, "forage", 3.0)
							else:
								c.wait = _rng.randf_range(3.0, 8.0)
								c.aux.y = c.yaw + _rng.randf_range(-1.5, 1.5)
								_note(band, "look", 0.0)
						if c.aux.y != 0.0:
							c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 4.0))
						var chew := 0.1 * sin(clock * 7.0 + c.ph * 6.0) if fmod(clock + c.ph * 9.0, 5.0) < 3.0 else 0.0
						_show(band, c, 0, _xf_at(c, 1.2, chew))
		"flee":
			var left := 0
			for c in band.all:
				if c.pose < 0:
					continue
				left += 1
				if _step(c, c.to, 1.8, dt, 14.0, true):
					_show(band, c, -1)
					continue
				_settle(c)
				_show(band, c, 1, _xf_at(c, 1.2, 0.0, absf(sin(clock * 18.0 + c.ph * 6.0)) * 0.03))
			if left == 0:
				band.state = "hide"
				band.wait = _rng.randf_range(15.0, 35.0)
				if _rng.randf() < 0.5:
					band.at = maxi(_near_spot(band, band.at), 0)

## A squirrel on a trunk: it runs up and down in spurts, sits flat against the bark and flicks its tail; when people
## come it slips round to the far side and higher.
func _squirrels(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		if person_near(_flat(band.spots[band.at][0]), 2.2) != null:   # somebody is at that tree: a quiet one, if there is one
			for k in band.spots.size():
				if _spot_ok(band, k) and person_near(_flat(band.spots[k][0]), 2.2) == null:
					band.at = k
					break
		band.state = "on"
		var close := _spots_by(band, band.at, 3.0)   # (on neighbouring trees)
		for c in band.all:
			c.n = close[c.k % close.size()]
			c.aux = Vector3(_rng.randf() * TAU, float(band.spots[c.n][2]), -1.0)   # round the trunk, up it, heading
			c.to = c.aux
			c.state = "sit"
			c.wait = 0.2 + c.ph
	var cam := Vector3(1, 0, 1) if rig == null else rig.dir()
	var front := atan2(cam.z, cam.x)   # the side of a trunk that the picture shows (the eye is on the side of rising x and z)
	var left := 0
	for c in band.all:
		if c.state == "away":
			continue
		if not _spot_ok(band, c.n):   # the tree has been felled
			c.state = "away"
			_show(band, c, -1)
			continue
		left += 1
		var e: Array = band.spots[c.n]
		var foot: Vector3 = e[0]
		var top := float(e[2])
		var who := person_near(_flat(foot), 1.3)
		if c.state == "sit":
			c.wait -= dt
			if not band.want:
				c.to = Vector3(c.aux.x, top + 0.25, 0)
				c.state = "off"
			elif who != null and c.aux.z < 2.0:   # round to the far side, and up
				var d := _flat(foot) - who.pos
				c.to = Vector3(atan2(d.y, d.x), minf(top, c.aux.y + 0.35), 0)
				c.state = "run"
				c.aux.z = 3.0   # (hidden from them: until they have gone)
				_note(band, "hide", 5.0)
			elif who != null and c.wait < -10.0:   # they stay: up into the crown, and out again later at a quieter tree
				c.to = Vector3(c.aux.x, top + 0.25, 0)
				c.state = "off"
			elif c.wait <= 0.0 and who == null:
				c.to = Vector3(front + _rng.randf_range(-1.0, 1.0), _rng.randf_range(0.16, top), 0)
				c.state = "run"
				_note(band, "climb", 2.0)
		else:
			var da := wrapf(c.to.x - c.aux.x, -PI, PI)
			var dy := c.to.y - c.aux.y
			c.aux.x += signf(da) * minf(absf(da), dt * 5.0)
			c.aux.y += signf(dy) * minf(absf(dy), dt * 1.1)
			if who == null or c.state == "off":
				c.aux.z = 1.0 if dy >= 0.0 else -1.0
			elif absf(dy) > 0.01:
				c.aux.z = 3.0
			if absf(da) < 0.02 and absf(dy) < 0.01:
				if c.state == "off":
					c.state = "away"
					_show(band, c, -1)
					continue
				c.state = "sit"
				c.wait = _rng.randf_range(1.0, 3.5)
				_note(band, "flick", 0.0)
		var n := Vector3(cos(c.aux.x), 0, sin(c.aux.x))
		var up := Vector3.DOWN if c.aux.z < 0.0 else Vector3.UP
		var flick := 0.25 * sin(clock * 16.0) if c.state == "sit" and fmod(clock + c.ph * 7.0, 3.0) < 0.5 else 0.0
		var bs := Basis(n.cross(up), n, up) * Basis(Vector3.UP, flick)
		c.pos = foot + n * (float(e[1]) + 0.014) + Vector3(0, c.aux.y, 0)
		_show(band, c, 0, Transform3D(bs.scaled(Vector3(1.6, 1.6, 1.6)), c.pos))
	if left == 0:
		band.state = "away"

## The mousedeer at dusk: it peeps out between the trees, stands a long while, steps out to nibble at the grass,
## and darts back in at the first sound of anybody.
func _mousedeer(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band, (bands["kera"] as Band).at)
		if band.at < 0:
			return
		band.state = "hide"
		band.wait = _rng.randf_range(2.0, 6.0)
		return
	if band.at >= band.spots.size():
		_hide(band)
		return
	var edge: Vector3 = band.spots[band.at][0]
	var hide: Vector3 = band.spots[band.at][1]
	band.wait -= dt
	c.t += dt
	var scare := _shy(_flat(edge), 2.6) != Vector2.ZERO or not _home_ok(band, band.at)
	match band.state:
		"hide":
			if not band.want:
				band.state = "away"
				band.at = -1
			elif band.wait <= 0.0:
				if not scare and _shy(_flat(edge), 3.2) == Vector2.ZERO:
					c.pos = hide.lerp(edge, 0.3)
					c.to = hide.lerp(edge, 0.62)
					c.yaw = atan2(edge.x - hide.x, edge.z - hide.z)
					band.state = "peep"
					band.wait = _rng.randf_range(5.0, 9.0)
					_note(band, "peep", 7.0)
				else:
					band.wait = 6.0
					band.at = maxi(_near_spot(band, band.at), 0)
					var from := _rng.randi() % band.spots.size()
					for k in band.spots.size():   # (somebody there as well: then where it is quiet, though it be out of the picture)
						if _shy(_flat(band.spots[band.at][0]), 3.2) == Vector2.ZERO:
							break
						var o := (from + k) % band.spots.size()
						if _shy(_flat(band.spots[o][0]), 3.2) == Vector2.ZERO and _spot_ok(band, o):
							band.at = o
							break
			return
		"peep":
			_step(c, c.to, 0.22, dt)
			if scare or not band.want:
				band.state = "dart"
				_note(band, "dart", 4.0)
			elif band.wait <= 0.0:
				band.state = "out"
				band.wait = _rng.randf_range(16.0, 30.0)
				c.to = edge
				c.wait = 0.0
				_note(band, "out", 6.0)
		"out":
			var there := _step(c, c.to, 0.3, dt)
			if scare or band.wait <= 0.0 or not band.want:
				band.state = "dart"
				_note(band, "dart", 4.0)
			elif there:
				c.wait -= dt
				if c.wait <= 0.0:
					c.wait = _rng.randf_range(3.0, 7.0)
					c.t = 0.0
					if _rng.randf() < 0.6:
						c.to = _roam(c.pos, edge, 0.5)
					_note(band, "nibble", 0.0)
		"dart":
			if _step(c, hide, 2.4, dt, 16.0, true):
				_show(band, c, -1)
				band.state = "hide"
				band.wait = _rng.randf_range(20.0, 45.0)
				return
	_settle(c)
	var walking := c.pos.distance_to(c.to) > 0.02 and band.state != "dart"
	var nib := 0.3 if band.state == "out" and not walking and c.t > 0.6 and fmod(c.t, 3.0) < 1.8 else 0.0
	var up := absf(sin(clock * 20.0)) * 0.07 if band.state == "dart" else (absf(sin(clock * 11.0)) * 0.012 if walking else 0.0)
	_show(band, c, 0, _xf_at(c, 1.45, nib, up))

# ---------- on and by the water ----------

## An otter family in the river: they swim along it one behind the other, one or another dives and comes up again,
## and where the bank is quiet they come out to roll and to sit; they dive when somebody comes to the bank, and
## come up further along.
func _otters(band: Band, dt: float) -> void:
	var lead: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		var w: Vector3 = band.spots[band.at][0]
		for c in band.all:
			c.pos = w + Vector3(0.05 * c.k, 0, -0.05 * c.k)
			c.state = "under"
			c.t = -0.4 - 0.5 * c.k
			c.yaw = lead.ph * TAU
			c.wait = _rng.randf_range(5.0, 12.0)
		band.next = band.at
		lead.n = -1
		band.state = "swim"
		band.wait = _rng.randf_range(20.0, 40.0)
		_note(band, "surface", 5.0)
	if band.at >= band.spots.size() or band.next >= band.spots.size() or band.next < 0:
		_hide(band)
		return
	band.wait -= dt
	var bank: Vector3 = band.spots[band.at][1]
	var scare := _shy(_flat(lead.pos), 1.4)
	match band.state:
		"swim":
			var goal: Vector3 = band.spots[band.next][0]
			if not band.want:   # down, and not up again
				for c in band.all:
					if c.pose >= 0:
						ring(c.pos, 0.45)
						_show(band, c, -1)
					c.state = "away"
				band.state = "away"
				band.at = -1
				return
			if scare != Vector2.ZERO and lead.state == "swim":   # all under, and up again at the next place
				if _shy(_flat(goal), 1.6) != Vector2.ZERO:   # (somebody there as well: where it is quiet. They came up and went down again there for as long as he stood on the bank)
					var least := INF
					for k in band.spots.size():
						var w: Vector3 = band.spots[k][0]
						if w.distance_to(goal) < least and _shy(_flat(w), 1.6) == Vector2.ZERO and calm_water(_flat(w), 0.1):
							least = w.distance_to(goal)
							band.next = k
					goal = band.spots[band.next][0]
				for c in band.all:
					if c.state == "swim":
						ring(c.pos, 0.45)
						_show(band, c, -1)
					c.state = "under"
					c.t = -1.6 - 0.4 * c.k
					c.pos = goal + Vector3(0.05 * c.k, 0, -0.05 * c.k)
				_note(band, "dive", 5.0)
			elif lead.state == "swim" and _flat(lead.pos).distance_to(_flat(goal)) < 0.08:
				band.at = band.next
				var near: PackedInt32Array = band.spots[band.at][2]
				var nxt := -1
				for tries in 4:
					if near.is_empty():
						break
					var k := near[_rng.randi() % near.size()]
					if k != lead.n or near.size() == 1:
						nxt = k
						break
				if band.wait <= 0.0:   # time to come out: toward a reach that has a bank for it
					for k in near:
						if band.spots[k][1] != Vector3.INF:
							nxt = k
				lead.n = band.at
				if nxt >= 0 and calm_water(_flat(band.spots[nxt][0]), 0.1):
					band.next = nxt
				bank = band.spots[band.at][1]
				if band.wait <= 0.0 and bank != Vector3.INF and free_at(_flat(bank)) and _shy(_flat(bank), 2.0) == Vector2.ZERO:
					band.state = "bank"
					band.wait = _rng.randf_range(14.0, 24.0)
					_note(band, "ashore", 6.0)
		"bank":
			if band.wait <= 0.0 or not band.want or _shy(_flat(bank), 1.6) != Vector2.ZERO:
				if band.wait > 0.0 and band.want:
					_note(band, "slide", 4.0)
				band.state = "swim"
				band.wait = _rng.randf_range(35.0, 70.0)
	for c in band.all:
		c.t += dt
		if c.state == "under":
			if c.t >= 0.0:
				c.state = "swim"
				c.wait = _rng.randf_range(6.0, 14.0)
				ring(c.pos, 0.45)
			else:
				continue
		var s := 1.45 if c.k < 2 else 1.0   # the two old ones, and the young
		var goal := Vector3.ZERO
		var pace := 0.42
		if band.state == "bank":
			goal = bank + Vector3(cos(c.k * 1.9), 0, sin(c.k * 1.9)) * (0.26 if c.k > 0 else 0.0)
		elif c.k == 0:
			var w: Vector3 = band.spots[band.next][0]
			var side := Vector3(w.z - c.pos.z, 0, c.pos.x - w.x).normalized() * 0.1 * sin(clock * 1.3)
			goal = w + (side if c.pos.distance_to(w) > 0.3 else Vector3.ZERO)
		else:
			var before: Critter = band.all[c.k - 1]
			goal = before.pos - Vector3(sin(before.yaw), 0, cos(before.yaw)) * 0.32
			pace = 0.7 if c.pos.distance_to(goal) > 0.15 else 0.4
		var there := true
		if _flat(goal).distance_to(_flat(c.pos)) > 0.04:
			there = _step(c, goal, pace, dt, 4.0)
		var wet := _settle(c, true)
		if wet:
			c.wait -= dt
			if c.wait <= 0.0 and band.state == "swim" and c.k > 0:   # down for a fish, and up again where the others are
				ring(c.pos, 0.4)
				_show(band, c, -1)
				c.state = "under"
				c.t = -1.5
				var ahead: Critter = band.all[c.k - 1]
				c.pos = ahead.pos - Vector3(sin(ahead.yaw), 0, cos(ahead.yaw)) * 0.32
				_note(band, "fish", 3.0)
				continue
			# Break the surface nose first and settle into a swimming rhythm. The young dive
			# with a little rise of the tail just before they disappear.
			var stroke := clock * 3.0 + c.ph * TAU
			var rise := 1.0 - smoothstep(0.0, 0.62, c.t)
			var dive := 1.0 - smoothstep(0.0, 0.4, c.wait) if band.state == "swim" and c.k > 0 else 0.0
			var pitch := 0.06 * sin(stroke) - 0.33 * rise + 0.51 * dive
			var up := s * (0.006 * cos(stroke) - 0.031 * (rise + dive))
			_show(band, c, 0, _xf_at(c, s, pitch, up, 0.08 * sin(stroke * 0.5)))
		else:
			var roll := 0.0
			if there and fmod(clock * 0.5 + c.ph * 3.0, 4.0) < 1.0:   # on its back in the sand, and over again
				roll = sin(fmod(clock * 0.5 + c.ph * 3.0, 4.0) * PI) * 2.6
				_note(band, "roll", 0.0)
			# Turn about the belly so the back stays above the sand.
			var lift := 0.05 * (1.0 - cos(roll)) if there else absf(sin(clock * 12.0 + c.ph)) * 0.01
			_show(band, c, 1, _xf_at(c, s, 0.0, s * lift, roll))

## The water monitor on its bank: it lies in the sun, lifts its head, ambles a little way along; when people come
## near it turns and slides into the water, and comes out again somewhere quiet.
func _monitor(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		band.state = "under"
		band.wait = _rng.randf_range(1.0, 4.0)
		return
	if band.at >= band.spots.size():
		_hide(band)
		return
	var e: Array = band.spots[band.at]
	var bank: Vector3 = e[0]
	var water: Vector3 = e[1]
	band.wait -= dt
	c.t += dt
	var scare := _shy(_flat(c.pos if c.pose >= 0 else bank), 1.7) != Vector2.ZERO or not _home_ok(band, band.at)
	match band.state:
		"under":
			if not band.want:
				band.state = "away"
				band.at = -1
			elif band.wait <= 0.0:
				if not scare and _shy(_flat(bank), 2.4) == Vector2.ZERO:
					c.pos = water
					c.yaw = atan2(bank.x - water.x, bank.z - water.z)
					c.to = bank
					band.state = "emerge"
					ring(water, 0.6)
					_note(band, "emerge", 6.0)
				else:
					band.wait = 7.0
					band.at = maxi(_near_spot(band, band.at), 0)
			return
		"emerge":
			if scare or not band.want:
				band.state = "slide"
				_note(band, "slide" if scare else "back", 5.0)
			elif _step(c, c.to, 0.22, dt, 3.0):
				band.state = "sun"
				band.wait = _rng.randf_range(50.0, 110.0)
				c.wait = _rng.randf_range(10.0, 20.0)
				c.aux.y = float(e[2]) + (PI if _rng.randf() < 0.5 else 0.0)
				_note(band, "sun", 4.0)
		"sun":
			c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 1.2))
			c.wait -= dt
			if scare or band.wait <= 0.0 or not band.want:
				band.state = "slide"
				_note(band, "slide" if scare else "back", 5.0)
			elif c.wait <= 0.0:   # a little way along the bank
				c.wait = _rng.randf_range(12.0, 26.0)
				var q := c.pos + Vector3(sin(c.aux.y), 0, cos(c.aux.y)) * _rng.randf_range(0.25, 0.5)
				if free_at(_flat(q)) and _clear(_flat(c.pos), _flat(q)):
					c.to = q
					band.state = "amble"
					_note(band, "amble", 4.0)
		"amble":
			if scare or not band.want:
				band.state = "slide"
				_note(band, "slide", 5.0)
			elif _step(c, c.to, 0.13, dt, 3.0):
				band.state = "sun"
		"slide":
			if _step(c, water, 0.95, dt, 9.0, true):
				ring(water, 0.7)
				_show(band, c, -1)
				band.state = "under"
				band.wait = _rng.randf_range(20.0, 40.0)
				if _rng.randf() < 0.6:
					band.at = maxi(_near_spot(band, band.at), 0)
				return
	var wet := _settle(c)
	var wag := 0.12 * sin(clock * 5.0) if band.state in ["emerge", "amble", "slide"] else 0.03 * sin(clock * 0.7)
	_show(band, c, 0, Transform3D(Basis(Vector3.UP, c.yaw + wag).scaled(Vector3.ONE * 1.4), c.pos - Vector3(0, 0.04 if wet else 0.0, 0)))   # (a big lizard: as long as a child is tall)

## Ghost crabs on the beach: each has its hole; it comes up, stands, waves a claw, runs sideways a little way and
## back; at the least stir it is down its hole, and up again when all is quiet.
func _crabs(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		var holes: PackedVector3Array = band.spots[band.at][1]
		for c in band.all:
			c.home = holes[c.k % holes.size()] + (Vector3(0.12, 0, 0.1) if c.k >= holes.size() else Vector3.ZERO)
			c.state = "down"
			c.wait = _rng.randf_range(0.5, 5.0)
		band.state = "on"
	var down := 0
	for c in band.all:
		c.t += dt
		c.wait -= dt
		var s := 1.0
		var roll := 0.0
		var stir := c.state != "down" and c.state != "dash" and c.state != "sink" and (_shy(_flat(c.pos), 1.1) != Vector2.ZERO or not band.want)
		if stir:
			c.state = "dash"
			_note(band, "hole", 3.0)
		if c.state == "dash":   # somebody stands on its hole: it digs in where it is, or a little way off from them
			var on_hole := person_near(_flat(c.home), 0.3, false, 0.7)
			if on_hole != null:
				var away := _flat(c.pos) - on_hole.pos
				away = away.normalized() if away.length_squared() > 0.000001 else Vector2.from_angle(c.ph * TAU)
				var q := _flat(c.pos) if _flat(c.pos).distance_to(on_hole.pos) > 0.4 else on_hole.pos + away * 0.5
				for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
					var t := on_hole.pos + (q - on_hole.pos).rotated(turn)
					if free_at(t) and person_near(t, 0.3, false, 0.7) == null:
						q = t
						break
				c.home = Vector3(q.x, ground_y(q), q.y)
		match c.state:
			"down":
				down += 1
				if c.wait <= 0.0 and band.want:
					if _shy(_flat(c.home), 1.5) == Vector2.ZERO and free_at(_flat(c.home)):
						c.state = "up"
						c.t = 0.0
						c.pos = c.home
						c.yaw = _rng.randf() * TAU
					else:
						c.wait = 3.0
				continue
			"up":
				s = clampf(c.t / 0.35, 0.05, 1.0)
				if c.t >= 0.35:
					c.state = "stand"
					c.wait = _rng.randf_range(1.0, 4.0)
			"stand":
				if fmod(clock + c.ph * 5.0, 5.0) < 1.5:
					roll = 0.28 * sin(clock * 6.0 + c.ph * 9.0)
					_note(band, "wave", 0.0)
				if c.wait <= 0.0:
					var q := c.home + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
					c.wait = 2.0
					if free_at(_flat(q)) and Terrain.water_dist(q.x, q.z) > 0.2:
						c.to = q
						c.state = "scuttle"
						_note(band, "scuttle", 0.0)
			"scuttle", "dash":
				var yaw := c.yaw
				var there := _step(c, c.to if c.state == "scuttle" else c.home, 0.5 if c.state == "scuttle" else 1.6, dt, 30.0, true)
				var d := (c.to if c.state == "scuttle" else c.home) - c.pos
				c.yaw = lerp_angle(yaw, atan2(d.x, d.z) + PI * 0.5, minf(1.0, dt * 10.0)) if Vector2(d.x, d.z).length() > 0.02 else yaw   # sideways
				if there:
					c.t = 0.0
					c.wait = _rng.randf_range(1.5, 5.0)
					c.state = "stand" if c.state == "scuttle" else "sink"
			"sink":
				s = clampf(1.0 - c.t / 0.25, 0.0, 1.0)
				if s <= 0.0:
					c.state = "down"
					c.wait = _rng.randf_range(4.0, 9.0)
					_show(band, c, -1)
					continue
		_settle(c)
		_show(band, c, 0, _xf_at(c, s, 0.0, 0.0, roll))
	if down == band.all.size() and not band.want:
		band.state = "away"
		band.at = -1

## Mudskippers at the water's edge: each sits propped on its fins, puts up the sail on its back, skips a little way
## over the mud; when somebody comes it is in the water with a plop, and out again later.
func _mudskippers(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		# the places nearest to that one, one to each
		var order: Array = []
		var mid := _spot_mid(band, band.at)
		for k in band.spots.size():
			order.append([_spot_mid(band, k).distance_to(mid), k])
		order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for c in band.all:
			c.n = order[c.k % order.size()][1]
			c.state = "under"
			c.wait = _rng.randf_range(0.5, 5.0)
			c.home = band.spots[c.n][0] + (Vector3(0.07, 0, 0.05) if c.k >= order.size() else Vector3.ZERO)
		band.state = "on"
	var under := 0
	for c in band.all:
		c.t += dt
		c.wait -= dt
		var water: Vector3 = band.spots[c.n][1]
		var up := 0.0
		var stir := c.state in ["sit", "skip"] and (_shy(_flat(c.pos), 1.0) != Vector2.ZERO or not band.want or not _spot_ok(band, c.n))
		if stir:
			c.state = "plop"
			c.from = c.pos
			c.to = water
			c.t = 0.0
			_note(band, "plop", 3.0)
		match c.state:
			"under":
				under += 1
				if c.wait <= 0.0 and band.want:
					if _shy(_flat(c.home), 1.4) == Vector2.ZERO and _spot_ok(band, c.n):
						c.state = "out"
						c.t = 0.0
						c.from = water
						c.to = c.home
						ring(water, 0.3)
					else:
						c.wait = 3.0
				continue
			"out", "plop", "skip":
				var u := c.t / (0.45 if c.state != "skip" else 0.3)
				c.pos = c.from.lerp(c.to, minf(u, 1.0))
				up = (0.07 if c.state != "skip" else 0.035) * sin(minf(u, 1.0) * PI)
				var d := c.to - c.from
				c.yaw = atan2(d.x, d.z)
				if u >= 1.0:
					if c.state == "plop":
						ring(water, 0.35)
						_show(band, c, -1)
						c.state = "under"
						c.wait = _rng.randf_range(6.0, 12.0)
						continue
					if c.state == "out":
						c.yaw += PI   # looking back at the water
					c.state = "sit"
					c.wait = _rng.randf_range(2.5, 7.0)
					c.t = 0.0
			"sit":
				if c.wait <= 0.0:
					c.wait = _rng.randf_range(3.0, 8.0)
					c.t = 0.0
					if _rng.randf() < 0.4:   # a skip along the mud
						var q := c.home + Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.15, 0.15))
						var wd := Terrain.water_dist(q.x, q.z)
						if wd > 0.02 and wd < 0.14 and terrain.bars(_flat(q), 0.08).is_empty():
							c.from = c.pos
							c.to = Vector3(q.x, c.pos.y, q.z)
							c.state = "skip"
							_note(band, "skip", 0.0)
					else:
						c.aux.x = 1.7   # the sail up for a while
						_note(band, "fin", 2.0)
				c.aux.x -= dt
		if c.state != "plop":
			c.pos.y = maxf(ground_y(_flat(c.pos)), Terrain.WATER_Y + 0.004)
		_show(band, c, 1 if c.state == "sit" and c.aux.x > 0.0 else 0, _xf_at(c, 1.25, -0.25 if up > 0.0 else 0.0, up))
	if under == band.all.size() and not band.want:
		band.state = "away"
		band.at = -1

## A green turtle on the beach of Redang, on a few nights only: she heaves herself up out of the sea, lies a long
## while where the sand is dry, and goes back the way she came. While people are near she lies quite still.
func _turtle(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _dark_spot(band)
		if band.at < 0:
			return
		var e: Array = band.spots[band.at]
		c.pos = e[0]
		c.yaw = atan2(e[1].x - e[0].x, e[1].z - e[0].z)
		band.state = "up"
		ring(c.pos, 0.9)
		_note(band, "landing", 10.0)
	if band.state == "gone":
		if not band.want:
			band.state = "away"
			band.at = -1
		return
	if band.at >= band.spots.size():
		_hide(band)
		return
	var sea: Vector3 = band.spots[band.at][0]
	var nest: Vector3 = band.spots[band.at][1]
	var still := person_near(_flat(c.pos), 1.5) != null
	var heave := maxf(0.0, sin(clock * 2.3))   # a pull of the flippers, and a rest
	if still:
		_note(band, "still", 0.0)
	match band.state:
		"up":
			if not band.want:
				band.state = "down"
			elif not still and _step(c, nest, 0.14 * heave, dt, 2.0):
				band.state = "nest"
				band.wait = _rng.randf_range(28.0, 42.0)
				_note(band, "nest", 8.0)
		"nest":
			band.wait -= dt
			if band.wait <= 0.0 or not band.want:
				band.state = "down"
				_note(band, "return", 8.0)
		"down":
			if not still and _step(c, sea, 0.16 * heave, dt, 1.5):
				ring(sea, 0.9)
				_show(band, c, -1)
				band.state = "gone"
				return
	var wet := _settle(c)
	var rock := 0.05 * sin(clock * 2.3) if not still and band.state != "nest" else (0.03 * sin(clock * 1.1) if band.state == "nest" and not still else 0.0)
	_show(band, c, 0, _xf_at(c, 1.0, -0.06 * heave if band.state != "nest" and not still else 0.0, -0.02 if wet else 0.0, rock))

## A heron in the shallows at dusk: it stands quite still, takes a slow step, and strikes; it flaps off on slow
## wings to another stretch of bank when somebody comes along.
func _heron(band: Band, dt: float) -> void:
	var c: Critter = band.all[0]
	if band.state == "away":
		if not band.want:
			return
		band.at = _near_spot(band)
		if band.at < 0:
			return
		c.to = band.spots[band.at][0]
		c.from = _afar(c.to)
		c.pos = c.from
		c.state = "fly"
		c.t = 0.0
		c.over = 0.0
		band.state = "on"
	c.t += dt
	match c.state:
		"fly":
			if c.over <= 0.0:
				c.over = clear_lift(c.from, c.to, 0.7, 0.0, 0.0)
			var secs := maxf(1.6, c.from.distance_to(c.to) / 2.0)
			var u := c.t / secs
			if u >= 1.0:
				if band.at < 0:
					_show(band, c, -1)
					c.state = "away"
					band.state = "away"
					return
				c.pos = c.to
				c.state = "stand"
				c.t = 0.0
				c.wait = _rng.randf_range(7.0, 16.0)
				c.yaw = float(band.spots[band.at][1])
				c.aux.y = c.yaw
				return
			var p := arc(c.from, c.to, u, c.over, 0.0, 0.0)
			c.pos = p
			_show(band, c, 2, _flying(p, arc(c.from, c.to, minf(u + 0.02, 1.0), c.over, 0.0, 0.0) - p))
		"stand", "strike", "stalk":
			c.wait -= dt
			var who := person_near(_flat(c.pos), 1.7, true)
			if not band.want or (who != null and c.t > 3.0) or not _home_ok(band, band.at):
				c.from = c.pos
				c.state = "fly"
				c.t = 0.0
				c.over = 0.0
				var to := _near_spot(band, band.at) if band.want else -1
				band.at = to
				c.to = band.spots[to][0] if to >= 0 else _afar(c.pos)
				_note(band, "flap", 5.0)
				return
			if c.state == "strike" and c.t > 0.55:
				c.state = "stand"
			elif c.state == "stalk":
				if _step(c, c.to, 0.06, dt, 2.0):
					c.state = "stand"
			elif c.wait <= 0.0:
				c.wait = _rng.randf_range(8.0, 18.0)
				if _rng.randf() < 0.5:
					c.state = "strike"
					c.t = 0.0
					ring(c.pos + Vector3(sin(c.yaw), 0, cos(c.yaw)) * 0.13, 0.35)
					_note(band, "strike", 4.0)
				else:   # a slow step along the shallows
					var q := c.pos + Vector3(cos(c.yaw), 0, -sin(c.yaw)) * (0.2 if _rng.randf() < 0.5 else -0.2)
					var wd := Terrain.water_dist(q.x, q.z)
					if wd < -0.04 and wd > -0.2 and calm_water(_flat(q), 0.02):
						c.to = q
						c.state = "stalk"
						_note(band, "stalk", 3.0)
			_show(band, c, 1 if c.state == "strike" else 0, _xf_at(c, 1.0, 0.0, absf(sin(clock * 3.0)) * 0.01 if c.state == "stalk" else 0.0))

# ---------- in the air ----------

## Where a flier is at a moment on its own endless winding way round a middle: wide loops that never repeat.
func _loop(c: Critter, t: float, mid: Vector3, r: float, h: float, w: float, swing: float) -> Vector3:
	var a := w * (1.0 + 0.31 * c.ph) * t + c.ph * 40.0
	var b := w * 1.37 * (1.0 + 0.2 * fmod(c.ph * 7.0, 1.0)) * t + c.ph * 91.0
	return mid + Vector3(r * sin(a), h + swing * sin(w * 0.9 * t + c.ph * 17.0) + 0.25 * swing * sin(w * 7.1 * t + c.ph * 5.0), r * 0.8 * sin(b))

const BATS_OVER := 2.6     # above the ground: over the houses, though none stands just there

static func _bat_dip(t: float, phase: float) -> float:
	return pow(maxf(0.0, sin(t * 0.45 + phase * 30.0)), 10.0)

## Small bats at nightfall: they come out and hunt over the roofs, each on its own crooked way, over whatever part
## of the kampung is being looked at.
func _bats(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.state = "on"
		band.t = 0.0
		_air_mid = band.spots[0]
	band.t = move_toward(band.t, 1.0 if band.want else 0.0, dt * 0.4)
	if band.t <= 0.0:
		_hide(band)
		return
	if rig != null:
		var to := Vector3(clampf(rig.target.x, 6.0, Terrain.N - 6.0), 0, clampf(rig.target.z, 6.0, Terrain.SEA_Z - 4.0))
		_air_mid = _air_mid.move_toward(to, dt * 0.8)
	# Sample the entire swoop at both times so the head follows the dive and recovery.
	const AHEAD := 0.05
	var next_t := move_toward(band.t, 1.0 if band.want else 0.0, AHEAD * 0.4)
	for c in band.all:
		var radius := 3.0 + c.ph * 2.5
		var height := 0.8 + c.ph * 0.8
		var p := _loop(c, clock, _air_mid, radius, height, 0.8, 0.3)
		var q := _loop(c, clock + AHEAD, _air_mid, radius, height, 0.8, 0.3)
		var on_ := _loop(c, clock + AHEAD * 4.0, _air_mid, radius, height, 0.8, 0.3)
		# over the hills, the roofs and the trees that lie here and a little way on, never among them
		var want := BATS_OVER + maxf(ground_y(Vector2(p.x, p.z)), 0.0)
		for k in 3:
			var o := _loop(c, clock + 0.45 * k, _air_mid, radius, height, 0.8, 0.3)
			want = maxf(want, below(o))
		c.over = want if c.over <= 0.0 else move_toward(c.over, want, dt * 1.6)
		p.y += c.over
		q.y += c.over
		var dip := _bat_dip(clock, c.ph)
		p.y += (1.0 - band.t) * 5.0 - 0.55 * dip
		q.y += (1.0 - next_t) * 5.0 - 0.55 * _bat_dip(clock + AHEAD, c.ph)
		if dip > 0.8 and c.k == 0:
			_note(band, "swoop", 2.0)
		c.pos = p
		var way := q - p
		way.y = clampf(way.y, -0.45 * Vector2(way.x, way.z).length() - 0.01, 0.45 * Vector2(way.x, way.z).length() + 0.01)   # (it never stands on its head where it turns)
		_show(band, c, 0, _flying(p, way, 1.0, lean(q - p, on_ - q, 1.6)))
	if fmod(clock, 5.0) < dt:
		_note(band, "hunt", 3.0)

## Swallows: by day they skim low over the water after insects, each on its own winding way; at dusk they come in
## together, wheel over the roofs and settle in a row on a ridge for the night; at dawn they are off again. On the
## ridge they fly up and round when somebody passes under the eaves, and settle again.
func _swallows(band: Band, dt: float) -> void:
	var roost := hour() == "dusk" or hour() == "night"
	var water: Array = (bands["ikan"] as Band).spots
	if band.state == "away":
		if not band.want:
			return
		if roost or water.is_empty():
			_arrive(band)
		else:
			_skim(band, true)
		return
	match band.state:
		"up":
			var perch := func(c: Critter) -> Vector3:
				var pts: PackedVector3Array = band.spots[band.next][1]
				return pts[c.k] if c.k < pts.size() else Vector3.INF
			if band.next >= band.spots.size():
				band.next = -1
			if _in_air(band, dt, 1, perch, 3.4, 1.5, 1.5):
				band.at = band.next
				band.state = "sit" if band.at >= 0 else "away"
				band.t = 0.0
				if band.at >= 0:
					_note(band, "roost", 6.0)
		"sit":
			band.t += dt
			if band.at >= band.spots.size():
				_flush(band, "moved")
				return
			var mid := _spot_mid(band, band.at)
			if not band.want:
				_flush(band, "leave")
			elif not roost and not water.is_empty():
				_skim(band, false)
				_note(band, "dawn", 8.0)
			elif band.t > 12.0 and person_near(_flat(mid), 0.9, true) != null:
				_flush(band, "flush", band.at)
			else:
				var asleep := hour() == "night"
				for c in band.all:
					if c.state != "sit":
						continue
					c.wait -= dt
					if c.wait <= 0.0 and not asleep:
						c.wait = _rng.randf_range(2.0, 7.0)
						c.aux.y = c.yaw + _rng.randf_range(-1.2, 1.2)
						c.t = 0.0
						_note(band, "preen", 0.0)
					c.t += dt
					c.yaw = lerp_angle(c.yaw, c.aux.y, minf(1.0, dt * 5.0)) if c.aux.y != 0.0 else c.yaw
					_show(band, c, 0, _xf_at(c, 1.0, 0.0, 0.0, 0.45 * sin(c.t * 8.0) if c.t < 1.2 and not asleep else 0.0))
		"skim":
			var mid: Vector3 = band.all[0].home
			var r := band.all[0].aux.x
			if not band.want or roost:
				band.at = -1
				_flush(band, "leave" if not band.want else "home", -2 if not band.want else _rng.randi() % band.spots.size())
				return
			band.t += dt
			if band.t > 40.0:   # on to another stretch of water
				band.t = 0.0
				var p := _water_in_view(water)
				for c in band.all:
					c.home = p
			for c in band.all:
				c.t += dt
				c.to = c.to.move_toward(c.home, dt * 1.2)   # (the middle of its loops, drifting to where they hunt now)
				var p := _loop(c, clock, c.to, r, 0.42, 1.5, 0.13)
				var q := _loop(c, clock + 0.04, c.to, r, 0.42, 1.5, 0.13)
				var on_ := _loop(c, clock + 0.12, c.to, r, 0.42, 1.5, 0.13)
				if c.t < c.wait:   # still on its way in
					var u := maxf(c.t, 0.0) / c.wait
					var v := minf(1.0, u + 0.02)
					var home_ := p
					if c.over <= 0.0:
						c.over = clear_lift(c.from, home_, 0.4, 0.0, 0.0)
					p = arc(c.from, home_, u, c.over, 0.0, 0.0)
					q = arc(c.from, q, v, c.over, 0.0, 0.0)
					on_ = q + (q - p)
				c.pos = p
				_show(band, c, 1, _flying(p, q - p, 1.0, lean(q - p, on_ - q, 1.2)))
			if fmod(clock, 6.0) < dt:
				_note(band, "skim", 3.0)

## The swallows go hunting over a stretch of open water (fresh: they come in from afar).
func _skim(band: Band, fresh: bool) -> void:
	var water: Array = (bands["ikan"] as Band).spots
	var mid := _water_in_view(water)
	var r := clampf(-Terrain.water_dist(mid.x, mid.z) + 0.15, 0.35, 1.0)
	band.state = "skim"
	band.t = 0.0
	band.at = -1
	for c in band.all:
		c.home = mid
		c.to = mid
		c.aux = Vector3(r, 0, 0)
		c.from = _afar(mid) + Vector3(_rng.randf_range(-1.0, 1.0), 0, _rng.randf_range(-1.0, 1.0)) if fresh else c.pos
		c.pos = c.from
		c.state = "skim"
		c.over = 0.0
		c.t = -_rng.randf() * 1.2
		c.wait = 3.5 if fresh else 2.0

const CROSSING := 17.0

## A pair of hornbills over the forests of Borneo: every little while they cross high over the land, one a little
## behind the other, on slow loud wings; every other time they wheel once round on the way.
func _hornbills(band: Band, dt: float) -> void:
	if band.state == "away":
		if not band.want:
			return
		band.state = "wait"
		band.wait = _rng.randf_range(4.0, 12.0)
	if band.state == "wait":
		band.wait -= dt
		if not band.want:
			band.state = "away"
		elif band.wait <= 0.0:
			var a := _rng.randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			var h := 5.6
			var lift := h / CamRig.DIR.y   # (towards the camera, so that they cross the middle of the picture)
			var near: Vector3 = rig.target if rig != null else band.spots[0]
			var hill := 0.0
			for k in 9:   # (above the highest hill on the way)
				var q := near + dir * CROSSING * (k - 4) / 4.0
				hill = maxf(hill, ground_y(Vector2(clampf(q.x, 1.0, Terrain.N - 1.0), clampf(q.z, 1.0, Terrain.N - 1.0))))
			h += hill
			lift = h / CamRig.DIR.y
			var eye := CamRig.out(Vector3(lift, 0, lift))
			var mid := near + Vector3(eye.x + _rng.randf_range(-2.5, 2.5), h, eye.z + _rng.randf_range(-2.5, 2.5))
			band.all[0].from = mid - dir * CROSSING
			band.all[0].to = mid + dir * CROSSING
			band.state = "cross"
			band.t = 0.0
			band.next = 1 - maxi(band.next, 0)   # every other time they wheel once on the way
			_note(band, "cross", 14.0)
		return
	var wheels := band.next == 1
	band.t += dt / (CROSSING * (1.25 if wheels else 0.9))
	var from := band.all[0].from
	var dir := (band.all[0].to - from).normalized()
	var side := Vector3(dir.z, 0, -dir.x)
	for c in band.all:
		var u := band.t - 0.012 * c.k   # the second a little behind the first
		var p := from.lerp(band.all[0].to, u)
		var ahead := dir
		if wheels:
			if u < 0.38:
				p = from.lerp(band.all[0].to, u / 0.76)
			elif u < 0.62:   # once round, over the middle of the way
				var a := (u - 0.38) / 0.24 * TAU
				var mid := from.lerp(band.all[0].to, 0.5)
				p = mid + side * 2.4 * (1.0 - cos(a)) + dir * 2.4 * sin(a)
				ahead = dir * cos(a) + side * sin(a)
				if c.k == 0 and absf(a - PI) < 0.1:
					_note(band, "wheel", 6.0)
			else:
				p = from.lerp(band.all[0].to, 0.5 + (u - 0.62) / 0.76)
		p += side * 0.5 * c.k + Vector3.UP * sin(band.t * 14.0 + c.k) * 0.3
		c.pos = p
		_show(band, c, 0, _flying(p, ahead + Vector3.UP * 0.05 * cos(band.t * 14.0 + c.k), 1.0, 0.35 if wheels and u > 0.38 and u < 0.62 else 0.0))
	if band.t >= 1.0:
		for c in band.all:
			_show(band, c, -1)
		band.state = "wait"
		band.wait = _rng.randf_range(35.0, 70.0)

# ---------- under the finger ----------

## The animal under a screen point: [kind, where] ([]: none). Only from near enough to tell one from another.
func pick(sp: Vector2, radius := 34.0) -> Array:
	var best: Array = []
	if rig == null or rig.zoom >= FAR:
		return best
	var bd := radius
	for id: String in bands:
		var band: Band = bands[id]
		if not band.out():
			continue
		for p: Vector3 in _places(band):
			var d := rig.screen_of(p).distance_to(sp)
			if d < bd:
				bd = d
				best = [id, p]
	if game != null and game.agents != null and game.agents.kith != null:
		for pet: Kin.Pet in game.agents.kith.pets:
			if pet.node != null and is_instance_valid(pet.node) and pet.node.visible:
				var d := rig.screen_of(pet.node.position + Vector3(0, 0.08, 0)).distance_to(sp)
				if d < bd:
					bd = d
					best = ["kucing" if pet.cat else "ayam", pet.node.position]
	return best

## Where the animals of a band are now.
func _places(band: Band) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in band.all:
		if c.pose >= 0:
			out.append(c.pos)
	for n in band.props:
		if n.visible and band.id == "kelip":
			out.append(n.position + Vector3(0, 1.0, 0))
	if band.id == "ikan" and band.stir > 0.0 and band.at >= 0 and band.at < band.spots.size():
		out.append(band.spots[band.at])
	return out

static func name_of(id: String) -> Array:
	return KINDS[id]["n"] if KINDS.has(id) else OTHERS[id]["n"]

static func fact_of(id: String) -> Array:
	return KINDS[id]["d"] if KINDS.has(id) else OTHERS[id]["d"]

## A tap on the map: the name of the animal there, in one small line (in the player's language first, then the other
## two), and the first time one plain fact about it. False: no animal there.
func tap(sp: Vector2, man: Agents.Unit = null) -> bool:
	var hit := pick(sp)
	if hit.is_empty():
		return false
	if man != null and man.node != null and is_instance_valid(man.node):   # somebody is under the finger as well: whoever is nearer to it
		var base := man.node.global_position
		var near := Geometry2D.get_closest_point_to_segment(sp, rig.screen_of(base), rig.screen_of(base + Vector3.UP * 0.6))
		if near.distance_to(sp) <= rig.screen_of(hit[1]).distance_to(sp):
			return false
	show_tag(hit[0], hit[1])
	return true

func show_tag(id: String, at: Vector3) -> void:
	if main == null or main.get("ui") == null:
		return
	var ui: UI = main.ui
	if _tag != null and is_instance_valid(_tag):
		_tag.queue_free()
	var names := name_of(id)
	var first := not told.has(id)
	told[id] = true
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.93), UI.R_CHIP, UI.GOLD, 1, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ui.lbl(str(names[L.lang]), 17, UI.CREAM))
	var rest := PackedStringArray()
	for k in 3:
		if k != L.lang:
			rest.append(str(names[k]))
	h.add_child(ui.lbl(" · ".join(rest), 14, Color(UI.CREAM, 0.72)))
	v.add_child(h)
	if first:
		var fact := ui.lbl(str(fact_of(id)[L.lang]), 14, Color(UI.CREAM, 0.9), true)
		fact.custom_minimum_size = Vector2(minf(250.0, ui.text_w(fact.text, 14) + 4.0), 0)
		v.add_child(fact)
	p.add_child(v)
	p.modulate.a = 0.0
	p.set_meta(&"kind", id)
	ui.floats.add_child(p)
	_tag = p
	_tag_t = 0.0
	_tag_for = at
	_tag_life = 5.5 if first else 2.6

func _run_tag(dt: float) -> void:
	if _tag == null or not is_instance_valid(_tag):
		_tag = null
		return
	_tag_t += dt / maxf(Engine.time_scale, 0.01)
	if _tag_t > _tag_life or rig == null:
		_tag.queue_free()
		_tag = null
		return
	_tag.reset_size()
	var sz := _tag.size
	var vp := rig.vp_size()
	var at := rig.screen_of(_tag_for + Vector3(0, 0.25, 0))
	_tag.position = Vector2(clampf(at.x - sz.x * 0.5, 6.0, maxf(6.0, vp.x - sz.x - 6.0)), clampf(at.y - sz.y - 14.0, 6.0, maxf(6.0, vp.y - sz.y - 6.0)))
	_tag.modulate.a = clampf(minf(_tag_t * 7.0, (_tag_life - _tag_t) * 3.0), 0.0, 1.0)

# ---------- for others ----------

## Where something small is going on right now, the liveliest first: [{"kind", "what", "at": Vector3, "worth": 0..1}].
## For a camera that looks for things worth showing. Empty when nothing is, or there is no kampung on screen.
static func sights() -> Array:
	var out: Array = []
	if live == null or not is_instance_valid(live):
		return out
	for id: String in live.bands:
		var band: Band = live.bands[id]
		if not band.out():
			continue
		var pl := live._places(band)
		if pl.is_empty():
			continue
		var mid := Vector3.ZERO
		for p in pl:
			mid += p
		mid /= pl.size()
		out.append({"kind": id, "what": band.what if band.stir > 0.0 else "", "at": mid, "worth": clampf(0.3 + band.stir * 0.14, 0.0, 1.0)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["worth"]) > float(b["worth"]))
	return out

## Who lives where on this land: [{"kind", "sound", "at": Vector3, "out": bool}], one entry for each place a kind
## has here (its roofs, its fields, its stretch of bank), whether it is out at this hour or not; and the cicadas of
## the forest's edge ("riang_riang"), which are only heard. For the ear.
static func who_is_where() -> Array:
	var out: Array = []
	if live == null or not is_instance_valid(live):
		return out
	for id: String in live.bands:
		var band: Band = live.bands[id]
		for k in mini(band.spots.size(), 6):
			out.append({"kind": id, "sound": str(band.def.get("sound", "")), "at": live._spot_mid(band, k), "out": band.out() and (band.at == k or band.at < 0)})
	# the cicadas are heard and never seen: where the forest's edge is, for whoever makes their sound
	var loud := live.sky != null and not live.sky.raining and (live.hour() == "dusk" or live.hour() == "day")
	for k in mini(live._edges.size(), 8):
		out.append({"kind": "riang_riang", "sound": "cicada", "at": live._edges[k][0], "out": loud})
	return out
