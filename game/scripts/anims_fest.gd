class_name AnimsFest
extends RefCounted
## Worship, festivals, ceremonies, music, dance, remembrance and play. How animations are written: see anim.gd.
##
## Notes for whoever stages these:
## - People who move together (prayer rows, dancers, bands, bearers, the two sides of a game) are given their own tempo
##   by the rig; the functions marked "together" take it out again (_uni), so everybody fed the SAME clock t is in step.
## - Partner animations give the distance D between the two figures (measured in tiles, both adults unless noted) and
##   expect them to face each other. Things that stand on the ground come as the slots prop / prop2 in front of the
##   figure; where the scene already has the real thing (altar, grave, lamps), switch them off with
##   Chars.set_item(node, "prop", "none").
## - Walks (stride > 0) step on the spot while the figure stands still, so a procession may halt without another animation.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST
const TINY := 0.001

static func install() -> void:
	_items()
	# worship
	Anim.register("solat", {"keys": SOLAT, "fn": _solat, "items": {"prop": "sejadah"}, "face": "calm", "seated": true, "blend": 0.5})
	Anim.register("doa", {"fn": _doa, "len": 7.0, "face": "calm", "blend": 0.5})
	Anim.register("incense", {"fn": _incense, "len": 10.0, "items": {"r": "joss", "prop": "censer", "prop2": "joss_set"}, "face": "calm"})
	Anim.register("kneel_pray", {"fn": _kneel_pray, "len": 8.0, "seated": true, "items": {"prop": "cushion"}, "face": "calm"})
	Anim.register("aarti", {"fn": _aarti, "len": 10.0, "items": {"l": "aarti_lamp"}, "face": "calm"})
	Anim.register("bell", {"fn": _bell, "len": 4.8, "items": {"r": "hand_bell"}, "face": "calm"})
	Anim.register("offer", {"fn": _offer, "len": 6.0, "loop": false, "items": {"both": "offer_tray"}, "face": "calm"})
	Anim.register("chant", {"fn": _chant, "len": 6.4, "items": {"r": "chime"}, "face": "calm", "variants": 2})
	Anim.register("miring", {"fn": _miring, "len": 10.0, "seated": true, "items": {"l": "plate", "prop": "miring_mat"}, "face": "calm"})
	Anim.register("bless", {"fn": _bless, "len": 5.0, "items": {"l": "water_bowl", "r": "sprig"}, "face": "calm"})
	# festivals
	Anim.register("kavadi_walk", {"fn": _kavadi_walk, "len": 4.8, "stride": 0.34, "rate_max": 0.6, "pace": 0.16, "items": {"shoulder": "kavadi"}, "face": "calm"})
	Anim.register("pot_walk", {"fn": _pot_walk, "len": 1.2, "stride": 0.17, "rate_max": 1.6, "pace": 0.2, "items": {"head": "paal_kudam"}, "face": "calm"})
	Anim.register("firewalk", {"fn": _firewalk, "len": 0.72, "stride": 0.2, "rate_max": 2.2, "pace": 0.45, "face": "focus"})
	Anim.register("milk_step", {"fn": _milk_step, "len": 6.0, "face": "calm"})
	Anim.register("lamp_light", {"fn": _lamp_light, "len": 13.0, "seated": true, "items": {"r": "taper", "prop": "lamps_0"}, "face": "focus"})
	Anim.register("kolam_draw", {"fn": _kolam_draw, "len": 16.0, "seated": true, "items": {"l": "powder_bowl", "prop": "kolam_0", "prop2": "powder"}, "face": "focus"})
	Anim.register("salam_elder", {"fn": _salam_elder, "len": 7.0, "seated": true, "face": "calm"})
	Anim.register("salam_receive", {"fn": _salam_receive, "len": 7.0, "seated": true, "face": "happy"})
	Anim.register("ang_pow", {"fn": _ang_pow, "len": 6.0, "items": {"both": "red_packet"}, "face": "happy"})
	Anim.register("ang_pow_take", {"fn": _ang_pow_take, "len": 6.0, "face": "happy"})
	Anim.register("toss", {"fn": _toss, "len": 3.2, "items": {"r": "chopsticks", "prop": "shreds"}, "face": "cheer"})
	Anim.register("lantern_walk", {"fn": _lantern_walk, "len": 1.1, "stride": 0.24, "rate_max": 1.8, "pace": 0.25, "items": {"r": "lantern_hand"}, "face": "happy"})
	Anim.register("sparkler", {"fn": _sparkler, "len": 8.0, "items": {"r": "sparkler"}, "face": "cheer"})
	Anim.register("cracker", {"fn": _cracker, "len": 9.0, "items": {"r": "fuse_stick", "prop": "cracker_string", "prop2": "cracker_pole"}, "face": "focus"})
	Anim.register("cannon", {"fn": _cannon, "len": 7.0, "items": {"r": "fuse_stick"}, "face": "focus"})
	Anim.register("drum_lion", {"fn": _drum_lion, "len": 4.8, "items": {"r": "drumstick", "l": "drumstick"}, "face": "happy"})
	Anim.register("cymbals", {"fn": _cymbals, "len": 2.4, "items": {"r": "cymbal_r", "l": "cymbal_l"}, "face": "happy"})
	Anim.register("gong_beat", {"fn": _gong_beat, "len": 2.4, "items": {"r": "gong_mallet", "l": "gong_hand"}, "face": "happy"})
	Anim.register("buddha_tease", {"fn": _buddha_tease, "len": 6.4, "items": {"r": "fan_hand", "head": "buddha_head"}, "face": "happy"})
	Anim.register("ketupat_weave", {"fn": _ketupat_weave, "len": 6.0, "seated": true, "items": {"l": "ketupat_half", "prop": "ketupat_heap"}, "face": "happy"})
	# dance and music
	Anim.register("sumazau", {"fn": _sumazau, "len": 12.8, "face": "happy"})
	Anim.register("magavau", {"fn": _magavau, "len": 1.6, "stride": 0.13, "rate_max": 1.2, "pace": 0.1, "items": {"r": "padi"}, "face": "calm"})
	Anim.register("magavau_lead", {"fn": _magavau_lead, "len": 1.6, "stride": 0.13, "rate_max": 1.2, "pace": 0.1, "items": {"r": "padi"}, "face": "calm"})
	Anim.register("ngajat", {"fn": _ngajat, "len": 12.8, "items": {"l": "terabai"}, "face": "focus"})
	Anim.register("tuak_toast", {"fn": _tuak_toast, "len": 6.0, "items": {"r": "tuak_cup"}, "face": "happy"})
	Anim.register("joget", {"fn": _joget, "len": 4.8, "face": "happy"})
	Anim.register("kolattam", {"fn": _kolattam, "len": 4.0, "items": {"r": "kolat", "l": "kolat"}, "face": "happy"})
	Anim.register("kompang", {"fn": _kompang, "len": 1.6, "items": {"l": "kompang"}, "face": "happy"})
	Anim.register("kompang_walk", {"fn": _kompang_walk, "len": 1.6, "stride": 0.2, "rate_max": 1.2, "pace": 0.15, "items": {"l": "kompang"}, "face": "happy"})
	Anim.register("rebana_sit", {"fn": _rebana_sit, "len": 3.2, "seated": true, "items": {"prop": "rebana"}, "face": "happy"})
	Anim.register("dalang", {"fn": _dalang, "len": 12.0, "seated": true, "face": "talk"})
	Anim.register("flute", {"fn": _flute, "len": 6.4, "items": {"r": "flute"}, "face": "calm"})
	Anim.register("erhu", {"fn": _erhu, "len": 6.4, "seated": true, "items": {"r": "erhu_bow", "l": "erhu"}, "face": "calm"})
	Anim.register("sape", {"fn": _sape, "len": 6.4, "seated": true, "items": {"prop": "sape"}, "face": "calm"})
	Anim.register("sing", {"fn": _sing, "len": 9.6, "face": "happy"})
	# ceremony and remembrance
	Anim.register("procession", {"fn": _procession, "len": 1.5, "stride": 0.17, "rate_max": 1.3, "pace": 0.16, "items": {"r": "payung"}, "face": "calm"})
	Anim.register("bier_carry", {"fn": _bier_carry, "len": 1.5, "stride": 0.14, "rate_max": 1.2, "pace": 0.13, "face": "sad"})
	Anim.register("bier_carry_l", {"fn": _bier_carry_l, "len": 1.5, "stride": 0.14, "rate_max": 1.2, "pace": 0.13, "face": "sad"})
	Anim.register("bier_lead", {"fn": _bier_lead, "len": 1.5, "stride": 0.14, "rate_max": 1.2, "pace": 0.13, "face": "sad", "items": {"prop": "bier"}})
	Anim.register("grave_tend", {"fn": _grave_tend, "len": 15.0, "seated": true, "items": {"prop": "leaves", "prop2": "water"}, "face": "calm"})
	Anim.register("grave_pray", {"fn": _grave_pray, "len": 9.0, "seated": true, "face": "calm", "blend": 0.5})
	Anim.register("paper_burn", {"fn": _paper_burn, "len": 7.0, "items": {"l": "paper_stack", "prop": "brazier", "prop2": "paper"}, "face": "calm"})
	Anim.register("watch", {"fn": _watch, "len": 4.0, "face": "happy", "variants": 6})
	Anim.register("fireworks_watch", {"fn": _fireworks_watch, "len": 3.0, "face": "surprise", "variants": 5})
	# games
	Anim.register("kite", {"fn": _kite, "len": 9.0, "items": {"l": "reel", "prop": "wau_fly", "prop2": "line"}, "face": "happy"})
	Anim.register("kite_led", {"fn": _kite_led, "len": 9.0, "items": {"l": "reel"}, "face": "happy"})
	Anim.register("gasing", {"fn": _gasing, "len": 11.0, "items": {"prop": "gasing_top", "prop2": "cord"}, "face": "focus"})
	Anim.register("congkak", {"fn": _congkak, "len": 12.0, "seated": true, "items": {"prop": "congkak"}, "face": "happy"})
	Anim.register("congkak_b", {"fn": _congkak_b, "len": 12.0, "seated": true, "face": "happy"})
	Anim.register("sepak", {"fn": _sepak, "len": 2.0, "items": {"prop": "raga_ball"}, "face": "happy"})
	Anim.register("sepak_b", {"fn": _sepak_b, "len": 2.0, "face": "happy"})
	Anim.register("sepak_solo", {"fn": _sepak_solo, "len": 4.8, "items": {"prop": "raga_ball"}, "face": "happy"})
	Anim.register("batu_seremban", {"fn": _batu, "len": 6.4, "seated": true, "items": {"prop": "stones_4", "prop2": "stones_1"}, "face": "focus"})
	Anim.register("marbles", {"fn": _marbles, "len": 6.0, "seated": true, "items": {"prop": "marble_a", "prop2": "marble_b"}, "face": "focus"})
	Anim.register("tag", {"fn": _tag, "len": 0.46, "stride": 0.5, "rate_max": 3.2, "pace": 1.1, "face": "laugh"})
	Anim.register("hide_count", {"fn": _hide_count, "len": 11.0, "face": "happy"})
	Anim.register("skip_rope", {"fn": _skip_rope, "len": 0.75, "items": {"prop": "rope"}, "face": "happy"})
	Anim.register("cat_play", {"fn": _cat_play, "len": 9.0, "seated": true, "items": {"r": "string_toy", "prop": "cat"}, "face": "happy"})
	Anim.register("dance_free", {"fn": _dance_free, "len": 6.4, "face": "cheer"})

# ---------- things these animations use ----------

static func _items() -> void:
	for id: String in ["kavadi"]:
		Anim.register_item(id, ModelsFest.mesh.bind(id), "shoulder")
	Anim.register_item("paal_kudam", ModelsFest.mesh.bind("paal_kudam"), "head")
	for id: String in ["lantern_hand", "sparkler", "fan_hand"]:
		Anim.register_item(id, ModelsFest.mesh.bind(id), "r")
	for id: String in ["bier", "wau_fly", "congkak", "raga_ball"]:
		Anim.register_item(id, ModelsFest.mesh.bind(id), "prop")
	for id: String in ["joss", "hand_bell", "chime", "sprig", "taper", "chopsticks", "fuse_stick", "drumstick", "cymbal_r", "gong_mallet", "tuak_cup", "kolat", "flute",
			"erhu_bow", "payung", "panji", "kendi", "petals", "seeds", "string_toy", "paddle", "ketupat_leaf"]:
		Anim.register_item(id, _item.bind(id), "r")
	for id: String in ["aarti_lamp", "plate", "water_bowl", "powder_bowl", "cymbal_l", "gong_hand", "terabai", "kompang", "erhu", "paper_stack", "reel", "petal_basket", "ketupat_half"]:
		Anim.register_item(id, _item.bind(id), "l")
	for id: String in ["offer_tray", "red_packet"]:
		Anim.register_item(id, _item.bind(id), "both")
	Anim.register_item("buddha_head", _item.bind("buddha_head"), "head")
	Anim.register_item("buddha_head_s", _item.bind("buddha_head_s"), "head")   # children's heads are bigger
	for id: String in ["sejadah", "censer", "joss_set", "cushion", "miring_mat", "lamps_0", "lamps_1", "lamps_2", "lamps_3", "kolam_0", "kolam_0a", "kolam_0b", "kolam_0c", "kolam_1", "kolam_2", "kolam_3", "powder", "shreds",
			"cracker_string", "cracker_pole", "rebana", "sape", "leaves", "water", "brazier", "paper", "line", "gasing_top", "cord", "stones_4", "stones_3", "stones_1", "marble_a", "marble_b",
			"rope", "cat", "ketupat_heap"]:
		Anim.register_item(id, _item.bind(id), "prop")

const WOODC := Color(0.5, 0.33, 0.19)
const BRASS := Color(0.9, 0.66, 0.26)
const BAMBOO := Color(0.82, 0.7, 0.4)
const RED := Color(0.86, 0.14, 0.1)
const GOLD := Color(0.95, 0.75, 0.22)
const SKINC := Color(0.95, 0.88, 0.72)     # drum hide
const CLAY := Color(0.7, 0.38, 0.24)
const LEAFC := Color(0.28, 0.56, 0.24)
const EMBER := Color(1.0, 0.45, 0.12)

static func _pts(a: Array) -> PackedVector3Array:
	return PackedVector3Array(a)

## Straight stick between two points.
static func _rod(b: MB, a: Vector3, c: Vector3, r: float, col: Color, mat := MB.COL, seg := 5, r1 := -1.0) -> void:
	b.tube(_pts([a, c]), r, col, mat, seg, r1)

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	match id:
		"sejadah":   # prayer mat: a plain niche and border, no lettering; head end towards +z
			b.box(0.3, 0.006, 0.56, 0, 0, 0.06, Color(0.16, 0.4, 0.34), MB.CLOTH)
			b.box(0.25, 0.0075, 0.5, 0, 0, 0.06, Color(0.86, 0.74, 0.48), MB.CLOTH)
			b.box(0.22, 0.009, 0.46, 0, 0, 0.06, Color(0.5, 0.14, 0.16), MB.CLOTH)
			for s: float in [-1.0, 1.0]:
				b.box(0.012, 0.0105, 0.2, s * 0.045, 0, 0.215, GOLD, MB.CLOTH, Vector3(0, s * 0.42 + PI, 0))
				for k in 7:
					b.box(0.006, 0.005, 0.02, (k - 3) * 0.045, 0, 0.06 + s * 0.29, Color(0.92, 0.86, 0.7))
		"joss":   # three thin sticks, tips aglow
			for k in 3:
				var x := (k - 1) * 0.009
				_rod(b, Vector3(x * 0.6, -0.035, 0), Vector3(x, 0.03, 0), 0.0038, RED, MB.COL, 4)
				_rod(b, Vector3(x, 0.03, 0), Vector3(x * 1.7, 0.135, 0), 0.0042, Color(0.8, 0.62, 0.34), MB.BAMBOO, 4)
				b.sph(0.0068, x * 1.7, 0.137, 0, EMBER, MB.FIRE, Vector3.ONE, 5, 3)
			b.smoke(0, 0.14, 0, Smoke.INCENSE, 0.36, 0.9)
		"censer":   # three-legged bronze pot on a low stand
			var bronze := Color(0.62, 0.46, 0.22)
			b.box(0.2, 0.02, 0.13, 0, 0.1, 0, Color(0.55, 0.14, 0.1), MB.WOOD)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.box(0.016, 0.1, 0.016, sx * 0.085, 0, sz * 0.05, Color(0.45, 0.12, 0.08), MB.WOOD)
			for k in 3:
				var a := TAU * k / 3.0 + 0.5
				b.cyl(0.009, 0.006, 0.02, cos(a) * 0.03, 0.12, sin(a) * 0.03, bronze, MB.GOLD, 5)
			b.lathe(PackedVector2Array([Vector2(0.022, 0), Vector2(0.046, 0.012), Vector2(0.05, 0.034), Vector2(0.04, 0.048), Vector2(0.05, 0.056)]), 0, 0.137, 0, bronze, MB.GOLD, 11)
			b.cyl(0.042, 0.042, 0.003, 0, 0.187, 0, Color(0.78, 0.74, 0.66), MB.COL, 10)
			for s: float in [-1.0, 1.0]:
				b.torus(0.014, 0.0045, s * 0.052, 0.186, 0, bronze, MB.GOLD, 8, 4, Vector3(PI * 0.5, 0, 0))
				b.sph(0.021, s * 0.078, 0.137, 0.0, Color(1.0, 0.55, 0.1), MB.FEATHER, Vector3.ONE, 7, 5)
		"joss_set":   # sticks standing in the ash
			for k in 3:
				var x := (k - 1) * 0.012
				_rod(b, Vector3(x, 0.0, 0), Vector3(x * 1.6, 0.1, 0.0), 0.004, Color(0.8, 0.62, 0.34), MB.BAMBOO, 4)
				b.sph(0.0066, x * 1.6, 0.102, 0, EMBER, MB.FIRE, Vector3.ONE, 5, 3)
			b.smoke(0, 0.105, 0, Smoke.INCENSE, 0.4, 0.9)
		"cushion":   # round kneeling cushion, for the knees and the hands
			b.lathe(PackedVector2Array([Vector2(0.002, 0), Vector2(0.115, 0.0), Vector2(0.125, 0.012), Vector2(0.11, 0.022), Vector2(0.002, 0.024)]), 0, 0, 0.0, Color(0.95, 0.72, 0.2), MB.SONGKET, 14)
			b.torus(0.122, 0.006, 0, 0.012, 0.0, RED, MB.ROPE, 14, 4)
		"aarti_lamp":   # brass tray with a five-wick lamp, flowers and vermilion; held at its edge
			b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.056, 0.002), Vector2(0.07, 0.014), Vector2(0.066, 0.016), Vector2(0.052, 0.007), Vector2(0.002, 0.005)]), -0.05, 0.012, 0.012, BRASS, MB.GOLD, 13)
			b.lathe(PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.007, 0.014), Vector2(0.02, 0.026), Vector2(0.024, 0.034), Vector2(0.003, 0.032)]), -0.05, 0.017, 0.012, GOLD, MB.GOLD, 9)
			for k in 5:
				var a := TAU * k / 5.0
				b.cyl(0.0, 0.0065, 0.026, -0.05 + cos(a) * 0.017, 0.049, 0.012 + sin(a) * 0.017, Color(1.0, 0.66, 0.2), MB.FIRE, 5)
			for k in 7:
				var a := TAU * k / 7.0 + 0.3
				b.sph(0.0105, -0.05 + cos(a) * 0.046, 0.023, 0.012 + sin(a) * 0.046, [Color(1.0, 0.55, 0.06), Color(0.99, 0.97, 0.9), Color(0.9, 0.2, 0.3)][k % 3], MB.FEATHER, Vector3(1, 0.7, 1), 5, 3)
		"hand_bell":   # brass bell hanging from the fist on a turned handle
			_rod(b, Vector3(0, 0.03, 0), Vector3(0, -0.035, 0), 0.0075, BRASS, MB.GOLD, 6)
			b.sph(0.0115, 0, 0.036, 0, BRASS, MB.GOLD, Vector3.ONE, 7, 5)
			b.lathe(PackedVector2Array([Vector2(0.044, -0.1), Vector2(0.034, -0.084), Vector2(0.027, -0.056), Vector2(0.018, -0.038), Vector2(0.002, -0.032)]), 0, 0, 0, BRASS, MB.GOLD, 11)
			b.torus(0.042, 0.004, 0, -0.098, 0, BRASS.lightened(0.15), MB.GOLD, 11, 3)
			b.sph(0.012, 0, -0.1, 0, WOODC.darkened(0.3), MB.WOOD, Vector3.ONE, 6, 4)
		"offer_tray":   # round tray of fruit, flowers and betel leaves, held at both rims
			b.lathe(PackedVector2Array([Vector2(0.002, -0.006), Vector2(0.075, -0.004), Vector2(0.094, 0.014), Vector2(0.088, 0.016), Vector2(0.07, 0.003), Vector2(0.002, 0.002)]), 0, 0, 0, BRASS, MB.GOLD, 14)
			for k in 7:
				var a := TAU * k / 7.0
				b.box(0.036, 0.003, 0.022, cos(a) * 0.062, 0.006, sin(a) * 0.062, LEAFC, MB.COL, Vector3(0, -a, 0.25))
			b.sph(0.026, -0.028, 0.024, 0.012, Color(1.0, 0.55, 0.1), MB.PEEL, Vector3.ONE, 8, 5)
			b.sph(0.026, 0.026, 0.024, 0.02, Color(0.95, 0.78, 0.22), MB.PEEL, Vector3.ONE, 8, 5)
			b.sph(0.026, 0.0, 0.024, -0.028, Color(0.86, 0.26, 0.2), MB.PEEL, Vector3.ONE, 8, 5)
			b.sph(0.022, 0.0, 0.054, 0.002, Color(0.6, 0.74, 0.3), MB.PEEL, Vector3.ONE, 8, 5)
			for k in 5:
				var a := TAU * k / 5.0 + 0.4
				b.sph(0.012, cos(a) * 0.058, 0.016, sin(a) * 0.058, [Color(0.99, 0.97, 0.9), Color(1.0, 0.62, 0.7)][k % 2], MB.FEATHER, Vector3(1, 0.7, 1), 6, 4)
		"chime":   # cluster of small brass bells and beads on a cord, shaken to keep time
			b.torus(0.02, 0.005, 0, -0.012, 0, RED, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
			for k in 6:
				var a := TAU * k / 6.0
				var q := Vector3(cos(a) * 0.026, -0.074 - 0.014 * (k % 2), sin(a) * 0.026)
				_rod(b, Vector3(0, -0.03, 0), q, 0.003, [RED, Color(0.95, 0.9, 0.75), GOLD][k % 3], MB.COL, 3)
				b.lathe(PackedVector2Array([Vector2(0.0135, -0.02), Vector2(0.01, -0.006), Vector2(0.002, 0.002)]), q.x, q.y, q.z, BRASS, MB.GOLD, 7)
			b.sph(0.014, 0, -0.032, 0, GOLD, MB.GOLD, Vector3.ONE, 7, 4)
		"plate", "powder_bowl":
			b.lathe(PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.04, 0.008), Vector2(0.052, 0.02), Vector2(0.047, 0.021), Vector2(0.002, 0.012)]) if id == "plate" else PackedVector2Array([Vector2(0.018, -0.004), Vector2(0.036, 0.008), Vector2(0.04, 0.028), Vector2(0.034, 0.028), Vector2(0.002, 0.018)]), -0.022, 0.008, 0.018, Color(0.93, 0.9, 0.84) if id == "plate" else BRASS, MB.GLAZE if id == "plate" else MB.GOLD, 11)
			b.sph(0.034 if id == "plate" else 0.03, -0.022, 0.022 if id == "plate" else 0.03, 0.018, Color(1.0, 0.97, 0.9) if id == "plate" else Color(0.95, 0.35, 0.5), MB.COL, Vector3(1, 0.4, 1), 8, 4)
		"miring_mat":   # small woven cloth with offering plates laid in a row, betel, cakes and a jar
			b.box(0.44, 0.006, 0.2, 0, 0, 0, Color(0.5, 0.13, 0.11), MB.CLOTH)
			for s: float in [-1.0, 1.0]:
				b.box(0.44, 0.0075, 0.014, 0, 0, s * 0.085, GOLD, MB.CLOTH)
			for k in 3:
				var x := (k - 1) * 0.13
				b.lathe(PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.046, 0.008), Vector2(0.056, 0.018), Vector2(0.05, 0.019), Vector2(0.002, 0.01)]), x, 0.007, 0, Color(0.93, 0.92, 0.88), MB.GLAZE, 12)
				b.sph(0.03, x - 0.008, 0.018, 0.004, [Color(1.0, 0.97, 0.9), Color(0.42, 0.24, 0.16), Color(0.98, 0.82, 0.36)][k], MB.COL, Vector3(1, 0.5, 1), 8, 4)
				b.box(0.03, 0.004, 0.018, x + 0.022, 0.02, -0.01, LEAFC, MB.COL, Vector3(0, 0.6, 0.15))
		"sprig":   # leafy sprig for sprinkling water
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), 0.0042, LEAFC.darkened(0.25), MB.COL, 4)
			for k in 7:
				var s := -1.0 if k % 2 else 1.0
				var y := 0.028 + k * 0.013
				b.sph(0.02, s * 0.02 * (1.0 if k < 6 else 0.0), y + (0.01 if k == 6 else 0.0), 0, LEAFC.lightened(0.05 * (k % 3)), MB.COL, Vector3(1.15 if k < 6 else 0.5, 0.45 if k < 6 else 1.1, 0.3), 6, 4)
		"water_bowl":
			b.lathe(PackedVector2Array([Vector2(0.018, -0.004), Vector2(0.036, 0.008), Vector2(0.043, 0.03), Vector2(0.037, 0.03), Vector2(0.002, 0.022)]), -0.024, 0.006, 0.02, BRASS, MB.GOLD, 11)
			b.cyl(0.036, 0.036, 0.002, -0.024, 0.029, 0.02, Color(0.55, 0.78, 0.86), MB.GLAZE, 11)
			for k in 3:
				b.sph(0.008, -0.024 + cos(k * 2.1) * 0.02, 0.032, 0.02 + sin(k * 2.1) * 0.02, [Color(1, 0.6, 0.7), Color(0.99, 0.97, 0.9)][k % 2], MB.FEATHER, Vector3(1, 0.5, 1), 5, 3)
		"lamps_0", "lamps_1", "lamps_2", "lamps_3":   # three clay lamps in a row; the number is how many burn (from own right)
			var lit := int(id.get_slice("_", 1))
			for k in 3:
				var x := (k - 1) * 0.16
				b.lathe(PackedVector2Array([Vector2(0.018, 0), Vector2(0.036, 0.012), Vector2(0.044, 0.028), Vector2(0.037, 0.028), Vector2(0.002, 0.02)]), x, 0, 0, CLAY, MB.CLAY, 10)
				b.cyl(0.034, 0.034, 0.002, x, 0.022, 0, Color(0.85, 0.62, 0.2), MB.GLAZE, 9)
				_rod(b, Vector3(x, 0.022, -0.012), Vector3(x, 0.034, -0.028), 0.004, Color(0.95, 0.93, 0.86), MB.COL, 4)
				if k < lit:
					b.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.0125, 0.015), Vector2(0.001, 0.05)]), x, 0.032, -0.03, Color(1.0, 0.64, 0.18), MB.FIRE, 6)
		"taper":   # long lighting stick with a small flame
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.12, 0), 0.0045, BAMBOO, MB.BAMBOO, 4)
			b.lathe(PackedVector2Array([Vector2(0.004, 0), Vector2(0.0085, 0.01), Vector2(0.001, 0.032)]), 0, 0.118, 0, Color(1.0, 0.64, 0.18), MB.FIRE, 5)
		"kolam_0", "kolam_0a", "kolam_0b", "kolam_0c", "kolam_1", "kolam_2", "kolam_3":
			_kolam(b, int(id[6]), {"a": 0.25, "b": 0.5, "c": 0.75}.get(id.substr(7), 1.0 if id != "kolam_0" else 0.0))
		"powder":   # falling thread of rice powder, one unit long, hanging from the origin
			b.tube(_pts([Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0)]), 0.0045, Color(1.0, 0.97, 0.94), MB.COL, 4, 0.007)
		"red_packet":
			b.box(0.052, 0.078, 0.007, 0, -0.039, 0, RED, MB.COTTON, Vector3.ZERO, 0.05)
			b.box(0.054, 0.02, 0.009, 0, 0.02, 0, RED.darkened(0.2), MB.COTTON)
			b.sph(0.014, 0, -0.002, 0.003, GOLD, MB.GOLD, Vector3(1, 1, 0.35), 8, 4)
		"chopsticks":   # a pinch of bright shreds between them
			for s: float in [-1.0, 1.0]:
				_rod(b, Vector3(s * 0.002, -0.04, 0), Vector3(s * 0.009, 0.13, 0), 0.0042, Color(0.7, 0.16, 0.12), MB.GLAZE, 4)
			for k in 5:
				var a := k * 1.3
				b.tube(_pts([Vector3(cos(a) * 0.03, 0.105, sin(a) * 0.012), Vector3(0, 0.128, 0), Vector3(-cos(a) * 0.032, 0.095, -sin(a) * 0.015)]), 0.0045, [Color(1.0, 0.55, 0.12), Color(0.97, 0.95, 0.88), Color(0.45, 0.72, 0.28)][k % 3], MB.FEATHER, 3)
		"shreds":   # strips flying up from the dish
			for k in 13:
				var a := k * 2.4
				var r := 0.012 * sqrt(float(k)) * 2.2
				var y := 0.03 * (k % 4) + 0.015 * (k % 3)
				b.tube(_pts([Vector3(cos(a) * r - 0.018, y, sin(a) * r), Vector3(cos(a) * r, y + 0.012, sin(a) * r + 0.004), Vector3(cos(a) * r + 0.018, y - 0.004, sin(a) * r)]), 0.0045, [Color(1.0, 0.55, 0.12), Color(0.97, 0.95, 0.88), Color(0.45, 0.72, 0.28), Color(0.95, 0.4, 0.45)][k % 4], MB.FEATHER, 3)
		"cracker_string":   # firecrackers plaited on a cord hanging from the origin, about 0.42 long; sparks at the foot
			_rod(b, Vector3.ZERO, Vector3(0, -0.4, 0), 0.003, GOLD, MB.ROPE, 3)
			for k in 11:
				for s: float in [-1.0, 1.0]:
					var y := -0.035 - k * 0.034
					_rod(b, Vector3(s * 0.004, y, 0), Vector3(s * 0.034, y - 0.018, 0.012 * (1 if k % 2 else -1)), 0.0085, RED if k % 4 else GOLD, MB.ROPE, 5)
		"cracker_pole":   # bamboo pole leaning out, the string hangs from its tip at (0, 0.62, 0)
			b.tube(_pts([Vector3(0.3, 0, 0.05), Vector3(0.24, 0.36, 0.04), Vector3(0.12, 0.6, 0.02), Vector3(0.0, 0.62, 0)]), 0.012, Color(0.55, 0.66, 0.3), MB.BAMBOO, 6, 0.006)
			b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.06, 0.04), Vector2(0.02, 0.05)]), 0.3, 0, 0.05, Color(0.6, 0.57, 0.52), MB.STONE, 8)
		"fuse_stick":   # a long joss stick for lighting fuses at arm's length
			_rod(b, Vector3(0, -0.05, 0), Vector3(0, 0.24, 0), 0.0045, Color(0.75, 0.56, 0.3), MB.BAMBOO, 4)
			b.sph(0.0085, 0, 0.243, 0, EMBER, MB.FIRE, Vector3.ONE, 6, 4)
		"drumstick":
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.15, 0), 0.008, Color(0.86, 0.68, 0.42), MB.WOOD, 6, 0.0065)
			b.sph(0.0095, 0, 0.152, 0, Color(0.86, 0.68, 0.42), MB.WOOD, Vector3.ONE, 6, 4)
			b.torus(0.009, 0.0045, 0, -0.018, 0, RED, MB.ROPE, 7, 3)
		"cymbal_r", "cymbal_l":
			var s := 1.0 if id == "cymbal_r" else -1.0
			b.lathe(PackedVector2Array([Vector2(0.066, 0.0), Vector2(0.03, 0.01), Vector2(0.022, 0.024), Vector2(0.002, 0.029)]), s * 0.034, 0, 0.005, BRASS, MB.GOLD, 14, Vector3(0, 0, s * PI * 0.5), 0.05)
			b.lathe(PackedVector2Array([Vector2(0.002, 0.004), Vector2(0.066, 0.0)]), s * 0.036, 0, 0.005, BRASS.darkened(0.15), MB.GOLD, 14, Vector3(0, 0, -s * PI * 0.5), 0.05)
			b.tube(_pts([Vector3(s * 0.004, 0, 0.005), Vector3(0, -0.02, 0.004), Vector3(-s * 0.006, -0.06, 0)]), 0.006, RED, MB.CLOTH, 4, 0.009)
		"gong_hand":   # bossed gong hanging on a red cord, its face towards own right
			for s: float in [-1.0, 1.0]:
				_rod(b, Vector3(0, 0.0, 0), Vector3(0, -0.058, s * 0.038), 0.004, RED, MB.ROPE, 4)
			b.lathe(PackedVector2Array([Vector2(0.076, -0.012), Vector2(0.078, 0.006), Vector2(0.066, 0.012), Vector2(0.026, 0.012), Vector2(0.02, 0.026), Vector2(0.002, 0.03)]), 0, -0.118, 0, BRASS.darkened(0.08), MB.GOLD, 14, Vector3(0, 0, PI * 0.5), 0.05)
			b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.074, 0.0)]), 0.008, -0.118, 0, BRASS.darkened(0.3), MB.GOLD, 14, Vector3(0, 0, -PI * 0.5), 0.05)
		"gong_mallet":
			_rod(b, Vector3(0, -0.035, 0), Vector3(0, 0.1, 0), 0.0065, WOODC, MB.WOOD, 5)
			b.sph(0.021, 0, 0.108, 0, Color(0.95, 0.9, 0.78), MB.CLOTH, Vector3(1, 0.9, 1), 8, 5)
			b.torus(0.019, 0.004, 0, 0.1, 0, RED, MB.ROPE, 8, 3)
		"buddha_head", "buddha_head_s":   # the festival kit's laughing mask, roomy enough for a villager's head; origin at the neck
			b.base = Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 1.17, 1.24) * (1.0 if id == "buddha_head" else 1.16)), Vector3(0, -0.012, -0.002))
			ModelsFest.buddha_mask(b)
			b.reset()
		"terabai":   # Iban shield: long hexagon, painted with curling tendrils; grip behind it
			var ol := PackedVector2Array([Vector2(0, -0.2), Vector2(0.062, -0.135), Vector2(0.07, 0.0), Vector2(0.062, 0.135), Vector2(0, 0.2), Vector2(-0.062, 0.135), Vector2(-0.07, 0.0), Vector2(-0.062, -0.135)])
			b.extrude(ol, 0.012, 0, 0, 0.03, Color(0.36, 0.2, 0.12), MB.WOOD)
			b.tube(_pts([Vector3(0, -0.19, 0.038), Vector3(0, 0, 0.044), Vector3(0, 0.19, 0.038)]), 0.006, Color(0.9, 0.76, 0.42), MB.ROPE, 4)
			for sx: float in [-1.0, 1.0]:
				b.tube(_pts([Vector3(sx * 0.055, -0.125, 0.038), Vector3(sx * 0.06, 0, 0.038), Vector3(sx * 0.055, 0.125, 0.038)]), 0.004, Color(0.95, 0.9, 0.76), MB.ROPE, 3)
				for sy: float in [-1.0, 1.0]:
					var c := Vector3(sx * 0.031, sy * 0.062, 0.039)
					var sp := PackedVector3Array()
					for q in 9:
						var a := q * 0.8
						sp.append(c + Vector3(sx * cos(a), sy * sin(a), 0) * (0.027 - q * 0.0026))
					b.tube(sp, 0.0042, RED if sy > 0.0 else Color(0.97, 0.94, 0.86), MB.ROPE, 3)
			b.torus(0.018, 0.005, 0, 0, 0.018, BAMBOO, MB.ROPE, 8, 3, Vector3(0, PI * 0.5, 0))
		"tuak_cup":   # length of bamboo, brim full
			b.lathe(PackedVector2Array([Vector2(0.002, -0.03), Vector2(0.019, -0.03), Vector2(0.02, 0.035), Vector2(0.0155, 0.035), Vector2(0.015, 0.026)]), 0, 0, 0.016, Color(0.66, 0.7, 0.34), MB.PEEL, 9)
			b.torus(0.02, 0.0035, 0, -0.004, 0.016, Color(0.45, 0.52, 0.22), MB.ROPE, 9, 3)
			b.cyl(0.0155, 0.0155, 0.002, 0, 0.026, 0.016, Color(0.97, 0.94, 0.84), MB.GLAZE, 9)
		"kolat":   # lacquered dance stick with gold bands and tassel
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.155, 0), 0.0085, Color(0.78, 0.16, 0.36), MB.GLAZE, 6)
			for y: float in [0.03, 0.08, 0.13]:
				b.torus(0.0095, 0.004, 0, y, 0, GOLD, MB.GOLD, 7, 3)
			b.tube(_pts([Vector3(0, -0.03, 0), Vector3(0.004, -0.055, 0), Vector3(0, -0.075, 0)]), 0.005, Color(1.0, 0.72, 0.1), MB.CLOTH, 4, 0.01)
		"kompang":   # shallow frame drum on edge: skin towards own right, held at the back of its lower rim
			b.cyl(0.088, 0.07, 0.034, 0.016, 0.062, 0.03, Color(0.55, 0.3, 0.14), MB.WOOD, 16, Vector3(0, 0, PI * 0.5))
			b.cyl(0.084, 0.084, 0.0025, -0.0185, 0.062, 0.03, SKINC, MB.LEATHER, 16, Vector3(0, 0, PI * 0.5), 0.0)
			b.torus(0.086, 0.0045, -0.017, 0.062, 0.03, BRASS, MB.GOLD, 16, 4, Vector3(0, 0, PI * 0.5))
		"rebana":   # big bowl drum standing on the mat, its skin tilted to the player
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.02), Vector2(0.1, 0.075), Vector2(0.112, 0.11)]), 0, 0, 0, Color(0.55, 0.26, 0.13), MB.WOOD, 16)
			b.cyl(0.108, 0.108, 0.003, 0, 0.11, 0, SKINC, MB.LEATHER, 16)
			b.cyl(0.035, 0.035, 0.0035, 0, 0.111, 0, SKINC.darkened(0.2), MB.LEATHER, 12)
			b.torus(0.11, 0.0065, 0, 0.108, 0, GOLD, MB.GOLD, 16, 4)
			for k in 12:
				var a := TAU * k / 12.0
				_rod(b, Vector3(cos(a) * 0.11, 0.104, sin(a) * 0.11), Vector3(cos(a + 0.2) * 0.08, 0.03, sin(a + 0.2) * 0.08), 0.003, Color(0.9, 0.8, 0.58), MB.COL, 3)
		"flute":   # transverse bamboo flute; the grip is a third of the way along, the blowing end towards +y
			_rod(b, Vector3(0, -0.1, 0), Vector3(0, 0.19, 0), 0.0085, Color(0.86, 0.7, 0.36), MB.BAMBOO, 7)
			for y: float in [-0.095, -0.03, 0.075, 0.18]:
				b.torus(0.0092, 0.0035, 0, y, 0, RED.darkened(0.15), MB.ROPE, 7, 3)
			b.tube(_pts([Vector3(0, -0.09, 0), Vector3(0.0, -0.1, 0.012), Vector3(0.03, -0.1, 0.014)]), 0.004, RED, MB.ROPE, 3, 0.007)
		"erhu":   # two-stringed fiddle, gripped at the neck; the sound box is 0.15 below
			_rod(b, Vector3(0, -0.17, 0), Vector3(0, 0.13, 0), 0.0065, Color(0.36, 0.14, 0.1), MB.GLAZE, 6)
			b.tube(_pts([Vector3(0, 0.13, 0), Vector3(0, 0.155, -0.004), Vector3(0, 0.165, -0.022)]), 0.007, Color(0.36, 0.14, 0.1), MB.GLAZE, 5)
			b.cyl(0.03, 0.03, 0.062, 0, -0.152, -0.024, Color(0.45, 0.18, 0.11), MB.WOOD, 6, Vector3(PI * 0.5, 0, 0))
			b.cyl(0.027, 0.027, 0.002, 0, -0.152, 0.038, Color(0.88, 0.8, 0.62), MB.LEATHER, 6, Vector3(PI * 0.5, 0, 0))
			for k in 2:
				_rod(b, Vector3(-0.01, 0.1 - 0.03 * k, -0.004), Vector3(0.026, 0.1 - 0.03 * k, -0.014), 0.0048, WOODC.darkened(0.3), MB.WOOD, 5)
				_rod(b, Vector3((k - 0.5) * 0.007, -0.15, 0.04), Vector3((k - 0.5) * 0.004, 0.1 - 0.03 * k, 0.006), 0.0014, Color(0.96, 0.95, 0.9), MB.ROPE, 3)
		"erhu_bow":   # shaft along +y, hair towards +z
			b.tube(_pts([Vector3(0, -0.03, 0), Vector3(0, 0.1, -0.008), Vector3(0, 0.24, 0.0)]), 0.0042, BAMBOO, MB.BAMBOO, 5)
			_rod(b, Vector3(0, -0.02, 0.01), Vector3(0, 0.236, 0.003), 0.0028, Color(0.97, 0.96, 0.92), MB.ROPE, 3)
		"sape":   # carved boat lute: body towards own right (-x), neck rising to own left; strings face +z and up
			var ol := PackedVector2Array([Vector2(-0.2, -0.03), Vector2(-0.19, -0.044), Vector2(0.02, -0.036), Vector2(0.05, -0.014), Vector2(0.21, -0.011), Vector2(0.21, 0.011), Vector2(0.05, 0.014), Vector2(0.02, 0.036), Vector2(-0.19, 0.044), Vector2(-0.2, 0.03)])
			b.extrude(ol, 0.036, 0, 0, 0, Color(0.62, 0.38, 0.2), MB.WOOD)
			b.tube(_pts([Vector3(0.2, 0, 0), Vector3(0.25, 0.012, -0.004), Vector3(0.275, 0.035, -0.004), Vector3(0.262, 0.05, -0.002)]), 0.011, Color(0.3, 0.16, 0.1), MB.BAMBOO, 5, 0.005)
			for k in 3:
				_rod(b, Vector3(-0.15, (k - 1) * 0.008, 0.022), Vector3(0.2, (k - 1) * 0.005, 0.02), 0.0014, Color(0.96, 0.94, 0.86), MB.ROPE, 3)
			b.box(0.012, 0.034, 0.008, -0.15, -0.017, 0.022, Color(0.25, 0.14, 0.09), MB.WOOD)
			for k in 5:
				b.box(0.005, 0.018, 0.004, 0.0 + k * 0.036, -0.009, 0.02, Color(0.25, 0.14, 0.09), MB.WOOD)
			for s: float in [-1.0, 1.0]:   # painted curls
				var sp := PackedVector3Array()
				for q in 8:
					var a := q * 0.85
					sp.append(Vector3(-0.07 + cos(a) * (0.024 - q * 0.0025), s * (0.022 - sin(a) * (0.013 - q * 0.0012)), 0.0195))
				b.tube(sp, 0.0032, RED if s > 0.0 else Color(0.12, 0.1, 0.1), MB.ROPE, 3)
		"payung":   # fringed ceremonial parasol on a long staff
			_rod(b, Vector3(0, -0.15, 0), Vector3(0, 0.62, 0), 0.009, Color(0.6, 0.2, 0.12), MB.GLAZE, 6)
			b.lathe(PackedVector2Array([Vector2(0.225, 0.0), Vector2(0.21, 0.03), Vector2(0.13, 0.085), Vector2(0.04, 0.115), Vector2(0.004, 0.125)]), 0, 0.5, 0, Color(0.98, 0.76, 0.16), MB.SONGKET, 16)
			b.lathe(PackedVector2Array([Vector2(0.004, 0.11), Vector2(0.04, 0.1), Vector2(0.13, 0.07), Vector2(0.21, 0.018), Vector2(0.225, 0.0)]), 0, 0.5, 0, Color(0.8, 0.5, 0.1), MB.COTTON, 16)
			for k in 18:
				var a := TAU * k / 18.0
				_rod(b, Vector3(cos(a) * 0.224, 0.502, sin(a) * 0.224), Vector3(cos(a) * 0.226, 0.466, sin(a) * 0.226), 0.0055, RED if k % 2 else Color(1.0, 0.93, 0.7), MB.COTTON, 4)
			b.sph(0.016, 0, 0.632, 0, GOLD, MB.GOLD, Vector3.ONE, 7, 5)
		"panji":   # tall forked pennant on a spear-topped staff
			_rod(b, Vector3(0, -0.15, 0), Vector3(0, 0.66, 0), 0.0085, WOODC, MB.WOOD, 6)
			b.sph(0.013, 0, 0.67, 0, GOLD, MB.GOLD, Vector3(0.8, 1.8, 0.8), 6, 5)
			b.sway = 0.4
			for q: Array in [[0.0, 0.62, 0.16, 0.26, RED], [0.004, 0.6, 0.12, 0.215, GOLD]]:
				for s: float in [-1.0, 1.0]:
					b.extrude(PackedVector2Array([Vector2(0.006, q[1]), Vector2(q[2], q[1] - 0.03), Vector2(q[3] * 0.82, q[1] - 0.075), Vector2(q[2], q[1] - 0.12), Vector2(0.006, 0.42)]), 0.003, 0, 0, s * (0.002 + q[0]), q[4], MB.CLOTH)
			b.sway = 0.0
		"leaves":   # fallen leaves
			for k in 11:
				var a := k * 2.4
				var r := 0.021 * sqrt(k + 0.5)
				b.box(0.032, 0.003, 0.015, cos(a) * r * 1.5, 0.003 + 0.002 * (k % 3), sin(a) * r, [Color(0.72, 0.5, 0.2), Color(0.56, 0.36, 0.18), Color(0.82, 0.66, 0.26)][k % 3], MB.COL, Vector3(0.1, a, 0.15))
		"water":   # poured water, one unit long, hanging from the origin
			b.tube(_pts([Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0)]), 0.0065, Color(0.72, 0.88, 0.95), MB.GLAZE, 5, 0.009)
		"kendi":   # clay water jug, held by the neck; the spout towards +z
			b.lathe(PackedVector2Array([Vector2(0.002, -0.095), Vector2(0.034, -0.092), Vector2(0.05, -0.062), Vector2(0.04, -0.032), Vector2(0.015, -0.014), Vector2(0.013, 0.012), Vector2(0.021, 0.024), Vector2(0.016, 0.024), Vector2(0.002, 0.016)]), 0, 0, 0, CLAY, MB.CLAY, 11)
			b.tube(_pts([Vector3(0, -0.06, 0.042), Vector3(0, -0.046, 0.066), Vector3(0, -0.022, 0.08)]), 0.013, CLAY.darkened(0.08), MB.CLAY, 6, 0.0065)
			b.torus(0.0485, 0.0035, 0, -0.06, 0, Color(0.93, 0.85, 0.66), MB.CLAY, 11, 3)
		"petals":   # a pinch of petals
			for k in 5:
				var a := TAU * k / 5.0
				b.sph(0.0085, cos(a) * 0.011, -0.012 - 0.006 * (k % 2), 0.012 + sin(a) * 0.011, [Color(0.95, 0.4, 0.5), Color(0.99, 0.97, 0.9)][k % 2], MB.FEATHER, Vector3(1, 0.5, 1), 5, 3)
		"petal_basket":
			b.lathe(PackedVector2Array([Vector2(0.03, -0.012), Vector2(0.046, 0.008), Vector2(0.052, 0.026), Vector2(0.046, 0.026)]), -0.03, 0.0, 0.024, BAMBOO, MB.WEAVE, 11)
			b.sph(0.045, -0.03, 0.022, 0.024, Color(0.97, 0.75, 0.78), MB.COL, Vector3(1, 0.35, 1), 9, 4)
			for k in 7:
				var a := k * 2.4
				b.sph(0.0095, -0.03 + cos(a) * 0.012 * sqrt(float(k)), 0.038 - k * 0.0012, 0.024 + sin(a) * 0.012 * sqrt(float(k)), [Color(0.93, 0.35, 0.45), Color(0.99, 0.97, 0.9)][k % 2], MB.FEATHER, Vector3(1, 0.5, 1), 5, 3)
		"brazier":   # iron basin of fire on three legs
			b.smoke(0, 0.1, 0, Smoke.HEARTH, 0.4)
			var iron := Color(0.26, 0.23, 0.22)
			for k in 3:
				var a := TAU * k / 3.0 + 0.4
				_rod(b, Vector3(cos(a) * 0.05, 0.06, sin(a) * 0.05), Vector3(cos(a) * 0.075, 0, sin(a) * 0.075), 0.008, iron, MB.IRON, 5)
			b.lathe(PackedVector2Array([Vector2(0.03, 0.035), Vector2(0.07, 0.055), Vector2(0.085, 0.1), Vector2(0.078, 0.1), Vector2(0.05, 0.07), Vector2(0.002, 0.066)]), 0, 0, 0, iron, MB.IRON, 12)
			for k in 6:
				var a := TAU * k / 6.0
				b.box(0.03, 0.02, 0.022, cos(a) * 0.036, 0.072, sin(a) * 0.036, Color(0.95, 0.3, 0.05) if k % 2 else Color(0.2, 0.16, 0.15), MB.FIRE if k % 2 else MB.COL, Vector3(0.2, a, 0.2))
			for q: Array in [[0.0, 0.0, 1.0], [0.03, 0.012, 0.65], [-0.028, 0.016, 0.7], [0.004, -0.03, 0.6]]:
				b.lathe(PackedVector2Array([Vector2(0.014, 0), Vector2(0.022, 0.03), Vector2(0.012, 0.07), Vector2(0.001, 0.115)]) , q[0], 0.075, q[1], Color(1.0, 0.55 + 0.1 * q[2], 0.14), MB.FIRE, 6)
		"paper", "paper_stack":   # joss paper with a gilt square
			for k in (1 if id == "paper" else 5):
				var o := Vector3(0, 0, 0) if id == "paper" else Vector3(-0.02 + 0.002 * (k % 2), 0.004 + k * 0.004, 0.025)
				b.box(0.05, 0.003, 0.066, o.x, o.y, o.z, Color(0.97, 0.9, 0.66), MB.COL, Vector3(0, 0.12 * (k % 3), 0))
			var top := Vector3(0, 0.0032, 0) if id == "paper" else Vector3(-0.02, 0.0245, 0.025)
			b.box(0.026, 0.002, 0.034, top.x, top.y, top.z, GOLD, MB.GOLD)
		"reel":   # wooden reel of kite line
			_rod(b, Vector3(-0.035, 0, 0.012), Vector3(0.035, 0, 0.012), 0.006, WOODC, MB.WOOD, 5)
			_rod(b, Vector3(-0.018, 0, 0.012), Vector3(0.018, 0, 0.012), 0.016, Color(0.96, 0.94, 0.86), MB.WOOD, 8)
			for s: float in [-1.0, 1.0]:
				b.cyl(0.024, 0.024, 0.005, s * 0.021 - 0.0025, 0, 0.012, Color(0.75, 0.24, 0.16), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
		"line":   # taut string, one unit long, standing on the origin
			_rod(b, Vector3.ZERO, Vector3(0, 1, 0), 0.0028, Color(0.97, 0.97, 0.94), MB.ROPE, 3)
		"gasing_top":   # one heavy top, its point at the origin
			ModelsFest._top(b, Vector3.ZERO, 0.62, Color(0.62, 0.2, 0.14))
			for k in 3:   # painted marks show the spin
				var a := TAU * k / 3.0
				b.sph(0.009, cos(a) * 0.036, 0.042, sin(a) * 0.036, Color(1.0, 0.9, 0.5), MB.FEATHER, Vector3(1, 0.5, 1), 5, 3)
		"cord":
			_rod(b, Vector3.ZERO, Vector3(0, 1, 0), 0.0045, Color(0.95, 0.9, 0.76), MB.ROPE, 4)
		"paddle":   # flat wooden scoop for lifting a spinning top
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.06, 0), 0.0075, WOODC, MB.WOOD, 5)
			b.box(0.06, 0.1, 0.008, 0, 0.055, 0, WOODC.lightened(0.15), MB.WOOD)
		"stones_4", "stones_3", "stones_1":   # little cloth pebbles filled with rice
			var cols := [Color(0.9, 0.3, 0.25), Color(0.25, 0.55, 0.8), Color(0.98, 0.78, 0.2), Color(0.35, 0.68, 0.35)]
			if id == "stones_1":
				b.sph(0.0145, 0, 0, 0, Color(0.95, 0.45, 0.65), MB.CLOTH, Vector3(1, 0.85, 1), 7, 5)
			else:
				for k in int(id.get_slice("_", 1)):
					b.sph(0.0145, [-0.03, 0.028, 0.034, -0.02][k], 0.012, [-0.012, -0.024, 0.02, 0.026][k], cols[k], MB.CLOTH, Vector3(1, 0.85, 1), 7, 5)
		"marble_a", "marble_b":
			if id == "marble_a":
				b.sph(0.014, 0, 0.014, 0, Color(0.3, 0.65, 0.95), MB.GLAZE, Vector3.ONE, 8, 6)
			else:
				for k in 3:
					b.sph(0.014, [0.0, 0.034, -0.032][k], 0.014, [0.0, 0.026, 0.03][k], [Color(0.95, 0.35, 0.25), Color(0.98, 0.82, 0.25), Color(0.35, 0.75, 0.4)][k], MB.GLAZE, Vector3.ONE, 8, 6)
		"seeds":   # a palmful of cowries
			for k in 5:
				b.sph(0.008, cos(k * 1.3) * 0.01, -0.01 - 0.004 * (k % 2), 0.014 + sin(k * 1.3) * 0.01, Color(0.97, 0.93, 0.84), MB.GLAZE, Vector3(1, 0.7, 1), 5, 3)
		"rope":   # skipping rope: a loop of unit depth hanging from the two fists
			var pts := PackedVector3Array()
			for k in 13:
				var u := k / 12.0 * 2.0 - 1.0
				pts.append(Vector3(u * 0.17 * (1.0 + 0.25 * (1.0 - u * u)), -pow(1.0 - pow(absf(u), 2.6), 0.62), 0))
			b.tube(pts, 0.0055, Color(0.9, 0.72, 0.4), MB.ROPE, 4)
			for s: float in [-1.0, 1.0]:
				b.sph(0.012, s * 0.17, 0, 0, RED, MB.COL, Vector3.ONE, 6, 4)
		"string_toy":   # feather on a string on a stick
			_rod(b, Vector3(0, -0.03, 0), Vector3(0, 0.13, 0), 0.0045, BAMBOO, MB.BAMBOO, 4)
			var tip := Vector3(0, 0.13, 0)
			var dn := Vector3(0, -cos(1.2), sin(1.2))   # hangs true when the stick is held at pitch 1.2
			_rod(b, tip, tip + dn * 0.09, 0.002, Color(0.96, 0.94, 0.88), MB.ROPE, 3)
			for k in 3:
				b.sph(0.014, (k - 1) * 0.009, tip.y + dn.y * 0.1, tip.z + dn.z * 0.1, [RED, GOLD, Color(0.25, 0.6, 0.85)][k], MB.FEATHER, Vector3(0.5, 1.0, 0.8), 5, 4)
		"cat":
			_cat(b)
		"ketupat_half", "ketupat_leaf":
			if id == "ketupat_half":
				b.box(0.056, 0.056, 0.03, -0.012, -0.012, 0.018, Color(0.8, 0.86, 0.4), MB.PANDAN, Vector3(0, 0, PI * 0.25), 0.1)
				for s: float in [-1.0, 1.0]:
					b.tube(_pts([Vector3(-0.012 + s * 0.02, 0.05, 0.018), Vector3(-0.012 + s * 0.045, 0.085, 0.022), Vector3(-0.012 + s * 0.085, 0.09, 0.03)]), 0.0045, Color(0.6, 0.76, 0.3), MB.PEEL, 3, 0.002)
			else:
				b.tube(_pts([Vector3(0, -0.02, 0), Vector3(0.004, 0.05, 0.006), Vector3(0.03, 0.11, 0.0)]), 0.0055, Color(0.72, 0.82, 0.36), MB.PEEL, 3, 0.002)
		"ketupat_heap":   # finished parcels and loose leaves on a tray
			b.lathe(PackedVector2Array([Vector2(0.002, 0.0), Vector2(0.09, 0.002), Vector2(0.105, 0.018), Vector2(0.098, 0.02), Vector2(0.085, 0.009), Vector2(0.002, 0.007)]), 0, 0, 0, BAMBOO, MB.WEAVE, 14)
			for k in 6:
				var a := TAU * k / 5.0
				var q := 0.052 if k < 5 else 0.0
				b.box(0.052, 0.03, 0.052, cos(a) * q, 0.009 if k < 5 else 0.036, sin(a) * q, [Color(0.82, 0.86, 0.4), Color(0.66, 0.79, 0.3)][k % 2], MB.PANDAN, Vector3(0, a, 0.1))
	if not id in ["sejadah", "miring_mat", "cushion"]:   # (small in the hand: the grain is as fine)
		b.pattern(0, 2.0)
	return b.build()

## Rice-powder drawing: 0 dots and as much of the line as is drawn, 1 the looping line round them, 2 petals filled in, 3 the finished flower.
static func _kolam(b: MB, stage: int, line := 1.0) -> void:
	var white := Color(1.0, 0.98, 0.95)
	for k in 9:
		var a := TAU * k / 8.0
		var r := 0.062 if k < 8 else 0.0
		b.cyl(0.0065, 0.0065, 0.002, cos(a) * r, 0.002, sin(a) * r, white, MB.COL, 6)
	if line > 0.0:
		var ln := PackedVector2Array()
		for k in int(64 * line):
			ln.append(_petal(k / 64.0))
		ModelsFest._stroke(b, ln, 0.008, 0.004, white, line == 1.0)
	if stage > 1:
		for k in 8:
			var a := TAU * k / 8.0 + PI / 8.0
			b.cyl(0.018, 0.018, 0.0015, cos(a) * 0.088, 0.001, sin(a) * 0.088, [Color(0.95, 0.3, 0.45), Color(1.0, 0.62, 0.1)][k % 2], MB.COL, 8)
	if stage > 2:
		b.cyl(0.034, 0.034, 0.0016, 0, 0.0012, 0, Color(1.0, 0.8, 0.15), MB.COL, 12)
		var ring := PackedVector2Array()
		for k in 32:
			ring.append(Vector2(cos(TAU * k / 32.0), sin(TAU * k / 32.0)) * 0.125)
		ModelsFest._stroke(b, ring, 0.01, 0.004, Color(0.3, 0.68, 0.4), true)

## The line of the kolam, u 0..1 once round: eight petals.
static func _petal(u: float) -> Vector2:
	var a := u * TAU
	var r := 0.078 + 0.03 * cos(a * 8.0 + PI)
	return Vector2(cos(a), sin(a)) * r

## Small ginger cat sitting up, looking towards -z (at whoever plays with it).
static func _cat(b: MB) -> void:
	var c := Color(0.93, 0.6, 0.28)
	var w := Color(0.99, 0.95, 0.88)
	b.sph(0.042, 0, 0.04, 0.012, c, MB.FUR, Vector3(0.95, 1.0, 1.15), 10, 7)
	b.sph(0.03, 0, 0.058, -0.014, w, MB.FUR, Vector3(0.85, 1.15, 0.8), 8, 6)
	b.sph(0.037, 0, 0.108, -0.018, c, MB.FUR, Vector3(1.12, 0.92, 0.95), 11, 8)
	b.sph(0.016, 0, 0.098, -0.047, w, MB.FUR, Vector3(1.3, 0.8, 0.7), 7, 5)
	b.sph(0.005, 0, 0.105, -0.0585, Color(0.9, 0.45, 0.45), MB.COL, Vector3.ONE, 5, 3)
	for s: float in [-1.0, 1.0]:
		b.cyl(0.0, 0.015, 0.03, s * 0.024, 0.133, -0.016, c, MB.FUR, 5, Vector3(0, 0, -s * 0.25))
		b.sph(0.0075, s * 0.0165, 0.115, -0.049, Color(0.08, 0.08, 0.08), MB.GLAZE, Vector3(0.9, 1.2, 0.6), 7, 5)
		_rod(b, Vector3(s * 0.016, 0.055, -0.03), Vector3(s * 0.017, 0.008, -0.04), 0.0105, w, MB.FUR, 6)
		b.sph(0.02, s * 0.036, 0.018, 0.012, c, MB.FUR, Vector3(0.8, 0.9, 1.3), 7, 5)
	for k in 3:
		b.torus(0.0405 - 0.002 * k, 0.0035, 0, 0.034 + k * 0.016, 0.018, Color(0.78, 0.42, 0.16), MB.FUR, 9, 3, Vector3(0.15, 0, 0), PI)
	b.tube(_pts([Vector3(0, 0.018, 0.055), Vector3(0.03, 0.014, 0.075), Vector3(0.062, 0.024, 0.06), Vector3(0.07, 0.05, 0.045)]), 0.0115, c, MB.FUR, 6, 0.009)

# ---------- small helpers ----------

## Phase shared by everybody who is fed the same clock: the personal tempo is taken out again. lag in seconds.
static func _uni(r: Anim.Rig, t: float, ln: float, lag := 0.0) -> float:
	return fposmod(t / r.tempo - lag, ln) / ln

## A small personal delay, so that people in step are not machines.
static func _late(r: Anim.Rig, most: float) -> float:
	return r.rnd(5) * most

static func _toes(p: PackedVector3Array, out := 0.2, knee := 0.1) -> void:
	p[J.LEG_L] = Vector3(p[J.LEG_L].x, out, knee)
	p[J.LEG_R] = Vector3(p[J.LEG_R].x, out, knee)

## Bends the whole upper body forward by an angle, the hips going back to balance it.
static func _bow(p: PackedVector3Array, a: float) -> void:
	p[J.HIPR].x += a * 0.42
	p[J.CHEST].x += a * 0.58
	p[J.HIPS].z -= sin(a) * 0.036

## Palms together at a height; w blends it in over the arm's angles.
static func _palms(p: PackedVector3Array, w: float, y := 0.272, z := 0.13, space := CHEST) -> void:
	Anim.reach(p, BOTH, Vector3(0.0165, y, z), w, space, 0.95)
	Anim.palm(p, BOTH, Vector3(-0.5 * w, 0, 0))

## Open palms before the breast or face (doa); lift 0..1 raises them.
static func _open_palms(p: PackedVector3Array, w: float, lift := 0.0) -> void:
	Anim.reach(p, BOTH, Vector3(0.042, 0.262 + lift * 0.03, 0.142), w, CHEST, 0.25)
	Anim.palm(p, BOTH, Vector3(0.35 * w, 0, 0.5 * w))

## Turns the whole figure about its own axis with its feet, over whatever pose it has. Not for ROOT hand targets.
static func _spin(p: PackedVector3Array, a: float) -> void:
	if absf(a) < 0.0005:
		return
	var q := Quaternion(Vector3.UP, a)
	p[J.HIPS] = q * p[J.HIPS]
	p[J.HIPR].y += a
	var fl := Vector3(Anim.P_THIGH.x, 0, 0)
	p[J.FOOT_L] = q * (p[J.FOOT_L] + fl) - fl
	p[J.FOOT_R] = q * (p[J.FOOT_R] - fl) + fl
	p[J.LEG_L].y += a
	p[J.LEG_R].y -= a

## Sits down in the given way unless the figure was given another seat.
static func _sit(p: PackedVector3Array, r: Anim.Rig, style: int) -> int:
	var s := style if r.sit < 0 else r.sit
	if s == Anim.CROSSED and r.skirt and r.female:
		s = Anim.SIDE
	Anim.seat(p, s)
	return s

## Side-sitting turns the hips; this points the upper body and face straight ahead again.
static func _face_front(p: PackedVector3Array) -> void:
	p[J.CHEST].y = -p[J.HIPR].y

## Step of a walk that also works on the spot. s = half the ground stroke at full pace. Returns the angle of the cycle.
static func _tread(p: PackedVector3Array, r: Anim.Rig, s: float, lift: float, duty: float, wide := 0.0) -> float:
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	s *= (0.8 if r.skirt else 1.0)
	r.stride = maxf(2.0 * s / duty, 0.02)
	AnimsCore._step(p, L, r.ph, s * q, lift, duty, wide)
	AnimsCore._step(p, R, fposmod(r.ph + 0.5, 1.0), s * q, lift, duty, wide)
	return r.ph * TAU

## Walkers in a group start on the same foot.
static func _same_foot(r: Anim.Rig, k: float) -> void:
	if k <= 0.0:
		r.ph = 0.0

static func _line_to(p: PackedVector3Array, slot_p: int, a: Vector3, b: Vector3, thick := 1.0) -> void:
	var d := b - a
	var ln := maxf(d.length(), 0.001)
	p[slot_p] = a
	p[slot_p + 1] = Quaternion(Vector3.UP, d / ln).get_euler() if d.y > -ln * 0.999 else Vector3(PI, 0, 0)
	p[slot_p + 2] = Vector3(thick, ln, thick)

# ---------- worship ----------

# The prayer: standing with folded hands, bowing, upright, prostration, sitting, prostration, sitting, the turn of the
# head to the right and to the left, rising, hands raised to the ears, folded again. All hand points are in ROOT.
const _QYM := {J.HEAD: Vector3(0.2, 0, 0), J.TGT_L: Vector3(-0.012, 0.202, 0.104), J.IK_L: Vector3(1, 1, 0.5), J.TGT_R: Vector3(0.016, 0.212, 0.118), J.IK_R: Vector3(1, 1, 0.5)}
const _RKU := {J.HIPS: Vector3(0, -0.004, -0.045), J.HIPR: Vector3(0.75, 0, 0), J.CHEST: Vector3(0.6, 0, 0), J.HEAD: Vector3(0.12, 0, 0), J.TGT_L: Vector3(0.052, 0.09, 0.042), J.IK_L: Vector3(1, 1, 0.2), J.TGT_R: Vector3(-0.052, 0.09, 0.042), J.IK_R: Vector3(1, 1, 0.2)}
const _TGK := {J.HEAD: Vector3(0.12, 0, 0), J.TGT_L: Vector3(0.115, 0.165, 0.03), J.IK_L: Vector3(1, 1, 0.1), J.TGT_R: Vector3(-0.115, 0.165, 0.03), J.IK_R: Vector3(1, 1, 0.1)}
const _LTT := {J.HIPS: Vector3(0, -0.062, -0.02), J.HIPR: Vector3(0.15, 0, 0), J.CHEST: Vector3(0.25, 0, 0), J.HEAD: Vector3(0.05, 0, 0), J.TGT_L: Vector3(0.075, 0.1, 0.13), J.IK_L: Vector3(1, 1, 0.2), J.TGT_R: Vector3(-0.075, 0.1, 0.13), J.IK_R: Vector3(1, 1, 0.2),
	J.FOOT_L: Vector3(-0.012, -0.004, -0.05), J.LEG_L: Vector3(1.3, 0, 0.2), J.FOOT_R: Vector3(0.012, -0.004, -0.05), J.LEG_R: Vector3(1.3, 0, 0.2)}
const _SJD := {J.HIPS: Vector3(0, -0.036, -0.05), J.HIPR: Vector3(1.05, 0, 0), J.CHEST: Vector3(0.45, 0, 0), J.HEAD: Vector3(0.12, 0, 0), J.TGT_L: Vector3(0.125, 0.02, 0.17), J.IK_L: Vector3(1, 1, 0.45), J.TGT_R: Vector3(-0.125, 0.02, 0.17), J.IK_R: Vector3(1, 1, 0.45),
	J.FOOT_L: Vector3(-0.012, -0.004, -0.105), J.LEG_L: Vector3(1.0, 0, 0.1), J.FOOT_R: Vector3(0.012, -0.004, -0.105), J.LEG_R: Vector3(1.0, 0, 0.1)}
const _DDK := {J.HIPS: Vector3(0, -0.062, -0.025), J.CHEST: Vector3(0.05, 0, 0), J.HEAD: Vector3(0.24, 0, 0), J.TGT_L: Vector3(0.052, 0.105, 0.075), J.IK_L: Vector3(1, 1, 0.25), J.TGT_R: Vector3(-0.052, 0.105, 0.075), J.IK_R: Vector3(1, 1, 0.25),
	J.FOOT_L: Vector3(-0.012, -0.004, -0.045), J.LEG_L: Vector3(1.35, 0, 0.25), J.FOOT_R: Vector3(0.012, -0.004, -0.045), J.LEG_R: Vector3(1.35, 0, 0.25)}
const _SLR := {J.HIPS: Vector3(0, -0.062, -0.025), J.CHEST: Vector3(0.05, 0, 0), J.HEAD: Vector3(0.06, -1.05, 0), J.TGT_L: Vector3(0.052, 0.105, 0.075), J.IK_L: Vector3(1, 1, 0.25), J.TGT_R: Vector3(-0.052, 0.105, 0.075), J.IK_R: Vector3(1, 1, 0.25),
	J.FOOT_L: Vector3(-0.012, -0.004, -0.045), J.LEG_L: Vector3(1.35, 0, 0.25), J.FOOT_R: Vector3(0.012, -0.004, -0.045), J.LEG_R: Vector3(1.35, 0, 0.25)}
const _SLL := {J.HIPS: Vector3(0, -0.062, -0.025), J.CHEST: Vector3(0.05, 0, 0), J.HEAD: Vector3(0.06, 1.05, 0), J.TGT_L: Vector3(0.052, 0.105, 0.075), J.IK_L: Vector3(1, 1, 0.25), J.TGT_R: Vector3(-0.052, 0.105, 0.075), J.IK_R: Vector3(1, 1, 0.25),
	J.FOOT_L: Vector3(-0.012, -0.004, -0.045), J.LEG_L: Vector3(1.35, 0, 0.25), J.FOOT_R: Vector3(0.012, -0.004, -0.045), J.LEG_R: Vector3(1.35, 0, 0.25)}
const _TKB := {J.HEAD: Vector3(0.05, 0, 0), J.TGT_L: Vector3(0.172, 0.395, 0.055), J.IK_L: Vector3(1, 1, 0.2), J.HND_L: Vector3(-0.3, 0, 0), J.TGT_R: Vector3(-0.172, 0.395, 0.055), J.IK_R: Vector3(1, 1, 0.2), J.HND_R: Vector3(-0.3, 0, 0)}
const SOLAT := [[0.0, _QYM], [4.4, _QYM], [5.4, _RKU], [7.2, _RKU], [8.1, _TGK], [8.9, _TGK], [9.8, _LTT], [10.5, _SJD], [12.2, _SJD], [12.9, _DDK], [13.8, _DDK], [14.5, _SJD], [16.1, _SJD],
	[16.9, _DDK], [19.0, _DDK], [19.6, _SLR], [20.3, _SLR], [21.2, _SLL], [21.9, _SLL], [22.5, _DDK], [23.0, _LTT], [23.9, _TGK], [24.6, _TKB], [25.2, _TKB], [26.0, _QYM]]

## One prayer cycle, the same for everyone; rows keep together (the back rows follow a breath behind).
static func _solat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	r.ph = _uni(r, t, 26.0, _late(r, 0.22))
	Anim._keyed(r, p)
	var down := smoothstep(0.02, 0.05, -p[J.HIPS].y)
	p[J.CHEST].x += sin(t * 1.7) * 0.012 * (1.0 - down)
	p[J.FACE].x = 0.55 + 0.45 * smoothstep(0.5, 0.9, p[J.HIPR].x)
	p[J.EXPR].x = 0.0

## Supplication: open palms raised, a murmur, then the palms are passed over the face. On its feet or on any seat.
static func _doa(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 7.0, _late(r, 0.4)) * 7.0
	AnimsCore._stand(p, t * 0.5)
	p[J.HIPR].z *= 0.4
	p[J.CHEST].z *= 0.4
	var wipe := Anim.hill(c, 4.9, 5.4, 6.0, 6.5)
	var down := smoothstep(5.4, 6.1, c)
	_open_palms(p, 1.0, sin(t * 1.3) * 0.12 + 0.1)
	p[J.CHEST].x = 0.03 + sin(t * 1.7) * 0.012
	p[J.HEAD] = Vector3(0.16 + sin(t * 0.8) * 0.02 - wipe * 0.05, 0, 0)
	if wipe > 0.0:
		var at := Vector3(0.048, 0.45 - down * 0.1, 0.172)
		p[J.TGT_L] = p[J.TGT_L].lerp(at, wipe)
		p[J.TGT_R] = Vector3(-p[J.TGT_L].x, p[J.TGT_L].y, p[J.TGT_L].z)
		p[J.IK_L] = Vector3(1, HEAD if wipe > 0.5 else CHEST, 0.45)
		p[J.IK_R] = p[J.IK_L]
		Anim.palm(p, BOTH, Vector3(0.35 - wipe * 0.5, 0, 0.5 - wipe * 0.5))
	p[J.FACE].x = maxf(0.6, wipe)
	if c < 4.6:
		var o := maxf(0.0, sin(t * 7.0) * 0.5 + sin(t * 4.3) * 0.3) * smoothstep(-0.2, 0.3, sin(t * 1.1))
		p[J.EXPR].x = 2.0 if o > 0.25 else 0.0
		p[J.FACE].y = o * 0.35
	else:
		p[J.EXPR].x = 1.0

## Joss sticks held to the brow, three bows, planted in the ash; palms together a moment, then a fresh bundle.
static func _incense(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 10.0
	var up := Anim.hill(c, 0.5, 1.4, 5.0, 5.7)
	var b := (c - 1.6) / 1.1
	var bow := pow(sin(clampf(b - floorf(b), 0.0, 1.0) * PI), 1.4) if b > 0.0 and b < 3.0 else 0.0
	var plant := Anim.hill(c, 5.7, 6.5, 7.0, 7.6)
	var held := c < 6.75 or c > 9.4
	_toes(p, 0.15, 0.06)
	Anim.hand(p, R, Vector3(-0.008, 0.25, 0.128), CHEST, 0.6)
	Anim.hand(p, L, Vector3(0.012, 0.238, 0.13), CHEST, 0.6)
	if up > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.008, 0.4, 0.192), up)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.014, 0.386, 0.192), up)
		p[J.IK_R] = Vector3(1, HEAD if up > 0.5 else CHEST, 0.6)
		p[J.IK_L] = Vector3(1, HEAD if up > 0.5 else CHEST, 0.6)
	p[J.ITEM_R] = Vector3(-0.1 - 0.1 * up, 0, 0)
	_bow(p, bow * 0.85)
	p[J.HEAD].x = 0.08 + bow * 0.12
	if plant > 0.0:   # leaning in, the right hand sets them in the ash
		_bow(p, plant * 0.42)
		p[J.HIPS].z += plant * 0.03
		p[J.FOOT_L].z = plant * 0.045
		p[J.FOOT_L].y = Anim.bump(c, 5.7, 6.4) * 0.02 + Anim.bump(c, 7.0, 7.7) * 0.02
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.01, 0.235, 0.255), plant)
		p[J.IK_R] = Vector3(1, ROOT if plant > 0.5 else CHEST, 0.4)
		if plant > 0.5:
			p[J.ITEM_R] = Vector3.ZERO
		p[J.HEAD].x += plant * 0.1
	var end := Anim.hill(c, 7.4, 8.0, 8.9, 9.5)
	if end > 0.0:
		_palms(p, 1.0, 0.272, 0.13)
		p[J.CHEST].x += end * 0.12
		p[J.HEAD].x += Anim.hill(c, 8.0, 8.4, 8.6, 9.0) * 0.2
	r.show("r", "joss" if held else "")
	p[J.PROP_P] = Vector3(0, 0, 0.29)
	p[J.PROP2_P] = Vector3(0, 0.187, 0.29)
	p[J.PROP2_S] = Vector3.ONE * (TINY if held and c < 8.0 else 1.0 - 0.999 * smoothstep(9.4, 10.0, c))
	p[J.FACE].x = 0.5 + 0.5 * maxf(up * smoothstep(1.4, 1.8, c), end)
	p[J.EXPR].x = 1.0 if end > 0.5 else 0.0

## On the cushion: palms together, raised to the brow, bowing until both hands rest on the ground, and up again.
static func _kneel_pray(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	Anim.seat(p, Anim.KNEEL)
	p[J.HIPS].y += 0.016
	p[J.FOOT_L].y += 0.012
	p[J.FOOT_R].y += 0.012
	p[J.PROP_P] = Vector3(0, 0, 0.03)
	var up := Anim.hill(c, 1.2, 2.0, 2.6, 3.2)
	var dn := Anim.hill(c, 2.9, 4.0, 5.0, 6.2)
	var y := 0.262 + sin(t * 1.7) * 0.003
	var at := Vector3(0.0165, y, 0.132).lerp(Vector3(0.0165, 0.43, 0.18), up)
	Anim.hand(p, BOTH, at, HEAD if up > 0.5 else CHEST, 0.9)
	Anim.palm(p, BOTH, Vector3(-0.5, 0, 0))
	if dn > 0.0:
		var lay := smoothstep(0.35, 1.0, dn)
		var q := Vector3(0.0165, 0.262, 0.132).lerp(Vector3(0.075, 0.035, 0.21), lay)
		if lay > 0.02:
			Anim.hand(p, BOTH, q.lerp(Vector3(0.0165, 0.2, 0.15), 1.0 - lay), ROOT, 0.4)
		p[J.HIPS] += Vector3(0, dn * 0.016, -dn * 0.01)
		p[J.HIPR].x = dn * 0.72
		p[J.CHEST].x = dn * 0.5
		p[J.FOOT_L].z -= dn * 0.03
		p[J.FOOT_R].z -= dn * 0.03
	p[J.HEAD].x = 0.12 - up * 0.02 + dn * 0.16
	p[J.FACE].x = 0.6 + 0.4 * maxf(up, dn)
	p[J.EXPR].x = 1.0 if c > 6.4 or c < 1.0 else 0.0

## The lamp is circled three times, then the right hand takes its warmth to the eyes, and the head is bowed.
static func _aarti(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 10.0
	_toes(p)
	p[J.HIPS] = Vector3(sin(t * 0.9) * 0.005, -0.003, 0)
	var circ := Anim.hill(c, 0.3, 1.0, 5.3, 6.0)
	var a := (c - 0.6) / 5.0 * TAU * 3.0
	var at := Vector3(0.062, 0.245, 0.13).lerp(Vector3(0.05 - sin(a) * 0.05, 0.29 + cos(a) * 0.045, 0.165), circ)
	Anim.hand(p, L, at, CHEST, 0.35)
	p[J.ITEM_L] = Vector3(-p[J.CHEST].x, 0, sin(a) * 0.06 * circ)
	# the other hand supports the far rim while the lamp goes round
	var r0 := at + Vector3(-0.104, -0.002, 0.0)
	var warm := Anim.hill(c, 6.1, 6.6, 7.0, 7.3)
	var eyes := Anim.hill(c, 7.0, 7.6, 8.4, 9.0)
	Anim.hand(p, R, r0, CHEST, 0.35)
	if c > 5.6 and c < 9.6:
		var q := Anim.hill(c, 5.6, 6.1, 9.0, 9.6)
		var over := at + Vector3(-0.055, 0.085 - warm * 0.02, 0.012)
		p[J.TGT_R] = r0.lerp(over, q).lerp(Vector3(-0.02, 0.415, 0.178), eyes)
		p[J.IK_R] = Vector3(1, HEAD if eyes > 0.5 else CHEST, 0.45)
		p[J.HND_R] = Vector3(0.7 * q * (1.0 - eyes) - 0.4 * eyes, 0, 0)
	p[J.CHEST] = Vector3(0.05 + eyes * 0.07 + sin(t * 1.7) * 0.01, -sin(a) * 0.08 * circ, -sin(a) * 0.04 * circ)
	p[J.HEAD] = Vector3(0.1 + eyes * 0.12, -sin(a) * 0.05 * circ, 0)
	p[J.FACE].x = clampf(0.35 + eyes, 0.0, 1.0)
	if circ > 0.5:   # singing under the breath
		var o := maxf(0.0, sin(t * 5.0) * 0.6 + sin(t * 3.1) * 0.4)
		p[J.EXPR].x = 2.0 if o > 0.3 else 1.0
		p[J.FACE].y = o * 0.4

## Swinging the hand bell in a steady peal, the free palm open before the breast.
static func _bell(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 4.8
	var on := Anim.hill(c, 0.1, 0.5, 3.6, 4.2)
	var s := sin(c * TAU * 2.5) * on
	AnimsCore._stand(p, t * 0.6)
	Anim.hand(p, R, Vector3(-0.115 + s * 0.012, 0.335 - (1.0 - on) * 0.05 + absf(s) * 0.006, 0.13), CHEST, 0.3)
	p[J.HND_R] = Vector3(0, 0, s * 0.35)
	p[J.ITEM_R] = Vector3(0.1, 0, -sin(c * TAU * 2.5 - 0.7) * 0.6 * on)
	Anim.hand(p, L, Vector3(0.022, 0.262, 0.126), CHEST, 0.7)
	p[J.HND_L] = Vector3(-0.5, 0, 0)
	p[J.CHEST] += Vector3(0.05, s * 0.02, 0)
	p[J.HEAD] = Vector3(0.1 + (1.0 - on) * 0.1, 0, sin(t * 0.8) * 0.03)
	p[J.FACE].x = 0.55 + 0.45 * (1.0 - on)

## Tray of offerings: raised to the brow, set down with a bow, palms together. Plays once and stays at rest.
static func _offer(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	_toes(p, 0.15, 0.06)
	var up := Anim.hill(c, 0.3, 1.1, 1.5, 2.2)
	var dn := Anim.hill(c, 1.9, 3.0, 3.3, 4.2)
	var held := c < 3.12
	var end := smoothstep(3.7, 4.3, c)
	Anim.hand(p, BOTH, Vector3(0.094, 0.225 + up * 0.12, 0.14 + up * 0.02), CHEST, 0.35)
	p[J.LOAD_P] = Vector3(0, 0.014, 0.022)
	if dn > 0.0:
		p[J.HIPS] = Vector3(0, -0.068 * dn, -0.02 * dn)
		p[J.HIPR].x = 0.42 * dn
		p[J.CHEST].x = 0.42 * dn
		p[J.FOOT_L].z = 0.03 * dn
		p[J.FOOT_R].z = -0.035 * dn
		p[J.LEG_L] = Vector3(0, 0.2, 0.25 * dn)
		p[J.LEG_R] = Vector3(0.9 * dn, 0.2, 0.25 * dn)
		p[J.LOAD_R] = Vector3(-0.84 * dn, 0, 0)
		var low := Vector3(0.094, 0.225, 0.14).lerp(Vector3(0.094, 0.03, 0.19), dn)
		if held:
			Anim.hand(p, BOTH, low, ROOT if dn > 0.02 else CHEST, 0.35)
		else:   # letting go, the hands draw back
			Anim.hand(p, BOTH, Vector3(0.094, 0.03, 0.19).lerp(Vector3(0.03, 0.25, 0.13), smoothstep(3.12, 4.0, c)), ROOT, 0.4)
	p[J.HEAD].x = 0.1 + up * 0.08 - dn * 0.15
	r.show("both", "offer_tray" if held else "")
	r.show("prop", "" if held else "offer_tray")
	p[J.PROP_P] = Vector3(0, 0.012, 0.215)
	if end > 0.0:
		_palms(p, end)
		var b := Anim.hill(c, 4.4, 4.9, 5.2, 5.8)
		_bow(p, b * 0.42)
		p[J.HEAD].x += b * 0.12
		p[J.FACE].x = maxf(p[J.FACE].x, b)
	p[J.CHEST].x += sin(t * 1.7) * 0.01
	p[J.EXPR].x = 1.0

## The bobohizan's or bard's long chant: swaying from foot to foot, the bells marking every step, one hand telling it.
static func _chant(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU            # one long breath: four sways
	var s := sin(a * 4.0)
	var beat := a * 8.0
	p[J.HIPS] = Vector3(s * 0.017, -0.006 - absf(s) * 0.004, 0)
	p[J.HIPR] = Vector3(0, s * 0.08, s * 0.05)
	p[J.CHEST] = Vector3(0.05, -s * 0.06 + sin(a) * 0.1, -s * 0.1)
	p[J.HEAD] = Vector3(0.02 - 0.12 * smoothstep(0.2, 1.0, sin(a - 0.6)), sin(a) * 0.22, s * 0.06)
	p[J.FOOT_L] = Vector3(0.004, maxf(0.0, -s - 0.35) * 0.018, 0)
	p[J.FOOT_R] = Vector3(-0.004, maxf(0.0, s - 0.35) * 0.018, 0)
	_toes(p, 0.2, 0.12)
	var shake := maxf(0.0, sin(beat))
	Anim.hand(p, R, Vector3(-0.15, 0.325 + shake * 0.03, 0.125), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(-0.05, 0, 0.0) + Vector3(cos(beat) * 0.22, 0, sin(beat * 2.0) * 0.12)
	# the left hand rises palm up with the verse, turns over and sinks
	var v := 0.5 - 0.5 * cos(a * 2.0)
	Anim.hand(p, L, Vector3(0.11 + v * 0.07, 0.225 + v * 0.17, 0.13 - v * 0.03), CHEST, 0.25)
	p[J.HND_L] = Vector3(-0.2 * v, 0, 0.8 * v - 0.2)
	var o := absf(sin(t * 4.2) * 0.6 + sin(t * 2.6) * 0.4)
	p[J.FACE] = Vector3(0.45 + 0.4 * smoothstep(0.3, 0.9, sin(a - 0.6)), o * 0.6 * smoothstep(-0.95, -0.7, sin(a * 2.0)), 0.2)
	p[J.EXPR].x = 2.0 if p[J.FACE].y > 0.12 else 0.0

## Laying out the miring: a pinch from the held plate onto each dish in turn, then a hand passed over them in blessing.
static func _miring(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 10.0
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	p[J.PROP_P] = Vector3(0, 0.002, 0.24)
	Anim.hand(p, L, Vector3(0.075, 0.205, 0.13), CHEST, 0.35)
	p[J.ITEM_L] = Vector3(-0.25, 0, 0)
	var from := Vector3(0.05, 0.245, 0.15)
	if c < 6.3:
		var n := mini(int(c / 2.1), 2)
		var q := c / 2.1 - n
		var out := Anim.hill(q, 0.3, 0.56, 0.68, 0.98)
		var x := (n - 1) * 0.1
		Anim.hand(p, R, from.lerp(Vector3(x - 0.015, 0.2 + sin(out * PI) * 0.02, 0.165), out), CHEST, 0.35)
		if out > 0.5:   # over the dish, which lies on the ground
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(x, 0.115, 0.185), (out - 0.5) * 2.0)
		p[J.CHEST] += Vector3(0.2 + out * 0.24, -x * out * 1.8, 0)
		p[J.HEAD] = Vector3(0.1, x * 1.6 * out + 0.2 * (1.0 - out), 0)
		p[J.HND_R] = Vector3(0.6, 0, 0)
	else:
		var w := Anim.hill(c, 6.3, 6.9, 9.2, 9.9)
		var a := (c - 6.6) / 2.6 * TAU * 2.0
		Anim.hand(p, R, from.lerp(Vector3(-0.02 - sin(a) * 0.075, 0.262 + cos(a) * 0.012, 0.2), w), CHEST, 0.25)
		p[J.HND_R] = Vector3(0.75 * w + 0.6 * (1.0 - w), 0, 0)
		p[J.CHEST] += Vector3(0.2, -sin(a) * 0.12 * w, 0)
		p[J.HEAD] = Vector3(0.14, -sin(a) * 0.12 * w, 0)
		var o := absf(sin(t * 4.6)) * w
		p[J.EXPR].x = 2.0 if o > 0.35 else 0.0
		p[J.FACE] = Vector3(0.45, o * 0.4, 0)

## Dipping the sprig and sprinkling water to the front, right and left; an imam opens his palms in doa instead.
static func _bless(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	if r.kind == "imam":
		r.show("r", "")
		r.show("l", "")
		_doa(p, r, t, k)
		return
	var c := r.ph * 5.0
	AnimsCore._stand(p, t * 0.6)
	Anim.hand(p, L, Vector3(0.062, 0.232, 0.125), CHEST, 0.35)
	var n := int(c / 1.25)
	var q := c / 1.25 - n
	var way: float = -0.35 if n == 1 else (0.35 if n == 2 else 0.0)
	var dip := Anim.hill(q, 0.0, 0.16, 0.24, 0.42)
	var flick := Anim.hill(q, 0.56, 0.68, 0.78, 1.0)
	var up := Anim.hill(q, 0.3, 0.54, 0.58, 0.7)
	if n == 3:   # the hand held out over the bowed head
		dip = 0.0
		flick = 0.0
		up = 0.0
	var home := Vector3(-0.07, 0.29, 0.13)
	var bowl := Vector3(0.03, 0.305, 0.142)
	Anim.hand(p, R, home.lerp(bowl, dip).lerp(Vector3(-0.13, 0.39, 0.07), up).lerp(Vector3(-0.09 + way * 0.12, 0.31, 0.215), flick), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.2, 0, 0).lerp(Vector3(2.7, 0, -0.35), dip).lerp(Vector3(-0.7, 0, 0.1), up).lerp(Vector3(1.35, 0, 0), flick)
	p[J.CHEST] += Vector3(0.04 + dip * 0.06 + flick * 0.12, way * (0.4 + flick * 0.3), 0)
	p[J.HEAD] = Vector3(0.08 + dip * 0.12, way * 0.4 + dip * 0.15, 0)
	if n == 3:
		var h := Anim.hill(q, 0.0, 0.3, 0.75, 1.0)
		p[J.TGT_R] = home.lerp(Vector3(-0.1, 0.33, 0.2), h)
		p[J.ITEM_R] = Vector3(0.2 + h * 0.9, 0, 0)
		p[J.HEAD].x += h * 0.1
		p[J.FACE].x = maxf(p[J.FACE].x, h * 0.9)
	p[J.EXPR].x = 1.0

# ---------- festivals ----------

## The same as _tread for long cycles holding several pairs of steps.
static func _tread_n(p: PackedVector3Array, r: Anim.Rig, pairs: float, s: float, lift: float, duty: float, wide := 0.0) -> float:
	var q := clampf(r.vel / 0.12, 0.0, 1.0)
	s *= (0.8 if r.skirt else 1.0)
	r.stride = maxf(2.0 * s / duty, 0.02) * pairs
	var f := fposmod(r.ph * pairs, 1.0)
	AnimsCore._step(p, L, f, s * q, lift, duty, wide)
	AnimsCore._step(p, R, fposmod(f + 0.5, 1.0), s * q, lift, duty, wide)
	return f * TAU

## Under the kavadi: a stately, swaying dance step, the knees giving on every beat, dipping and lifting the arch;
## both hands stay on its frame. Standing still, the bearer turns once round every other time.
static func _kavadi_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _tread_n(p, r, 2.0, 0.045, 0.034, 0.6, 0.008)
	var s := sin(a)
	var big := sin(r.ph * TAU)
	var dip := 0.5 - 0.5 * cos(a * 2.0)
	p[J.HIPS] = Vector3(s * 0.016, -0.006 - dip * 0.012, 0)
	p[J.HIPR] = Vector3(0.02, -cos(a) * 0.1, s * 0.05)
	p[J.CHEST] = Vector3(-0.03 + dip * 0.05, cos(a) * 0.08 + big * 0.16, -s * 0.085 - big * 0.05)
	p[J.HEAD] = Vector3(0.0, -big * 0.1, s * 0.05 + big * 0.05)
	_toes(p, 0.3, 0.2)
	p[J.LOAD_P] = Vector3(0.118, -0.02 + sin(a * 2.0 - 0.9) * 0.004, -0.004)
	p[J.LOAD_R] = Vector3(sin(a * 2.0 - 0.6) * 0.03, 0, sin(a - 0.7) * 0.05)
	var y := 0.372 + sin(a * 2.0 - 0.9) * 0.004
	Anim.hand(p, L, Vector3(0.212, y + s * 0.008, 0.055), CHEST, 0.15)
	Anim.hand(p, R, Vector3(-0.212, y - s * 0.008, 0.055), CHEST, 0.15)
	p[J.FACE].x = 0.35 + 0.35 * smoothstep(-0.2, 0.6, big)
	p[J.EXPR].x = 1.0
	if r.vel < 0.02 and int(t / 4.8) % 2 == 1:
		_spin(p, smoothstep(0.08, 0.92, r.ph) * TAU)

## The pot of milk on the head: level as water, one hand on it, the other swaying.
static func _pot_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _tread(p, r, 0.046, 0.022, 0.6)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.01, -0.004 - 0.003 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.08, s * 0.05)
	p[J.CHEST] = Vector3(-0.03, cos(a) * 0.08, -s * 0.06)
	p[J.HEAD] = Vector3(0.0, 0, s * 0.012)
	p[J.LOAD_R] = Vector3(0, 0, sin(a - 0.6) * 0.02)
	var side := R if r.seed % 2 == 0 else L
	var x := -1.0 if side == R else 1.0
	if r.seed % 3 == 2:   # both hands
		Anim.hand(p, BOTH, Vector3(0.158, 0.5, 0.03), HEAD, 0.35)
	else:
		Anim.hand(p, side, Vector3(x * 0.16, 0.5, 0.035), HEAD, 0.35)
		Anim.arm(p, 1 - side, -cos(a) * 0.3 * x, 0.2, 0.1, 0.35)
	p[J.FACE].x = 0.4 + 0.5 * smoothstep(0.2, 0.7, sin(t * 0.7))

## Across the embers (Theemithi): brisk, upright, eyes ahead; palms together, or both hands on a pot when one is set on the head.
static func _firewalk(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := _tread(p, r, 0.056, 0.04, 0.5)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.006, -0.003 - 0.005 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0.03, -cos(a) * 0.09, s * 0.03)
	p[J.CHEST] = Vector3(0.03, cos(a) * 0.1, -s * 0.035)
	p[J.HEAD] = Vector3(-0.06, -cos(a) * 0.02, 0)
	if r.ids[3] != "" and r.ids[3] != "none":
		Anim.hand(p, BOTH, Vector3(0.158, 0.5, 0.03), HEAD, 0.35)
	else:
		_palms(p, 1.0, 0.3 + cos(a * 2.0) * 0.003, 0.145)
	p[J.FACE] = Vector3(0.05, 0, -0.1)
	p[J.EXPR] = Vector3(0, 0, 0)

## Standing in the trough of milk after the walk: slow treading, palms raised in thanks, a smile.
static func _milk_step(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var a := c * TAU / 1.5
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.012, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, s * 0.045)
	p[J.CHEST] = Vector3(0, 0, -s * 0.06)
	p[J.FOOT_L] = Vector3(0, maxf(0.0, -s) * 0.028, 0)
	p[J.FOOT_R] = Vector3(0, maxf(0.0, s) * 0.028, 0)
	_toes(p, 0.15, 0.1)
	var up := Anim.hill(c, 0.6, 1.7, 3.2, 4.2)
	var bow := Anim.hill(c, 4.1, 4.6, 5.0, 5.7)
	Anim.hand(p, BOTH, Vector3(0.0165, 0.28, 0.135).lerp(Vector3(0.018, 0.455, 0.172), up), HEAD if up > 0.5 else CHEST, 0.9)
	Anim.palm(p, BOTH, Vector3(-0.5, 0, 0))
	p[J.CHEST].x = -up * 0.1 + bow * 0.18
	p[J.HEAD].x = 0.02 - up * 0.12 + bow * 0.16
	p[J.FACE].x = maxf(0.3, maxf(up, bow))
	p[J.EXPR].x = 1.0

const _LAMPS := ["lamps_0", "lamps_1", "lamps_2", "lamps_3"]

## Lighting a row of three lamps, shuffling sideways on the heels, a hand cupped round each new flame. Then a breeze
## comes and puts them all out, and it is begun again with a smile.
static func _lamp_light(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 13.0
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPR].x = 0.14
	var n := mini(int(c / 3.4), 2)
	var q := c - n * 3.4
	var bx := (n - 1 - (1.0 - smoothstep(0.0, 0.9, q) if n > 0 else 0.0)) * 0.15
	var shuf := Anim.bump(q, 0.0, 0.9) if n > 0 and c < 10.2 else 0.0
	var back := Anim.seg(c, 12.0, 12.9)
	if c > 10.2:
		bx = lerpf(0.15, -0.15, back)
		shuf = Anim.bump(c, 12.0, 12.9)
	var lx := (n - 1) * 0.16
	var on := Anim.hill(q, 1.0, 1.7, 2.3, 2.9) if c < 10.2 else 0.0
	var lit := n + (1 if q > 1.95 else 0) if c < 10.2 else 3
	var puff := c > 11.3
	if puff:
		lit = 0
	r.show("prop", _LAMPS[lit])
	p[J.PROP_P] = Vector3(0, 0, 0.24)
	# the shuffle: first one foot, then the other
	var hop := absf(sin(shuf * PI)) * 0.012
	p[J.HIPS] += Vector3(bx, shuf * 0.014, 0)
	p[J.FOOT_L] += Vector3(bx, hop, 0)
	p[J.FOOT_R] += Vector3(bx, shuf * 0.01, 0)
	p[J.CHEST] = Vector3(0.24 + on * 0.16, 0.05 * on, sin(shuf * PI) * 0.08)
	p[J.HEAD] = Vector3(-0.08 + on * 0.05, (lx - bx) * 1.5 * on, 0)
	var home := Vector3(bx - 0.055, 0.17, 0.135)
	Anim.hand(p, R, home.lerp(Vector3(lx - 0.045, 0.112, 0.125), on), ROOT, 0.4)
	p[J.ITEM_R] = Vector3(0.5, 0, 0).lerp(Vector3(1.85, 0.42, 0), on)
	Anim.hand(p, L, Vector3(bx + 0.055, 0.15, 0.115).lerp(Vector3(lx + 0.062, 0.075, 0.2), Anim.hill(q, 1.3, 1.9, 2.6, 3.1) if c < 10.2 else 0.0), ROOT, 0.4)
	if c > 9.8:   # sitting back to look at them
		var joy := Anim.hill(c, 9.8, 10.4, 11.3, 11.6)
		p[J.CHEST].x -= joy * 0.14
		p[J.HEAD] += Vector3(-0.05, sin(c * 2.2) * 0.25, 0.12) * joy
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(bx + 0.02, 0.235, 0.12), joy)
		p[J.EXPR].x = 1.0
		p[J.FACE] = Vector3(0, 0, 0.5)
	if puff:
		var oh := Anim.hill(c, 11.35, 11.5, 11.8, 12.1)
		p[J.CHEST].x -= oh * 0.1
		p[J.EXPR].x = 3.0 if oh > 0.4 else 1.0
		p[J.FACE] = Vector3(0, oh * 0.8, oh)
		p[J.HEAD].z = Anim.bump(c, 12.0, 12.9) * 0.18

const _KOLAM := ["kolam_0", "kolam_0a", "kolam_0b", "kolam_0c", "kolam_1", "kolam_2", "kolam_3"]

## Kolam: the line trickled round the dots in one long looping sweep, the petals and the ring filled in, a happy look at it.
static func _kolam_draw(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 16.0
	Anim.seat(p, Anim.SQUAT)
	p[J.HIPR].x = 0.16
	var mid := Vector3(0, 0, 0.235)
	p[J.PROP_P] = mid
	var h := Vector3(-0.05, 0.16, 0.14)
	var flow := 0.0
	var stage := 0
	if c < 7.0:   # the looping line
		var u := clampf((c - 0.8) / 5.8, 0.0, 1.0)
		var e := _petal(u)
		var on := Anim.hill(c, 0.2, 0.8, 6.6, 7.0)
		h = h.lerp(mid + Vector3(e.x, 0.062, e.y), on)
		flow = 1.0 if c > 0.8 and c < 6.6 else 0.0
		stage = mini(int(u * 4.0), 3) if u < 1.0 else 4
	elif c < 12.2:   # colour in the petals, tap by tap, then the ring
		var u := (c - 7.0) / 5.2
		var m := minf(u * 1.9, 1.0) * 8.0
		if u < 0.526:
			var w := m - floorf(m)
			var a := TAU * (floorf(m) + smoothstep(0.45, 1.0, w)) / 8.0 + PI / 8.0
			h = mid + Vector3(cos(a) * 0.088, 0.058 + Anim.bump(w, 0.4, 1.0) * 0.022, sin(a) * 0.088)
			flow = 1.0 if w < 0.42 else 0.0
			stage = 4 if u < 0.3 else 5
		else:
			var a := (u - 0.526) / 0.474 * TAU + PI / 8.0
			h = mid + Vector3(cos(a) * 0.122, 0.06, sin(a) * 0.122)
			flow = 1.0
			stage = 5
		h = Vector3(-0.05, 0.16, 0.14).lerp(h, Anim.hill(u, 0.0, 0.05, 0.95, 1.0))
		if u < 0.05 or u > 0.95:
			flow = 0.0
	else:
		stage = 6
	r.show("prop", _KOLAM[stage])
	var joy := Anim.hill(c, 12.2, 12.9, 15.0, 15.7)
	Anim.hand(p, R, h, ROOT, 0.35)
	p[J.HND_R] = Vector3(0.7 - joy * 0.7, 0, 0)
	p[J.PROP2_P] = h + Vector3(0.0, -0.012, 0.012)
	p[J.PROP2_S] = Vector3(1, maxf((h.y - 0.014) * flow, TINY), 1) if flow > 0.0 else Vector3.ONE * TINY
	Anim.hand(p, L, Vector3(0.072, 0.15, 0.125), ROOT, 0.45)
	p[J.CHEST] = Vector3(0.36 - joy * 0.22, -h.x * 0.9, h.x * -0.2)
	p[J.HEAD] = Vector3(-0.08 - joy * 0.04, h.x * 0.8 + joy * sin(c * 2.0) * 0.12, joy * 0.16 * sin(c * 2.0))
	if joy > 0.0:   # a wrist to the brow, then a contented nod
		var w := Anim.hill(c, 13.0, 13.5, 14.1, 14.7)
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.055 + sin(c * 7.0) * 0.012, 0.345, 0.2), w)
		p[J.EXPR].x = 1.0
		p[J.FACE] = Vector3(w * 0.8, 0, 0.6)


## Raya: on the knees before an elder, taking the offered hand in both of one's own, the forehead lowered to it.
static func _salam_elder(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 7.0) * 7.0
	Anim.seat(p, Anim.KNEEL)
	var take := Anim.hill(c, 0.4, 1.2, 5.0, 5.7)
	var bow := Anim.hill(c, 1.2, 2.0, 3.6, 4.3)
	var y := 0.178 + bow * 0.05
	var home := Vector3(0.045, 0.115, 0.085)
	Anim.hand(p, L, home.lerp(Vector3(0.016, y + 0.012, 0.215 - bow * 0.02), take), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-home.x, home.y, home.z).lerp(Vector3(-0.018, y - 0.012, 0.215 - bow * 0.02), take), ROOT, 0.3)
	p[J.HIPS].z -= bow * 0.034
	p[J.HIPR].x = bow * 0.14
	p[J.CHEST].x = 0.05 + take * 0.06 + bow * 0.3
	p[J.HEAD].x = 0.02 + bow * 0.36 - take * (1.0 - bow) * 0.18
	p[J.FACE].x = 0.2 * (1.0 - take) + bow
	p[J.EXPR].x = 1.0
	if c > 4.2 and c < 5.2:   # asking pardon
		p[J.EXPR].x = 2.0 if sin(t * 16.0) > 0.0 else 1.0
		p[J.FACE].y = 0.4
	var thanks := Anim.hill(c, 5.5, 6.0, 6.4, 6.9)   # own hand to the heart
	if thanks > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(0.008, 0.19, 0.105), thanks)
		p[J.HEAD].x += thanks * 0.12
	if r.female and r.skirt:
		p[J.LEG_L].z = 0.1
		p[J.LEG_R].z = 0.1

## The elder: seated (stool unless another seat is set), giving the right hand, the left laid on the bowed head.
static func _salam_receive(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 7.0) * 7.0
	var st := _sit(p, r, Anim.STOOL)
	_face_front(p)
	var low := 0.0 if st == Anim.STOOL else -0.02
	var give := Anim.hill(c, 0.1, 1.0, 5.1, 5.9)
	var bow := Anim.hill(c, 1.2, 2.0, 3.6, 4.3)
	var pat := Anim.hill(c, 1.9, 2.5, 3.5, 4.2)
	Anim.hand(p, R, Vector3(-0.06, 0.2 + low, 0.085).lerp(Vector3(0.0, 0.18 + bow * 0.05, 0.235 + bow * 0.015), give), ROOT, 0.25)
	p[J.HND_R] = Vector3(0.3 * give, 0, 0)
	var stroke := sin((c - 2.4) * 5.0) * 0.012 * pat
	Anim.hand(p, L, Vector3(0.06, 0.2 + low, 0.085).lerp(Vector3(0.05, 0.385, 0.215 + stroke), pat), ROOT, 0.25)
	p[J.HND_L] = Vector3(0.7 * pat, 0, 0)
	p[J.CHEST].x = 0.02 + give * 0.14 - pat * 0.07
	p[J.HEAD] = Vector3(0.12 * give + pat * 0.06, 0, pat * 0.12)
	p[J.FACE].x = 0.15 + pat * 0.4
	p[J.EXPR].x = 1.0
	if c > 3.9 and c < 6.2:
		Anim.talk(p, t)
		p[J.HEAD].x += sin(c * 6.0) * 0.04


## Chinese New Year: a red packet from the sleeve, given with both hands; then fist in palm for luck, and a wave.
static func _ang_pow(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 6.0) * 6.0
	AnimsCore._stand(p, t * 0.6)
	var give := Anim.hill(c, 0.9, 1.7, 2.5, 3.0)
	var held := c > 0.35 and c < 2.4
	r.show("both", "red_packet" if held else "")
	Anim.hand(p, BOTH, Vector3(0.03, 0.215, 0.118), CHEST, 0.45)
	p[J.LOAD_P] = Vector3(0, 0.022, 0.014)
	if give > 0.0:
		p[J.HIPR].x = give * 0.2
		p[J.HIPS].z -= give * 0.012
		p[J.CHEST].x = give * 0.34
		p[J.LOAD_R] = Vector3(-0.35 * give, 0, 0)
		Anim.hand(p, BOTH, Vector3(0.03, 0.215, 0.118).lerp(Vector3(0.028, 0.212, 0.205), give), ROOT, 0.35)
	p[J.HEAD] = Vector3(0.1 + give * 0.05, 0, 0.06)
	var luck := Anim.hill(c, 3.0, 3.4, 4.5, 4.9)
	if luck > 0.0:
		var dip := sin((c - 3.4) * TAU * 1.6) * 0.014 * luck
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.012, 0.268 + dip, 0.142), luck)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.016, 0.266 + dip, 0.152), luck)
		p[J.CHEST].x += luck * 0.12
	p[J.EXPR].x = 1.0
	if c > 1.4 and c < 4.6:
		Anim.talk(p, t)
	var glad := Anim.hill(c, 4.7, 5.0, 5.4, 5.8)
	p[J.FACE].x = glad
	p[J.EXPR].y = 1.0 if glad > 0.5 else 0.0
	p[J.HEAD].z += glad * 0.08

## The child: two hands out, a deep bow with the packet held, then up on the toes with joy, and safely tucked away.
static func _ang_pow_take(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 6.0) * 6.0
	AnimsCore._stand(p, t)
	var out := Anim.hill(c, 1.2, 1.9, 2.4, 2.9)
	var bow := Anim.hill(c, 2.7, 3.1, 3.4, 3.8)
	var joy := Anim.hill(c, 3.8, 4.1, 5.0, 5.4)
	r.show("both", "red_packet" if c > 2.4 and c < 5.7 else "")
	p[J.LOAD_P] = Vector3(0, 0.022, 0.012)
	p[J.LOAD_R] = Vector3(-0.2 * out, 0, 0)
	var at := Vector3(0.03, 0.225, 0.118).lerp(Vector3(0.028, 0.335, 0.215), out)
	at = at.lerp(Vector3(0.03, 0.42, 0.18), joy)
	Anim.hand(p, BOTH, at, CHEST, 0.4)
	_bow(p, bow * 0.75 + out * 0.12)
	p[J.HIPS].z -= bow * 0.02
	var hop := absf(sin((c - 4.0) * PI * 2.2)) * joy
	p[J.HIPS].y += hop * 0.045 - joy * (1.0 - hop) * 0.01
	p[J.FOOT_L].y = hop * 0.045
	p[J.FOOT_R].y = hop * 0.04
	p[J.LEG_L].x = hop * 0.6
	p[J.LEG_R].x = hop * 0.6
	p[J.HEAD] = Vector3(-0.2 * out - 0.12 * joy + 0.1 * bow, 0, sin(c * 5.0) * 0.08 * joy)
	if c < 1.2:   # waiting, rocking
		p[J.HEAD] = Vector3(-0.22, 0, sin(c * 5.0) * 0.1)
	p[J.EXPR].x = 5.0 if joy > 0.3 else 1.0
	p[J.FACE] = Vector3(bow, joy, joy * 0.8)
	if c > 5.3:   # tucked into the jacket, patted
		p[J.HEAD].x = 0.18

## New-year salad tossed as high as it will go, everyone calling out wishes.
static func _toss(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 3.2) * 4.0
	var n := int(u)
	var q := u - n
	var up := Anim.hill(q, 0.18, 0.5, 0.6, 1.0)
	var top := 0.42 + n * 0.022
	_toes(p)
	p[J.HIPS] = Vector3(0, -0.01 + up * 0.012, 0.004)
	p[J.CHEST] = Vector3(0.24 - up * 0.26, 0.1 - up * 0.1, 0)
	p[J.HEAD] = Vector3(0.05 - up * 0.2, 0, sin(u * PI) * 0.06)
	p[J.LEG_L].x = up * 0.5
	p[J.LEG_R].x = up * 0.5
	p[J.FOOT_L].y = up * 0.011
	p[J.FOOT_R].y = up * 0.011
	Anim.hand(p, R, Vector3(-0.06, 0.272, 0.185).lerp(Vector3(-0.09, top, 0.16), up), ROOT, 0.35)
	p[J.ITEM_R] = Vector3(2.05, 0.25, 0).lerp(Vector3(0.75, 0.2, 0), up)
	Anim.hand(p, L, Vector3(0.11, 0.2, 0.1).lerp(Vector3(0.14, 0.34, 0.1), up), CHEST, 0.4)
	var fly := clampf((q - 0.36) / 0.6, 0.0, 1.0)
	var ht := 4.0 * fly * (1.0 - fly)
	p[J.PROP_P] = Vector3(0, 0.2 + ht * (0.24 + n * 0.03), 0.33)
	p[J.PROP_R] = Vector3(0, u * 0.9, 0)
	p[J.PROP_S] = Vector3(0.8 + ht * 0.9, 0.5 + ht * 1.6, 0.8 + ht * 0.9)
	p[J.EXPR].x = 5.0 if q > 0.2 else 2.0
	p[J.FACE] = Vector3(0, 0.45 + up * 0.55, up)

## A child with a paper lantern: small springing steps, the lantern held out and watched, the free hand guarding it.
static func _lantern_walk(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _tread(p, r, 0.058, 0.034, 0.52)
	var s := sin(a)
	var hop := absf(sin(a - 0.5))
	p[J.HIPS] = Vector3(s * 0.007, hop * 0.016 - 0.008, 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.1, s * 0.03)
	p[J.CHEST] = Vector3(-0.02, cos(a) * 0.08 - 0.06, -s * 0.05)
	Anim.hand(p, R, Vector3(-0.09, 0.302 + hop * 0.008, 0.13), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.1 + sin(a * 2.0 - 1.0) * 0.07, -0.12, sin(a - 0.8) * 0.12)
	var guard := smoothstep(0.0, 0.5, sin(t * 0.9))
	Anim.arm(p, L, -cos(a) * 0.5, 0.35, 0.1, 0.4)
	Anim.reach(p, L, Vector3(0.0, 0.29, 0.19), guard, CHEST, 0.3)
	p[J.HEAD] = Vector3(-0.05 + guard * 0.08, -0.22 * guard + (1.0 - guard) * sin(t * 1.3) * 0.4, s * 0.05)
	p[J.EXPR].x = 5.0 if guard < 0.3 else 1.0
	p[J.FACE].y = 0.4 * (1.0 - guard)

## Writing circles and figures of eight in the dark with a sparkler, then a whirl with it held high.
static func _sparkler(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var a := c * TAU * 1.25
	var eight := Anim.hill(c, 2.8, 3.4, 5.0, 5.4)
	var whirl := Anim.hill(c, 5.3, 5.7, 7.2, 7.7)
	var b := absf(sin(c * PI * 1.25))
	p[J.HIPS] = Vector3(sin(a * 0.5) * 0.01, -0.008 + b * 0.01 + whirl * b * 0.02, 0)
	p[J.FOOT_L].y = maxf(0.0, sin(c * PI * 2.5)) * 0.022 * whirl
	p[J.FOOT_R].y = maxf(0.0, -sin(c * PI * 2.5)) * 0.022 * whirl
	_toes(p, 0.25, 0.15)
	var circ := Vector3(-0.12 + cos(a) * 0.06, 0.335 + sin(a) * 0.065, 0.13)
	var fig8 := Vector3(-0.06 + sin(a * 0.5) * 0.12, 0.35 + sin(a) * 0.05, 0.135)
	var high := Vector3(-0.19, 0.44, 0.04)
	Anim.hand(p, R, circ.lerp(fig8, eight).lerp(high, whirl), CHEST, 0.2)
	p[J.ITEM_R] = Vector3(1.0 - sin(a) * 0.3, 0, -cos(a) * 0.35).lerp(Vector3(0.9 - sin(a) * 0.3, 0, -sin(a * 0.5) * 0.9), eight).lerp(Vector3(0.15, 0, 0.5), whirl)
	Anim.arm(p, L, 0.35 + eight * 0.3, 0.55 + whirl * 0.85, 0.1, 0.4 - whirl * 0.2)
	p[J.CHEST] = Vector3(-0.05 - whirl * 0.06, (fig8.x + 0.06) * 1.5 * eight, whirl * 0.1)
	p[J.HEAD] = Vector3(-0.08 - whirl * 0.1, (-0.28 + cos(a) * 0.1) * (1.0 - eight) + fig8.x * 1.5 * eight, 0)
	p[J.EXPR].x = 5.0
	p[J.FACE] = Vector3(whirl * 0.9, 0.5 + b * 0.4, 0.6)
	p[J.EXPR].y = 1.0 if whirl > 0.5 else 0.0
	_spin(p, smoothstep(5.4, 7.5, c) * TAU)

## Arm's-length lighting shared by crackers and bamboo cannon: creep up, touch, leap back, cover the ears.
## lit = second the fuse takes; din = until when it bangs. Returns how much the ears are covered.
static func _fuse(p: PackedVector3Array, r: Anim.Rig, c: float, at: Vector3, lit: float, din: float, ln: float) -> float:
	var go := Anim.hill(c, 0.5, 1.5, lit + 0.15, lit + 0.65)
	var away := Anim.hill(c, lit + 0.15, lit + 0.65, ln - 1.1, ln - 0.2)
	var ears := Anim.hill(c, lit + 0.4, lit + 0.8, din + 0.4, din + 0.9)
	var hop := Anim.bump(c, lit + 0.15, lit + 0.6)
	var back := -0.13 * away
	p[J.HIPS] = Vector3(0, -0.012 * go - 0.03 * ears + hop * 0.05, go * 0.03 + back)
	p[J.FOOT_L] = Vector3(0.008, hop * 0.05 + Anim.bump(c, 0.7, 1.4) * 0.02 + Anim.bump(c, ln - 1.1, ln - 0.6) * 0.02, go * 0.055 + back)
	p[J.FOOT_R] = Vector3(-0.012, hop * 0.035 + Anim.bump(c, ln - 0.7, ln - 0.2) * 0.02, -0.03 * go + back)
	p[J.LEG_L] = Vector3(hop * 0.5, 0.2, 0.2 + ears * 0.2)
	p[J.LEG_R] = Vector3(go * 0.4 + hop * 0.5, 0.35, 0.2 + ears * 0.2)
	p[J.HIPR] = Vector3(go * 0.14, -away * 0.35, 0)
	p[J.CHEST] = Vector3(0.05 + go * 0.24 + ears * 0.2, go * 0.22 - away * 0.2, 0)
	p[J.HEAD] = Vector3(-go * 0.12 + ears * 0.05, -go * 0.2 + away * 0.5, ears * 0.12)
	# the lighting hand stretches out; the other shields the face
	Anim.hand(p, R, Vector3(-0.09, 0.22, 0.12).lerp(at, go), ROOT if go > 0.3 else CHEST, 0.2)
	p[J.ITEM_R] = Vector3(0.7, 0, 0).lerp(Vector3(1.6 + sin(c * 9.0) * 0.03, 0, 0), go)
	Anim.hand(p, L, Vector3(0.1, 0.19, 0.08).lerp(Vector3(0.07, 0.36, 0.17), go), CHEST, 0.3)
	if ears > 0.0:
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.158, 0.405, 0.03), ears)
		p[J.TGT_R] = Vector3(-0.09, 0.22, 0.12).lerp(Vector3(-0.158, 0.405, 0.03), ears) if c > lit + 0.4 else p[J.TGT_R]
		p[J.IK_L] = Vector3(1, HEAD if ears > 0.4 else CHEST, 0.6)
		p[J.IK_R] = p[J.IK_L]
	r.show("r", "fuse_stick" if c < lit + 0.4 or c > ln - 0.9 else "")
	p[J.FACE] = Vector3(0.3 * go, 0, -0.3 * go)
	return ears

## A string of firecrackers on its pole: lit from the foot, it burns upwards; hands over the ears, one eye open.
static func _cracker(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.0
	var ears := _fuse(p, r, c, Vector3(-0.045, 0.2, 0.2), 2.7, 7.0, 9.0)
	p[J.PROP2_P] = Vector3(-0.02, 0, 0.47)
	p[J.PROP_P] = Vector3(-0.02, 0.62, 0.47)
	var burn := clampf((c - 3.1) / 3.9, 0.0, 1.0)
	p[J.PROP_S] = Vector3(1, maxf(1.0 - burn, TINY), 1) if c < 8.2 else Vector3.ONE * maxf(Anim.seg(c, 8.3, 8.9), TINY)
	if c > 3.1 and c < 7.0:
		p[J.PROP_R] = Vector3(sin(t * 43.0) * 0.12, t * 7.0, sin(t * 37.0) * 0.12)
		p[J.HIPS].y += absf(sin(t * 9.0)) * 0.006
		p[J.HEAD].z += sin(t * 9.0) * 0.03
	if ears > 0.5:   # screwed up, then one look
		var peek := smoothstep(5.4, 5.7, c)
		p[J.FACE] = Vector3(1.0 - peek, 0.7, 0.8)
		p[J.EXPR] = Vector3(5, 0, 0)
	elif c > 7.2:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0, 0.7, 1)

## The bamboo cannon of Ramadan nights: stand beside its touch hole (0.42 away); one great bang, then a good laugh.
static func _cannon(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.0
	var ears := _fuse(p, r, c, Vector3(-0.04, 0.165, 0.18), 2.4, 3.9, 7.0)
	p[J.HIPR].x += Anim.hill(c, 0.6, 1.5, 2.5, 2.9) * 0.14
	var bang := Anim.bump(c, 3.35, 3.75)
	p[J.HIPS].y += bang * 0.03
	p[J.FOOT_L].y += bang * 0.03
	p[J.FOOT_R].y += bang * 0.03
	if ears > 0.5:
		p[J.FACE] = Vector3(1, 0.4 + bang * 0.6, 1)
		p[J.EXPR] = Vector3(3 if bang > 0.2 else 5, 0, 0)
	elif c > 4.2 and c < 6.2:
		var sh := absf(sin(t * 11.0))
		p[J.CHEST].x -= 0.12 - sh * 0.05
		p[J.HEAD].x -= 0.15
		p[J.HIPS].y -= sh * 0.006
		p[J.FACE] = Vector3(1, 0.5 + sh * 0.5, 0.6)
		p[J.EXPR] = Vector3(5, 1, 0)

## The big drum of the lion dance, played from the step of its cart: broad strokes with both arms, then a rolling run,
## the whole body riding the beat. Feet at the drum cart's (-0.42, 0.11, 0), facing its +x.
static func _drum_lion(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 4.8) * 12.0       # twelve beats of 0.4 s
	var up_l := 0.0
	var up_r := 0.0
	var force := 1.0
	if u < 4.0:      # broad alternating strokes
		up_r = absf(cos(u * PI * 0.5))
		up_l = absf(sin(u * PI * 0.5))
		up_r = 1.0 - pow(1.0 - up_r, 1.6)
		up_l = 1.0 - pow(1.0 - up_l, 1.6)
	elif u < 9.0:    # a roll that swells
		force = 0.28 + (u - 4.0) * 0.06
		up_r = absf(sin(u * PI)) * force
		up_l = absf(cos(u * PI)) * force
	else:            # three great blows with both sticks, flung wide
		var q := u - floorf(u)
		up_r = Anim.hill(q, 0.0, 0.45, 0.6, 0.92) * 1.15
		up_l = up_r
	var both := (up_l + up_r) * 0.5
	var beat := absf(sin(u * PI * 0.5))
	p[J.FOOT_L] = Vector3(0.024, 0, 0.012)
	p[J.FOOT_R] = Vector3(-0.024, 0, -0.012)
	_toes(p, 0.35, 0.35)
	p[J.HIPS] = Vector3((up_r - up_l) * 0.012, -0.02 + both * 0.012, 0)
	p[J.HIPR] = Vector3(0.05, 0, (up_r - up_l) * 0.05)
	p[J.CHEST] = Vector3(0.24 - both * 0.18, (up_l - up_r) * 0.16, (up_l - up_r) * 0.06)
	p[J.HEAD] = Vector3(-0.16 + beat * 0.08 - both * 0.06, (up_r - up_l) * 0.1 + sin(t * 0.9) * 0.18, 0)
	Anim.hand(p, L, Vector3(0.07, 0.402, 0.2).lerp(Vector3(0.16, 0.5, 0.07), up_l), ROOT, 0.3)
	Anim.hand(p, R, Vector3(-0.07, 0.402, 0.2).lerp(Vector3(-0.16, 0.5, 0.07), up_r), ROOT, 0.3)
	p[J.ITEM_L] = Vector3(1.66, 0.2, 0).lerp(Vector3(0.1, 0, -0.35), up_l)
	p[J.ITEM_R] = Vector3(1.66, -0.2, 0).lerp(Vector3(0.1, 0, 0.35), up_r)
	p[J.EXPR].x = 5.0 if u > 8.6 or u < 0.6 else 1.0
	p[J.FACE] = Vector3(0, 0.6 if u > 8.6 else 0.2, 0.5)

## Lion-dance cymbals: three crashes slid past one another, the fourth flung open overhead and left to ring.
static func _cymbals(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 2.4) * 4.0
	var n := int(u)
	var q := u - n
	var open := 1.0 - Anim.hill(q, 0.24, 0.42, 0.5, 0.9)
	var side := 1.0 if n % 2 == 0 else -1.0
	var ring := Anim.hill(u, 3.46, 3.7, 3.85, 4.0) + (1.0 - Anim.seg(u, 0.0, 0.2))
	var slide := (q - 0.42) * 0.12 * side
	AnimsCore._stand(p, t)
	p[J.HIPS].y -= (1.0 - open) * 0.01
	var x := 0.042 + open * 0.075
	Anim.hand(p, L, Vector3(x, 0.325 + slide, 0.155).lerp(Vector3(0.185, 0.45, 0.06), ring), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-x, 0.325 - slide, 0.155).lerp(Vector3(-0.185, 0.45, 0.06), ring), CHEST, 0.4)
	var shimmer := sin(t * 38.0) * 0.12 * ring
	p[J.ITEM_L] = Vector3(-0.1, 0, -0.12 * open - 0.5 * ring + shimmer)
	p[J.ITEM_R] = Vector3(-0.1, 0, 0.12 * open + 0.5 * ring + shimmer)
	p[J.CHEST].x = 0.06 - ring * 0.14
	p[J.CHEST].y = side * (1.0 - open) * 0.12
	p[J.HEAD] = Vector3((1.0 - open) * 0.08 - ring * 0.12, 0, side * 0.06)
	p[J.EXPR].x = 5.0 if ring > 0.3 else 1.0
	p[J.FACE] = Vector3(0, 0.4 + ring * 0.4, ring)

## Hand gong: held up by its cord, struck with a padded mallet, swinging and damped between the blows.
static func _gong_beat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 2.4) * 4.0
	var n := int(u)
	var q := u - n
	var soft := 0.55 if n == 1 or n == 3 else 1.0
	var wind := Anim.hill(q, 0.0, 0.3, 0.38, 0.52) * soft
	var hit := Anim.hill(q, 0.38, 0.52, 0.56, 0.95)
	var ring := (1.0 - smoothstep(0.0, 1.0, q - 0.52)) if q > 0.52 else 1.0 - smoothstep(0.0, 1.0, q + 0.48)
	AnimsCore._stand(p, t)
	Anim.hand(p, L, Vector3(0.088, 0.385, 0.145), CHEST, 0.35)
	p[J.ITEM_L] = Vector3(-p[J.CHEST].x, 0.25, sin((q + 0.48) * 14.0) * 0.12 * ring * soft)
	Anim.hand(p, R, Vector3(-0.1, 0.275, 0.13).lerp(Vector3(-0.19, 0.31, 0.07), wind).lerp(Vector3(-0.055, 0.268, 0.158), hit), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(0.25, 0, -0.75).lerp(Vector3(0, 0, 0.2), wind).lerp(Vector3(0.05, 0, -1.5), hit)
	p[J.HIPS].y -= hit * 0.007
	p[J.CHEST] += Vector3(0.03, -wind * 0.18 + hit * 0.14, 0)
	p[J.HEAD] = Vector3(hit * 0.07, 0.12, sin(u * PI * 0.5) * 0.09)
	p[J.EXPR].x = 5.0 if n == 2 else 1.0
	p[J.FACE] = Vector3(0, 0.3, 0.3)

## The laughing teaser who leads the lion: bouncing from foot to foot, fanning it on, beckoning, a cheeky shake, a twirl.
static func _buddha_tease(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	var a := c * TAU / 1.6
	var s := sin(a)
	var hop := absf(cos(a))
	var beck := Anim.hill(c, 1.5, 1.8, 3.1, 3.4)
	var shake := Anim.hill(c, 3.2, 3.6, 4.4, 4.8)
	var tw := smoothstep(4.9, 6.2, c)
	var off := Vector3(0, -(r.head_top - Anim.P_NECK.y) * r.head_s, 0.006)
	p[J.LOAD_P] = off
	if r.age == 0:
		r.show("head", "buddha_head_s")
	p[J.HIPS] = Vector3(s * 0.026, -0.03 + hop * 0.02, 0)
	p[J.HIPR] = Vector3(0, s * 0.12, s * 0.09)
	p[J.CHEST] = Vector3(0.1 + shake * 0.12, -s * 0.1, -s * 0.12)
	p[J.HEAD] = Vector3(-0.04, 0, s * 0.14 + sin(c * 19.0) * 0.1 * shake)
	p[J.FOOT_L] = Vector3(0.026, maxf(0.0, -s) * 0.05, 0.01)
	p[J.FOOT_R] = Vector3(-0.026, maxf(0.0, s) * 0.05, 0.01)
	p[J.LEG_L] = Vector3(maxf(0.0, -s) * -0.3, 0.55, 0.5)
	p[J.LEG_R] = Vector3(maxf(0.0, s) * -0.3, 0.55, 0.5)
	# the fan flutters low and high in turn
	var f := sin(t * 15.0)
	Anim.hand(p, R, Vector3(-0.17, 0.32 + s * 0.07, 0.13), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.5 + f * 0.35, 0.3, 0.35 - s * 0.3)
	var cur := maxf(0.0, sin(c * 9.0)) * beck
	Anim.hand(p, L, Vector3(0.17, 0.25 - s * 0.05, 0.08).lerp(Vector3(0.12, 0.31 + cur * 0.03, 0.19 - cur * 0.05), beck).lerp(Vector3(0.12, 0.2, 0.06), shake), CHEST, 0.4 + shake * 0.6)
	p[J.HND_L] = Vector3(0.9 * cur - 0.2, 0, 0)
	_spin(p, tw * TAU)

## Plaiting a rice parcel for Raya out of young coconut leaf: over, under, pull tight; held up to the light when done.
static func _ketupat_weave(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	p[J.PROP_P] = Vector3(-0.17, 0.0, 0.17)
	var show := Anim.hill(c, 4.3, 4.8, 5.4, 5.9)
	var n := int(c / 1.1)
	var q := c / 1.1 - n
	var pull := Anim.hill(q, 0.5, 0.75, 0.85, 1.0)
	var a := q * TAU
	Anim.hand(p, L, Vector3(0.03, 0.235, 0.14).lerp(Vector3(0.07, 0.36, 0.17), show), CHEST, 0.4)
	p[J.ITEM_L] = Vector3(-0.2, 0, sin(a) * 0.12)
	var w := Vector3(-0.012 + sin(a) * 0.018, 0.262 + cos(a) * 0.012, 0.152)
	Anim.hand(p, R, w.lerp(Vector3(-0.125, 0.3, 0.13), pull).lerp(Vector3(-0.05, 0.2, 0.12), show), CHEST, 0.4)
	p[J.ITEM_R] = Vector3(0.9 - pull * 0.6, 0, -0.9 + pull * 0.5)
	r.show("r", "ketupat_leaf" if show < 0.3 else "")
	p[J.CHEST] += Vector3(0.16 - show * 0.16, pull * -0.06, 0)
	p[J.HEAD] = Vector3(0.1 - show * 0.16, show * 0.15, sin(a) * 0.03 + show * 0.1)
	p[J.FACE] = Vector3(0.1, 0, show * 0.7)
	p[J.EXPR].x = 1.0

# ---------- dance and music ----------

## Sumazau: the arms swing loosely with the first steps, then open like the wings of a soaring bird and ride the air,
## the wrists rippling, the heels lifting in tiny steps, while the dancer slowly turns. Men spread wider and higher.
static func _sumazau(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 12.8, _late(r, 0.05)) * 16.0      # beats of 0.8 s
	var a := u * PI                                        # one step to a beat
	var s := sin(a)
	var fly := Anim.hill(u, 4.0, 5.6, 13.8, 15.6)
	var turn := smoothstep(5.0, 14.0, u) * TAU
	var man := 0.0 if r.female else 1.0
	var b := 0.5 - 0.5 * cos(a * 2.0)
	p[J.HIPS] = Vector3(s * (0.012 + man * 0.004), -0.007 - b * 0.006 - man * 0.004, 0)
	p[J.HIPR] = Vector3(0, s * 0.05, s * 0.045)
	p[J.CHEST] = Vector3(0.02 - fly * 0.05, -s * 0.05, -s * (0.07 + fly * 0.05))
	p[J.HEAD] = Vector3(0.03 - fly * 0.05, 0, s * 0.06)
	var hl := maxf(0.0, -s)
	var hr := maxf(0.0, s)
	p[J.FOOT_L] = Vector3(0.002 + man * 0.01, hl * 0.014, 0)
	p[J.LEG_L] = Vector3(hl * 0.6, 0.15 + man * 0.15, 0.1 + man * 0.12)
	p[J.FOOT_R] = Vector3(-0.002 - man * 0.01, hr * 0.014, 0)
	p[J.LEG_R] = Vector3(hr * 0.6, 0.15 + man * 0.15, 0.1 + man * 0.12)
	# wings: a slow beat that runs from the shoulder out to the finger tips
	var wave := sin(a - 0.5)
	var late := sin(a - 1.7)
	var swing := s * 0.4 * (1.0 - fly)
	p[J.ARM_L] = Vector3(swing + 0.1, 0, 0.2 + fly * 0.9)
	p[J.ARM_R] = Vector3(-swing + 0.1, 0, 0.2 + fly * 0.9)
	p[J.ELB_L].x = 0.25
	p[J.ELB_R].x = 0.25
	var el := 0.05 + man * 0.16 + wave * 0.2      # height of the wing over the shoulder
	var ln := 0.172 + man * 0.018
	Anim.reach(p, L, Vector3(0.093 + cos(el - s * 0.1) * ln, 0.288 + sin(el - s * 0.1) * ln, 0.035), fly, CHEST, 0.0)
	Anim.reach(p, R, Vector3(-0.093 - cos(el + s * 0.1) * ln, 0.288 + sin(el + s * 0.1) * ln, 0.035), fly, CHEST, 0.0)
	p[J.HND_L] = Vector3(0, 0, late * 0.75 * fly - 0.1)
	p[J.HND_R] = Vector3(0, 0, late * 0.75 * fly - 0.1)
	p[J.FACE] = Vector3(0.12 + 0.5 * fly * smoothstep(0.3, 0.9, sin(u * 0.55)), 0, 0.2)
	p[J.EXPR].x = 1.0
	_spin(p, turn)

## Magavau: the women's line, 0.30 apart, the left hand on the shoulder in front, rice stalks swaying in the right.
static func _magavau(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	_same_foot(r, k)
	var s := _line_step(p, r)
	Anim.hand(p, L, Vector3(0.055, 0.315, 0.2), CHEST, 0.25)
	Anim.hand(p, R, Vector3(-0.135, 0.25 - s * 0.01, 0.1), CHEST, 0.3)
	p[J.ITEM_R] = Vector3(0.25 + s * 0.12, 0, 0.12 - s * 0.16)
	p[J.HEAD] += Vector3(0.06, -0.05, 0)

## The one who leads it holds the sheaf up in both hands and calls to the spirit of the rice.
static func _magavau_lead(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_same_foot(r, k)
	var s := _line_step(p, r)
	var lift := 0.5 - 0.5 * cos(t * 0.9)
	Anim.hand(p, R, Vector3(-0.012, 0.275 + lift * 0.06, 0.15), CHEST, 0.45)
	Anim.hand(p, L, Vector3(0.018, 0.25 + lift * 0.06, 0.15), CHEST, 0.45)
	p[J.ITEM_R] = Vector3(0.1, 0, -s * 0.2)
	p[J.HEAD] += Vector3(-0.08 * lift, sin(t * 0.45) * 0.2, 0)
	Anim.talk(p, t * 0.6)

static func _line_step(p: PackedVector3Array, r: Anim.Rig) -> float:
	var a := _tread(p, r, 0.036, 0.02, 0.64)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.013, -0.005 - 0.004 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0.02, -cos(a) * 0.05, s * 0.05)
	p[J.CHEST] = Vector3(0.04, cos(a) * 0.05, -s * 0.09)
	p[J.HEAD] = Vector3(0, 0, s * 0.05)
	return s

## Ngajat. Men: low on bent knees behind the shield, slow deliberate steps, a sweeping hand, a coiled turn, then the
## shout and the light spring. Women: gliding on small steps, both wrists turning like leaves.
static func _ngajat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 12.8, _late(r, 0.08)) * 12.8
	if r.female:
		r.show("l", "")
		_ngajat_w(p, r, c)
		return
	var a := c * TAU / 3.2
	var s := sin(a)
	var turn := smoothstep(6.2, 10.0, c)
	var in_turn := Anim.hill(c, 5.9, 6.6, 9.6, 10.3)
	var coil := Anim.hill(c, 10.0, 10.9, 11.2, 11.45)
	var leap := Anim.bump(c, 11.3, 11.95)
	var shout := Anim.hill(c, 11.25, 11.4, 12.0, 12.4)
	p[J.HIPS] = Vector3(s * 0.026 * (1.0 - coil), -0.034 - coil * 0.026 - in_turn * 0.008 + leap * 0.085, 0)
	p[J.HIPR] = Vector3(0.08, s * 0.28 * (1.0 - in_turn), s * 0.04)
	p[J.CHEST] = Vector3(0.12 + coil * 0.2 - shout * 0.26, -s * 0.1 + in_turn * 0.25, -s * 0.12)
	p[J.HEAD] = Vector3(-0.06 - shout * 0.1, -s * 0.22 * (1.0 - in_turn), s * 0.08)
	# feet: lifted slowly, held, set down
	var fl := smoothstep(0.35, 0.95, -s) * (1.0 - coil)
	var fr := smoothstep(0.35, 0.95, s) * (1.0 - coil)
	p[J.FOOT_L] = Vector3(0.024 + fl * 0.01, fl * 0.05 + leap * 0.07, 0.03 + fl * 0.035)
	p[J.FOOT_R] = Vector3(-0.024 - fr * 0.01, fr * 0.05 + leap * 0.07, -0.03 + fr * 0.075)
	p[J.LEG_L] = Vector3(leap * 0.6 - fl * 0.3, 0.45, 0.45)
	p[J.LEG_R] = Vector3(leap * 0.6 - fr * 0.3, 0.45, 0.45)
	# the shield swings from guarding the front to wide open
	var open := clampf(0.5 - 0.5 * cos(a * 0.5) + in_turn * 0.4, 0.0, 1.0) * (1.0 - coil)
	Anim.hand(p, L, Vector3(0.06, 0.265, 0.17).lerp(Vector3(0.205, 0.31, 0.085), open).lerp(Vector3(0.16, 0.44, 0.08), shout), CHEST, 0.35)
	p[J.ITEM_L] = Vector3(0.0, 0.1 + open * 0.65, -0.12 - open * 0.25 + s * 0.08)
	# the free hand draws a long arc, the wrist turning over at each end
	var w := sin(a - 0.6)
	var wr := sin(a - 1.5)
	var sweep := Vector3(-0.17 - 0.02 * absf(w), 0.3 + w * 0.11, 0.09 - w * 0.05)
	Anim.hand(p, R, sweep.lerp(Vector3(-0.06, 0.2, 0.13), coil).lerp(Vector3(-0.17, 0.46, 0.06), shout), CHEST, 0.3)
	p[J.HND_R] = Vector3(wr * 0.7, 0, 0.3 + wr * 0.4)
	p[J.FACE] = Vector3(0.1, shout, -0.3 + shout * 0.6)
	p[J.EXPR] = Vector3(2 if shout > 0.3 else 0, 0, -0.4)
	_spin(p, -turn * TAU)

static func _ngajat_w(p: PackedVector3Array, _r: Anim.Rig, c: float) -> void:
	var a := c * TAU / 1.6
	var s := sin(a)
	var slow := c * TAU / 6.4
	var x := sin(slow)
	p[J.HIPS] = Vector3(s * 0.007 + x * 0.012, -0.012, 0)
	p[J.HIPR] = Vector3(0, x * 0.14, x * 0.05 + s * 0.02)
	p[J.CHEST] = Vector3(0.0, -x * 0.06, -x * 0.12)
	p[J.HEAD] = Vector3(0.06, -x * 0.2, x * 0.1)
	p[J.FOOT_L] = Vector3(0, maxf(0.0, -s) * 0.011, 0.006)
	p[J.FOOT_R] = Vector3(0, maxf(0.0, s) * 0.011, -0.006)
	p[J.LEG_L] = Vector3(maxf(0.0, -s) * 0.4, 0.12, 0.05)
	p[J.LEG_R] = Vector3(maxf(0.0, s) * 0.4, 0.12, 0.05)
	# one hand high, the other low, changing places
	var w := sin(slow - 0.5)
	var hl := sin(c * TAU / 3.2)
	Anim.hand(p, L, Vector3(0.18, 0.3 + w * 0.09, 0.085 - w * 0.02), CHEST, 0.3)
	Anim.hand(p, R, Vector3(-0.18, 0.3 - w * 0.09, 0.085 + w * 0.02), CHEST, 0.3)
	p[J.HND_L] = Vector3(hl * 0.8, 0, 0.35 + cos(c * TAU / 3.2) * 0.5)
	p[J.HND_R] = Vector3(-hl * 0.8, 0, 0.35 - cos(c * TAU / 3.2) * 0.5)
	p[J.FACE].x = 0.3
	p[J.EXPR].x = 1.0
	_spin(p, smoothstep(0.0, 1.0, (c - 3.2) / 8.0) * TAU)

## Rice wine from a length of bamboo: raised to the company with a long cheer, drained, a gasp, a grin.
static func _tuak_toast(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := _uni(r, t, 6.0, _late(r, 0.15)) * 6.0
	AnimsCore._stand(p, t)
	var up := Anim.hill(c, 0.5, 1.0, 2.1, 2.5)
	var sip := Anim.hill(c, 2.3, 2.8, 3.8, 4.2)
	var ah := Anim.hill(c, 4.1, 4.3, 4.8, 5.3)
	var bob := absf(sin((c - 1.0) * PI * 2.0)) * up
	Anim.hand(p, R, Vector3(-0.07, 0.24, 0.13).lerp(Vector3(-0.15, 0.47, 0.11), up).lerp(Vector3(-0.012, 0.335, 0.172), sip), CHEST, 0.35)
	p[J.TGT_R].y += bob * 0.012
	if sip > 0.5:
		p[J.IK_R].y = HEAD
	p[J.ITEM_R] = Vector3(-1.0 * smoothstep(0.6, 1.0, sip), 0, 0)
	Anim.hand(p, L, Vector3(0.11, 0.19, 0.045).lerp(Vector3(0.17, 0.42, 0.07), up), CHEST, 0.9 - up * 0.6)
	if ah > 0.0:   # wipes the mouth with the back of the hand
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.03 - Anim.seg(c, 4.3, 4.9) * 0.05, 0.36, 0.178), ah)
	p[J.CHEST].x = -up * 0.1 - sip * 0.1 + ah * 0.06
	p[J.HIPS].y += up * 0.006 - bob * 0.004
	p[J.HEAD] = Vector3(-0.1 * up - 0.24 * sip + 0.1 * ah, 0, 0.1 * ah)
	if up > 0.3:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0, up, up)
	elif sip > 0.3:
		p[J.EXPR].x = 3.0
		p[J.FACE] = Vector3(smoothstep(0.6, 1.0, sip), 0.1, 0)
	elif ah > 0.3:
		p[J.EXPR] = Vector3(5, 1, 0)
		p[J.FACE] = Vector3(ah, 0.8, 1)
	else:
		p[J.EXPR].x = 1.0


## Joget: step, heel tap and swing to one side, back to the other, then a quick turn. A man and a woman facing each
## other move the same way round, since the women dance it mirrored.
static func _joget(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 4.8) * 8.0      # eight beats of 0.6 s
	var a := u * PI
	var b := absf(sin(a))
	var x := sin(u * PI * 0.5) * (1.0 - Anim.hill(u, 5.6, 6.0, 7.6, 8.0))
	var tw := smoothstep(5.8, 7.8, u)
	p[J.HIPS] = Vector3(x * 0.03, -0.014 + b * 0.012, 0)
	p[J.HIPR] = Vector3(0, x * 0.2, x * 0.09)
	p[J.CHEST] = Vector3(-0.02, -x * 0.26, -x * 0.13)
	p[J.HEAD] = Vector3(-0.03, x * 0.1, x * 0.14)
	var tl := smoothstep(0.3, 0.9, -x)    # the light foot taps its heel in front
	var tr := smoothstep(0.3, 0.9, x)
	var st := maxf(0.0, sin(u * TAU)) * Anim.hill(u, 5.6, 6.0, 7.6, 8.0)
	var st2 := maxf(0.0, -sin(u * TAU)) * Anim.hill(u, 5.6, 6.0, 7.6, 8.0)
	p[J.FOOT_L] = Vector3(0.01, tl * (0.012 + b * 0.014) + st * 0.025, tl * 0.055)
	p[J.FOOT_R] = Vector3(-0.01, tr * (0.012 + b * 0.014) + st2 * 0.025, tr * 0.055)
	p[J.LEG_L] = Vector3(-tl * 0.5, 0.25, 0.15)
	p[J.LEG_R] = Vector3(-tr * 0.5, 0.25, 0.15)
	if r.female:   # one hand at the hip on the sarong, the other flicking at shoulder height
		var w := sin(a * 2.0)
		Anim.hand(p, L, Vector3(0.18, 0.3 + x * 0.05 + b * 0.012, 0.09).lerp(Vector3(0.12, 0.18, 0.05), tr), CHEST, 0.35 + tr * 0.5)
		Anim.hand(p, R, Vector3(-0.18, 0.3 - x * 0.05 + b * 0.012, 0.09).lerp(Vector3(-0.12, 0.18, 0.05), tl), CHEST, 0.35 + tl * 0.5)
		p[J.HND_L] = Vector3(w * 0.5, 0, 0.5 * (1.0 - tr))
		p[J.HND_R] = Vector3(w * 0.5, 0, 0.5 * (1.0 - tl))
	else:          # arms loose and wide, a snap of the fingers on the beat
		Anim.hand(p, L, Vector3(0.17, 0.27 + x * 0.07, 0.12 - x * 0.05), CHEST, 0.4)
		Anim.hand(p, R, Vector3(-0.17, 0.27 - x * 0.07, 0.12 + x * 0.05), CHEST, 0.4)
		p[J.HND_L] = Vector3(-0.3 + b * 0.5, 0, 0)
		p[J.HND_R] = Vector3(-0.3 + b * 0.5, 0, 0)
	p[J.EXPR].x = 5.0 if tw > 0.1 and tw < 0.9 else 1.0
	p[J.FACE] = Vector3(0, 0.4, 0.4)
	_spin(p, tw * TAU)
	if r.female:
		Anim.mirror(p)

## Kolattam: own sticks struck together, the neighbour's on one side, own again, the other side; stepping all the while.
static func _kolattam(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 4.0) * 8.0      # beats of half a second, the blow in the middle of each
	var n := int(u)
	var q := u - n
	var hit := Anim.hill(q, 0.2, 0.46, 0.54, 0.95)
	var own := n % 2 == 0
	var side := 1.0 if n % 4 == 1 else -1.0      # + = to own left
	var a := u * PI
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.012 + (0.0 if own else side * hit * 0.016), -0.012 + absf(s) * 0.01, 0)
	p[J.HIPR] = Vector3(0, 0.0 if own else side * hit * 0.2, s * 0.05)
	p[J.CHEST] = Vector3(0.05 if own else 0.0, 0.0 if own else side * hit * 0.4, -s * 0.05)
	p[J.HEAD] = Vector3(-0.04, 0.0 if own else side * hit * 0.25, s * 0.07)
	p[J.FOOT_L] = Vector3(0.004, maxf(0.0, -s) * 0.03, maxf(0.0, -s) * 0.02)
	p[J.FOOT_R] = Vector3(-0.004, maxf(0.0, s) * 0.03, maxf(0.0, s) * 0.02)
	_toes(p, 0.25, 0.15)
	var wide := Vector3(0.15, 0.31, 0.11)
	if own:   # crossed before the breast, high and low in turn
		var y := 0.36 if n % 4 == 0 else 0.29
		Anim.hand(p, BOTH, wide.lerp(Vector3(0.052, y, 0.15), hit), CHEST, 0.35)
		p[J.ITEM_L] = Vector3(0.45, 0, -0.35).lerp(Vector3(0.35, 0, 0.75), hit)
		p[J.ITEM_R] = Vector3(0.45, 0, 0.35).lerp(Vector3(0.35, 0, -0.75), hit)
	else:     # one stick out to the neighbour, the other lifted behind
		var out := Vector3(0.19, 0.37, 0.12)
		var away := Vector3(0.13, 0.24, 0.08)
		Anim.hand(p, L, wide.lerp(out if side > 0.0 else away, hit), CHEST, 0.3)
		Anim.hand(p, R, Vector3(-wide.x, wide.y, wide.z).lerp(Vector3(-out.x, out.y, out.z) if side < 0.0 else Vector3(-away.x, away.y, away.z), hit), CHEST, 0.3)
		p[J.ITEM_L] = Vector3(0.45, 0, -0.35).lerp(Vector3(0.5, 0, -0.55) if side > 0.0 else Vector3(0.7, 0, 0.1), hit)
		p[J.ITEM_R] = Vector3(0.45, 0, 0.35).lerp(Vector3(0.5, 0, 0.55) if side < 0.0 else Vector3(0.7, 0, -0.1), hit)
	p[J.EXPR].x = 5.0 if n > 5 else 1.0
	p[J.FACE] = Vector3(0, 0.4, 0.4)

# eight half-beats: 1 = open tone in the middle of the skin, 0.6 = sharp stroke at the rim, 0 = silent
const _KOMP := [1.0, 0.0, 0.6, 0.6, 1.0, 1.0, 0.6, 0.0]

## The hand drum: held up by its frame in the left, the right palm striking. Used standing, seated and on the march.
static func _komp_hands(p: PackedVector3Array, r: Anim.Rig, t: float) -> float:
	var u := _uni(r, t, 1.6) * 8.0
	var n := int(u)
	var q := u - n
	var now: float = _KOMP[n]
	var next: float = _KOMP[(n + 1) % 8]
	var hit := maxf((1.0 - smoothstep(0.1, 0.55, q)) * (1.0 if now > 0.0 else 0.0), smoothstep(0.72, 1.0, q) * (1.0 if next > 0.0 else 0.0))
	var rim := 1.0 if (now if q < 0.6 else next) < 0.9 else 0.0
	Anim.hand(p, L, Vector3(0.05, 0.25, 0.108 + hit * 0.003), CHEST, 0.45)
	p[J.ITEM_L] = Vector3(-0.08, 0.85, 0.08 + hit * 0.04)
	Anim.hand(p, R, Vector3(-0.075, 0.31, 0.15).lerp(Vector3(0.015 - rim * 0.012, 0.318 - rim * 0.04, 0.175), hit), CHEST, 0.4)
	p[J.HND_R] = Vector3(-0.4 + hit * 0.6, 0, 0)
	return hit

static func _kompang(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _uni(r, t, 1.6) * TAU
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.012, -0.004 - absf(s) * 0.004, 0)
	p[J.HIPR] = Vector3(0, 0, s * 0.045)
	p[J.CHEST] = Vector3(0, 0.1, -s * 0.07)
	_toes(p)
	var hit := _komp_hands(p, r, t)
	p[J.HEAD] = Vector3(hit * 0.05, -0.1 + sin(t * 0.7) * 0.2, s * 0.08)
	_sing_along(p, t)

static func _kompang_walk(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_same_foot(r, k)
	var a := _tread_n(p, r, 1.0, 0.045, 0.024, 0.58)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.009, -0.005 - 0.004 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0.02, -cos(a) * 0.07, s * 0.035)
	p[J.CHEST] = Vector3(0, 0.08 + cos(a) * 0.05, -s * 0.05)
	var hit := _komp_hands(p, r, t)
	p[J.HEAD] = Vector3(hit * 0.04, -0.08, s * 0.05)
	_sing_along(p, t)

## Mouth of somebody singing a verse, resting between the lines.
static func _sing_along(p: PackedVector3Array, t: float) -> void:
	var o := absf(sin(t * 3.9)) * smoothstep(-0.5, -0.1, sin(t * 0.98))
	p[J.EXPR].x = 2.0 if o > 0.2 else 1.0
	p[J.FACE].y = o * 0.7

## Seated behind the big rebana, both hands: two deep strokes, a run of light ones, a flourish.
## The dalang, cross-legged behind the screen: a puppet held up in each hand, one swept forward to speak and
## then the other, the whole body rocking to the drum; now and then both are shaken as they fight.
static func _dalang(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 12.0) * 12.0
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	if Engine.get_process_frames() - WayangShow.cue_frame < 30:   # at the stage: his hands are where the puppets are (WayangShow)
		var cl := WayangShow.cue_l
		var cr := WayangShow.cue_r
		p[J.CHEST] += Vector3(-0.08 + 0.02 * sin(t * 2.6), 0.5 * WayangShow.cue_turn, 0.0)
		p[J.HEAD] += Vector3(-0.14, -0.3 * WayangShow.cue_turn, 0.03 * sin(t * 2.6))
		Anim.hand(p, L, cl if cl != Vector3.ZERO else Vector3(0.13, 0.14, 0.15), CHEST, 0.4)
		Anim.hand(p, R, cr if cr != Vector3.ZERO else Vector3(-0.13, 0.14, 0.15), CHEST, 0.4)
		return
	var turn := sin(u * TAU / 6.0)                  # who is speaking: left, then right
	var fight := Anim.hill(u, 8.6, 9.2, 10.8, 11.4)
	var shake := sin(t * 17.0) * fight
	p[J.CHEST] += Vector3(-0.08 + 0.03 * sin(t * 2.6), 0.16 * turn, 0.03 * shake)
	p[J.HEAD] += Vector3(-0.16 + 0.05 * sin(t * 5.2), -0.1 * turn, 0.05 * sin(t * 2.6))
	var yl := 0.4 + 0.03 * maxf(turn, 0.0) + 0.02 * shake
	var yr := 0.4 + 0.03 * maxf(-turn, 0.0) - 0.02 * shake
	Anim.hand(p, L, Vector3(0.1 - 0.05 * fight, yl, 0.2 + 0.05 * maxf(turn, 0.0) + 0.02 * sin(t * 5.2)), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.1 + 0.05 * fight, yr, 0.2 + 0.05 * maxf(-turn, 0.0) - 0.02 * sin(t * 5.2)), CHEST, 0.4)

static func _rebana_sit(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 3.2) * 8.0
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	var y0 := maxf(0.0, p[J.HIPS].y + 0.083)
	p[J.PROP_P] = Vector3(0, y0, 0.205)
	p[J.PROP_R] = Vector3(-0.22, 0, 0)
	var up_l := 0.0
	var up_r := 0.0
	if u < 4.0:
		up_r = absf(sin(u * PI * 0.5 + PI * 0.5))
		up_l = absf(sin(u * PI * 0.5))
	elif u < 6.5:
		up_r = absf(sin(u * PI)) * 0.4
		up_l = absf(cos(u * PI)) * 0.4
	else:
		up_r = Anim.hill(u, 6.5, 7.2, 7.4, 8.0) * 1.3
		up_l = up_r
	Anim.hand(p, L, Vector3(0.042, y0 + 0.132, 0.19).lerp(Vector3(0.12, y0 + 0.25, 0.15), up_l), ROOT, 0.4)
	Anim.hand(p, R, Vector3(-0.042, y0 + 0.132, 0.19).lerp(Vector3(-0.12, y0 + 0.25, 0.15), up_r), ROOT, 0.4)
	p[J.HND_L] = Vector3(0.5 - up_l * 0.8, 0, 0)
	p[J.HND_R] = Vector3(0.5 - up_r * 0.8, 0, 0)
	p[J.CHEST] += Vector3(0.18 - (up_l + up_r) * 0.07, (up_l - up_r) * 0.08, sin(u * PI * 0.25) * 0.05)
	p[J.HEAD] = Vector3(-0.1 + absf(sin(u * PI * 0.5)) * 0.05, sin(t * 0.6) * 0.3, sin(u * PI * 0.25) * 0.09)
	_sing_along(p, t + 1.0)

## The transverse flute: long breaths, dancing fingers, the body following the tune. Standing or on any seat.
static func _flute(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a * 2.0)
	p[J.HIPS] = Vector3(s * 0.01, -0.004, 0)
	p[J.HIPR] = Vector3(0, 0, s * 0.04)
	p[J.CHEST] = Vector3(-0.02 + sin(a) * 0.05, -0.12 + sin(a) * 0.06, -s * 0.06)
	p[J.HEAD] = Vector3(0.04 - sin(a) * 0.09, 0.1, -0.08 + s * 0.05)
	_toes(p)
	var f := sin(t * 11.0) * smoothstep(-0.3, 0.2, sin(t * 2.3)) * 0.003
	var g := sin(t * 8.3 + 1.0) * smoothstep(-0.3, 0.2, sin(t * 1.9 + 2.0)) * 0.003
	Anim.hand(p, R, Vector3(-0.122, 0.368 + g, 0.166), HEAD, 0.5)
	p[J.ITEM_R] = Vector3(0, 0, -1.6)
	Anim.hand(p, L, Vector3(-0.048, 0.362 + f, 0.186), HEAD, 0.45)
	p[J.HND_L] = Vector3(-0.3, 0, 0)
	p[J.EXPR].x = 3.0
	p[J.FACE] = Vector3(0.45 + 0.5 * smoothstep(0.1, 0.8, sin(a - 0.6)), 0.0, 0.3)

## The two-stringed fiddle on the thigh: long bow strokes, the left hand sliding and trembling on the neck.
static func _erhu(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	_sit(p, r, Anim.STOOL)
	_face_front(p)
	var u := r.ph * 6.0
	var n := int(u)
	var q := u - n
	var quick := n == 3 or n == 4      # two long strokes to a phrase, then short ones
	var w := cos(PI * (n + q)) if not quick else cos(PI * (n + q) * 3.0) * 0.5 + (0.5 if n == 3 else -0.5) * cos(PI * q)
	var x := -0.075 + w * 0.072
	p[J.CHEST] += Vector3(0.06 + sin(a) * 0.04, -x * 0.6 - 0.04, sin(a * 2.0) * 0.04)
	var slide := smoothstep(-0.4, 0.4, sin(a * 2.0)) * 0.035
	Anim.hand(p, L, Vector3(0.062, 0.31, 0.12), CHEST, 0.45)
	p[J.ITEM_L] = Vector3(0, 0, 0)
	p[J.TGT_L].y += sin(t * 26.0) * 0.0015 - slide * 0.12
	Anim.hand(p, R, Vector3(x, 0.196, 0.164), CHEST, 0.45)
	p[J.ITEM_R] = Vector3(0, 0, -PI * 0.5)
	p[J.HND_R] = Vector3(0, 0, w * 0.3)
	p[J.HEAD] = Vector3(0.08 + sin(a) * 0.05, 0.12, 0.1 + sin(a * 2.0) * 0.07)
	p[J.FACE] = Vector3(0.5 + 0.5 * smoothstep(0.0, 0.7, sin(a + 0.5)), 0, 0.3)
	p[J.EXPR] = Vector3(0, 0, 0.35)

## The boat lute across the lap: a thumb dancing on the strings, the other hand gliding along the neck.
static func _sape(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	p[J.CHEST] += Vector3(0.1 + sin(a) * 0.03, 0.04, sin(a * 2.0) * 0.05)
	var at := Vector3(0.01, 0.205 + p[J.HIPS].y, 0.12)
	var turn := Vector3(-0.32, 0.12, 0.3)
	var qt := Quaternion.from_euler(turn)
	p[J.PROP_P] = at
	p[J.PROP_R] = turn
	var pluck := absf(sin(t * 9.5)) * smoothstep(-0.7, -0.3, sin(t * 1.6))
	Anim.hand(p, R, at + qt * Vector3(-0.1, 0.008 - pluck * 0.016, 0.034 + pluck * 0.004), ROOT, 0.55)
	p[J.HND_R] = Vector3(0.5 + pluck * 0.3, 0, 0)
	var g := 0.5 + 0.5 * sin(a * 2.0 + sin(a * 4.0) * 0.6)
	Anim.hand(p, L, at + qt * Vector3(0.09 + g * 0.075, -0.004 + sin(t * 9.5) * 0.002, 0.012), ROOT, 0.35)
	p[J.HEAD] = Vector3(0.08, 0.16 - g * 0.1, sin(a * 2.0) * 0.08)
	p[J.FACE] = Vector3(0.35 + 0.5 * smoothstep(0.3, 0.9, sin(a)), 0, 0.2)
	p[J.EXPR].x = 1.0

## Singing pantun by turns: a hand on the heart for the longing, held out open for the listener, a shy tilt at the end.
static func _sing(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.6
	AnimsCore._stand(p, t * 1.3)
	var heart := Anim.hill(c, 0.4, 1.2, 8.2, 9.0)
	var out := Anim.hill(c, 1.6, 2.8, 4.0, 5.0)
	var high := Anim.hill(c, 5.0, 6.0, 7.2, 8.2)
	var shy := Anim.hill(c, 8.0, 8.4, 9.0, 9.5)
	Anim.hand(p, R, Vector3(-0.02, 0.195, 0.116).lerp(Vector3(0.018, 0.255, 0.1), heart), CHEST, 0.45)
	Anim.hand(p, L, Vector3(0.022, 0.19, 0.108).lerp(Vector3(0.17, 0.275, 0.14), out).lerp(Vector3(0.19, 0.39, 0.09), high), CHEST, 0.3)
	p[J.HND_L] = Vector3(-0.3, 0, 0.9) * maxf(out, high)
	p[J.CHEST] += Vector3(-0.04 - high * 0.08, out * 0.18 - high * 0.05, 0)
	p[J.HEAD] = Vector3(-0.05 - high * 0.1 + shy * 0.16, out * 0.22, 0.08 * out - 0.06 * high + shy * 0.16)
	var o := (0.45 + 0.55 * absf(sin(t * 2.7))) * (Anim.hill(c, 1.0, 1.3, 4.2, 4.5) + Anim.hill(c, 5.0, 5.3, 7.9, 8.2))
	p[J.EXPR].x = (3.0 if sin(t * 1.35) > 0.2 else 2.0) if o > 0.2 else 1.0
	p[J.FACE] = Vector3(0.25 + 0.75 * maxf(high * smoothstep(0.2, 0.6, sin(t * 1.35)), shy), o, 0.5 * o)

# ---------- ceremony and remembrance ----------

## A slow, even walk in procession with a long staff held upright in both hands (parasol; set the item "panji" for a pennant).
static func _procession(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	_same_foot(r, k)
	var a := _tread(p, r, 0.05, 0.022, 0.6)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.008, -0.004 - 0.003 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0, -cos(a) * 0.06, s * 0.03)
	p[J.CHEST] = Vector3(-0.03, cos(a) * 0.05, -s * 0.04)
	p[J.HEAD] = Vector3(-0.02, 0, 0)
	Anim.hand(p, R, Vector3(-0.05, 0.215, 0.13), CHEST, 0.35)
	Anim.hand(p, L, Vector3(-0.04, 0.282, 0.135), CHEST, 0.35)
	p[J.ITEM_R] = Vector3(0.05 + sin(a * 2.0 - 0.8) * 0.012, 0, -s * 0.03 - 0.04)

const BIER_X := 0.288     # bearers stand this far from the bier's middle line ...
const BIER_Z := 0.56      # ... and this far before and behind its centre

## One bearer of the bier, the pole on the right shoulder: a slow walk in step, head bowed, a hand steadying the pole.
## Everyone faces +z of the bier. Front left (+BIER_X, +BIER_Z) plays bier_lead, which brings the bier itself;
## rear left (+BIER_X, -BIER_Z) bier_carry; front and rear right (-BIER_X, +-BIER_Z) bier_carry_l.
static func _bier_carry(p: PackedVector3Array, r: Anim.Rig, _t: float, k: float) -> void:
	_same_foot(r, k)
	var a := _tread(p, r, 0.042, 0.018, 0.64)
	var s := sin(a)
	p[J.HIPS] = Vector3(s * 0.006, -0.009 - 0.0025 * cos(a * 2.0), 0)
	p[J.HIPR] = Vector3(0.03, -cos(a) * 0.05, s * 0.02)
	p[J.CHEST] = Vector3(0.05, cos(a) * 0.04, 0.05 - s * 0.02)
	p[J.HEAD] = Vector3(0.12, 0.05, -0.12)
	Anim.hand(p, R, Vector3(-0.12, 0.35, 0.1), CHEST, 0.2)
	Anim.arm(p, L, 0.05 - cos(a) * 0.12, 0.14, 0.1, 0.25)
	p[J.FACE].x = 0.5

static func _bier_carry_l(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_bier_carry(p, r, t, k)      # the same foot forward, only the upper body mirrored
	var fl := p[J.FOOT_L]
	var ll := p[J.LEG_L]
	var fr := p[J.FOOT_R]
	var lr := p[J.LEG_R]
	var hy := p[J.HIPR].y
	Anim.mirror(p)
	p[J.HIPR].y = hy
	p[J.FOOT_L] = fl
	p[J.LEG_L] = ll
	p[J.FOOT_R] = fr
	p[J.LEG_R] = lr

static func _bier_lead(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	_bier_carry(p, r, t, k)
	p[J.PROP_P] = Vector3(-BIER_X, 0.338 - 0.0025 * cos(r.ph * TAU * 2.0), -BIER_Z)
	p[J.PROP_R] = Vector3(0, 0, sin(r.ph * TAU) * 0.012)

## Caring for a grave, crouched beside it: leaves swept away by hand, water poured along it, petals scattered, a quiet moment.
static func _grave_tend(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 15.0
	Anim.seat(p, Anim.KNEEL if r.skirt else Anim.SQUAT)
	p[J.HIPR].x = 0.12
	p[J.PROP2_S] = Vector3.ONE * TINY
	var rest_l := Vector3(0.075, 0.12, 0.1)
	if c < 5.0:      # sweeping, stroke after stroke
		var q := fposmod(c, 1.0)
		var on := Anim.hill(c, 0.1, 0.6, 4.5, 5.0)
		var st := smoothstep(0.15, 0.65, q) - smoothstep(0.65, 1.0, q)
		var gone := clampf((floorf(c) + smoothstep(0.2, 0.65, q)) / 5.0, 0.0, 1.0)
		r.show("prop", "leaves")
		r.show("r", "")
		r.show("l", "")
		p[J.PROP_P] = Vector3(0.05 - gone * 0.26, 0, 0.235 - gone * 0.03)
		p[J.PROP_S] = Vector3.ONE * minf(1.0, 0.2 + c * 1.6)
		p[J.PROP_R] = Vector3(0, gone * 1.6, 0)
		var lift := Anim.bump(q, 0.65, 1.0) * 0.045
		Anim.hand(p, R, Vector3(-0.08, 0.13, 0.12).lerp(Vector3(0.07 - st * 0.2 - gone * 0.03, 0.035 + lift, 0.215), on), ROOT, 0.35)
		p[J.HND_R] = Vector3(0.4, 0, 0.5)
		Anim.hand(p, L, rest_l, ROOT, 0.4)
		p[J.CHEST] = Vector3(0.44, (0.5 - st) * 0.35 * on, 0)
		p[J.HEAD] = Vector3(-0.12, (0.5 - st) * -0.2 * on, 0)
	elif c < 9.6:    # pouring from the jug
		var q := c - 5.0
		var pour := Anim.hill(q, 0.9, 1.4, 3.5, 4.0)
		var on := Anim.hill(q, 0.2, 0.9, 3.9, 4.5)
		var x := -0.09 + 0.15 * smoothstep(1.2, 3.6, q)
		r.show("prop", "")
		r.show("r", "kendi")
		var h := Vector3(-0.09, 0.15, 0.12).lerp(Vector3(x, 0.225, 0.17), on)
		Anim.hand(p, R, h, ROOT, 0.35)
		p[J.ITEM_R] = Vector3(pour * 1.15, 0, 0)
		Anim.hand(p, L, rest_l.lerp(h + Vector3(0.035, -0.06, 0.02), on), ROOT, 0.4)
		p[J.CHEST] = Vector3(0.3, -x * 1.4 * on, 0)
		p[J.HEAD] = Vector3(-0.04, x * 0.8 * on, 0.05)
		if pour > 0.75:      # from the spout to the ground
			var sp := h + Quaternion(Vector3.RIGHT, pour * 1.15) * Vector3(0, -0.018, 0.082)
			p[J.PROP2_P] = sp
			p[J.PROP2_S] = Vector3(1.0 + sin(t * 30.0) * 0.12, maxf(sp.y - 0.02, 0.01), 1.0)
	elif c < 13.2:   # petals, three small handfuls
		var q := (c - 9.6) / 1.2
		var n := int(q)
		q -= n
		var take := Anim.hill(q, 0.0, 0.25, 0.3, 0.5)
		var cast := Anim.hill(q, 0.42, 0.62, 0.72, 1.0)
		var x := (n - 1) * 0.07
		var h := Vector3(-0.05, 0.19, 0.14).lerp(Vector3(0.055, 0.185, 0.145), take).lerp(Vector3(x - 0.02, 0.17, 0.215), cast)
		r.show("l", "petal_basket")
		r.show("r", "petals" if q > 0.27 and q < 0.62 else "")
		r.show("prop", "petals")
		Anim.hand(p, L, Vector3(0.085, 0.145, 0.12), ROOT, 0.4)
		Anim.hand(p, R, h, ROOT, 0.35)
		p[J.HND_R] = Vector3(0.5 - cast * 0.6, 0, 0)
		p[J.CHEST] = Vector3(0.26 + cast * 0.12, take * 0.1 - x * cast, 0)
		p[J.HEAD] = Vector3(-0.02, x * cast, 0)
		var fall := clampf((q - 0.62) / 0.36, 0.0, 1.0)      # drifting down
		p[J.PROP_P] = Vector3(x - 0.02 + sin(fall * 5.0) * 0.008, 0.17 - fall * 0.15, 0.225)
		p[J.PROP_R] = Vector3(0, fall * 3.0, 0)
		p[J.PROP_S] = Vector3(1.0 + fall * 1.8, 1.0, 1.0 + fall * 1.8) if fall > 0.0 else Vector3.ONE * TINY
	else:            # a hand laid on the earth
		var on := Anim.hill(c, 13.2, 13.8, 14.4, 15.0)
		r.show("r", "")
		r.show("l", "")
		r.show("prop", "")
		Anim.hand(p, R, Vector3(-0.08, 0.13, 0.12).lerp(Vector3(-0.02, 0.05, 0.205), on), ROOT, 0.35)
		p[J.HND_R] = Vector3(0.7 * on, 0, 0)
		Anim.hand(p, L, rest_l, ROOT, 0.4)
		p[J.CHEST].x = 0.3 + on * 0.14
		p[J.HEAD].x = 0.04 + on * 0.14
		p[J.FACE].x = 0.3 + on * 0.7
	p[J.CHEST].x += sin(t * 1.7) * 0.01

## At the graveside, each in the custom of their own people: seated with open palms (Malay), standing with joss sticks and
## three bows (Chinese), kneeling with palms together (Indian), or standing with folded hands and bowed head.
static func _grave_pray(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var c := r.ph * 9.0
	match r.way:
		1:
			_doa(p, r, t, k)
			var up := p[J.CHEST].x
			p[J.HIPS] = Vector3.ZERO
			p[J.HIPR] = Vector3.ZERO
			p[J.CHEST] = Vector3.ZERO
			_sit(p, r, Anim.CROSSED)
			_face_front(p)
			p[J.CHEST].x += up + 0.08
			p[J.EXPR].x = 0.0 if p[J.EXPR].x == 1.0 else p[J.EXPR].x
		2:
			r.show("r", "joss")
			var b := (c - 1.6) / 1.5
			var bow := pow(sin((b - floorf(b)) * PI), 1.4) if b > 0.0 and b < 3.0 else 0.0
			var hold := Anim.hill(c, 0.4, 1.4, 6.2, 7.2)
			_toes(p, 0.15, 0.06)
			var at := Vector3(-0.008, 0.25, 0.128).lerp(Vector3(-0.008, 0.38, 0.19), hold)
			Anim.hand(p, R, at, HEAD if hold > 0.5 else CHEST, 0.6)
			Anim.hand(p, L, at + Vector3(0.022, -0.013, 0.002), HEAD if hold > 0.5 else CHEST, 0.6)
			p[J.ITEM_R] = Vector3(-0.15, 0, 0)
			_bow(p, bow * 0.8 + 0.05)
			p[J.HEAD].x = 0.14 + bow * 0.1
			p[J.FACE].x = 0.5 + 0.5 * hold
		3:
			Anim.seat(p, Anim.KNEEL)
			var bow := Anim.hill(c, 3.0, 4.2, 5.4, 6.8)
			_palms(p, 1.0, 0.272 + bow * 0.05, 0.13 + bow * 0.015)
			p[J.CHEST].x = 0.05 + bow * 0.3
			p[J.HIPR].x = bow * 0.12
			p[J.HEAD].x = 0.14 + bow * 0.16
			p[J.FACE].x = 0.6 + 0.4 * bow
		_:
			AnimsCore._stand(p, t * 0.4)
			p[J.HIPR].z *= 0.3
			p[J.CHEST].z *= 0.3
			var heart := Anim.hill(c, 3.5, 4.4, 6.6, 7.6)
			Anim.hand(p, R, Vector3(-0.012, 0.19, 0.116).lerp(Vector3(0.016, 0.25, 0.1), heart), CHEST, 0.4)
			Anim.hand(p, L, Vector3(0.02, 0.184, 0.108), CHEST, 0.35)
			p[J.CHEST].x = 0.1 + heart * 0.05
			p[J.HEAD].x = 0.24 + heart * 0.06
			p[J.FACE].x = 0.55 + heart * 0.45
	p[J.CHEST].x += sin(t * 1.6) * 0.012

## Qingming: a sheet of joss paper raised to the brow, let fall into the fire; a step back from the heat, the eyes following
## the smoke upwards.
static func _paper_burn(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.0
	var brow := Anim.hill(c, 0.7, 1.3, 1.7, 2.2)
	var give := Anim.hill(c, 1.9, 2.6, 2.9, 3.4)
	var fall := clampf((c - 2.75) / 0.55, 0.0, 1.0)
	var flare := Anim.hill(c, 3.15, 3.5, 4.2, 5.4)
	var back := Anim.hill(c, 3.3, 3.8, 5.6, 6.5)
	var fire := Vector3(0, 0.13, 0.3)
	_toes(p, 0.2, 0.08)
	p[J.HIPS] = Vector3(0, -0.004 - give * 0.02, give * 0.012 - back * 0.045)
	p[J.FOOT_L] = Vector3(0, (Anim.bump(c, 3.3, 3.65) + Anim.bump(c, 5.6, 6.0)) * 0.02, -back * 0.045)
	p[J.FOOT_R] = Vector3(-0.004, (Anim.bump(c, 3.5, 3.85) + Anim.bump(c, 5.9, 6.4)) * 0.02, -back * 0.05)
	Anim.hand(p, L, Vector3(0.062, 0.225, 0.12), CHEST, 0.4)
	var h := Vector3(0.03, 0.262, 0.145).lerp(Vector3(-0.012, 0.4, 0.185), brow)
	Anim.hand(p, R, h, CHEST, 0.4)
	if give > 0.0:
		p[J.TGT_R] = h.lerp(Vector3(-0.03, 0.23, 0.235), give)
	if back > 0.0:   # the sleeve before the face
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.07, 0.36, 0.17), back * (1.0 - smoothstep(4.4, 5.2, c) * 0.9))
	var hand_at := p[J.TGT_R] + Vector3(0, 0.012, 0.03)
	p[J.CHEST] = Vector3(0.08 + give * 0.3 - back * 0.1, 0, 0)
	p[J.HIPR].x = give * 0.12
	p[J.HEAD] = Vector3(0.12 + brow * 0.06 - smoothstep(4.4, 5.4, c) * (1.0 - smoothstep(6.2, 7.0, c)) * 0.42, back * 0.12, 0)
	# the sheet in the hand, then drifting into the flames and gone
	p[J.PROP2_P] = hand_at.lerp(fire, fall * fall) + Vector3(sin(fall * 6.0) * 0.012, 0, 0)
	p[J.PROP2_R] = Vector3(0.7 + fall * 2.0 - brow * 0.8, fall * 1.5, 0)
	p[J.PROP2_S] = Vector3.ONE * maxf((1.0 - smoothstep(0.75, 1.0, fall)) * smoothstep(0.1, 0.5, c), TINY)
	p[J.PROP_P] = Vector3(0, 0, 0.3)
	var fl := sin(t * 11.0) * 0.05 + sin(t * 17.0) * 0.04
	p[J.PROP_S] = Vector3(1, 1.0 + flare * 0.4 + fl * 0.6, 1)
	p[J.FACE] = Vector3(maxf(0.35, brow), 0, 0.2)
	p[J.EXPR] = Vector3(0, 0, 0.5)

# ---------- the crowd ----------

## Enjoying a show: clapping in time, craning on tiptoe, nudging a neighbour and pointing, laughing behind a hand, a cheer.
static func _watch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var n := int(t / 4.0)
	var c := t - n * 4.0
	var e := Anim.hill(c, 0.15, 0.6, 3.3, 3.85)
	var sway := sin(t * 2.4)
	p[J.HEAD] = Vector3(-0.05 + absf(sway) * 0.03, 0, sway * 0.06)
	Anim.hand(p, R, Vector3(-0.012, 0.2, 0.114), CHEST, 0.35)
	Anim.hand(p, L, Vector3(0.02, 0.195, 0.106), CHEST, 0.35)
	match int(r.rnd(n + 20) * 6.0):
		0, 1:   # clapping along
			var b := absf(sin(c * PI * 1.6))
			var w := Vector3(0.018 + b * 0.075, 0.29 + b * 0.012, 0.145)
			p[J.TGT_L] = p[J.TGT_L].lerp(w, e)
			p[J.TGT_R] = Vector3(-p[J.TGT_L].x, p[J.TGT_L].y, p[J.TGT_L].z)
			p[J.HIPS].y -= (1.0 - b) * 0.007 * e
			p[J.EXPR].x = 5.0 if e > 0.4 else 1.0
			p[J.FACE].y = 0.4
		2:      # up on the toes, trying to see
			var side := sin(c * 2.0) * e
			p[J.HIPS] += Vector3(side * 0.02, e * 0.014, 0)
			p[J.FOOT_L].y = e * 0.014
			p[J.FOOT_R].y = e * 0.014
			p[J.LEG_L].x = e * 0.65
			p[J.LEG_R].x = e * 0.65
			p[J.CHEST].z += -side * 0.18
			p[J.HEAD] += Vector3(-0.1 * e, side * 0.15, side * 0.12)
			p[J.EXPR].x = 3.0 if e > 0.5 else 1.0
			p[J.FACE] = Vector3(0, 0.3, e)
		3:      # look at that!
			var jab := (Anim.bump(c, 0.9, 1.3) + Anim.bump(c, 1.4, 1.8)) * 0.02
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.1, 0.335, 0.205 + jab), Anim.hill(c, 0.3, 0.7, 2.2, 2.7))
			var tell := Anim.hill(c, 1.9, 2.3, 3.3, 3.8)
			var to := 1.0 if r.seed % 2 == 0 else -1.0
			p[J.HEAD] += Vector3(0, to * 0.75 * tell, to * -0.06 * tell)
			p[J.CHEST].y += to * 0.15 * tell
			Anim.talk(p, t)
		4:      # laughing behind a hand
			var sh := absf(sin(t * 11.0)) * e
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.012, 0.345, 0.172), e)
			p[J.CHEST].x += 0.08 * e + sh * 0.04
			p[J.HEAD].x += 0.08 * e
			p[J.EXPR] = Vector3(5, 1, 0)
			p[J.FACE] = Vector3(e, 0.5 + sh * 0.4, 0.5)
		_:      # a cheer with one arm, bouncing
			var b := absf(sin(c * PI * 1.6)) * e
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.18, 0.44 + b * 0.02, 0.05), e)
			p[J.HIPS].y += b * 0.016
			p[J.FOOT_L].y = b * 0.014
			p[J.FOOT_R].y = b * 0.014
			p[J.LEG_L].x = b * 0.5
			p[J.LEG_R].x = b * 0.5
			p[J.EXPR].x = 5.0
			p[J.FACE] = Vector3(0, 0.3 + e * 0.6, e)

## Under the fireworks: heads back, following one up; there!; hands over the ears at the bang; a jump for joy; hugging oneself.
static func _fireworks_watch(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsCore._stand(p, t)
	var n := int(t / 3.0)
	var c := t - n * 3.0
	var way := r.rnd(n + 60) - 0.5
	var g := int(r.rnd(n + 61) * 5.0)
	if r.age == 0 and g == 4:      # children do not stand still
		g = 2
	elif r.age == 2 and g == 2:
		g = 4
	var rise := smoothstep(0.0, 0.9, c)
	var burst := Anim.hill(c, 0.9, 1.05, 1.5, 2.5)
	p[J.CHEST].x = -0.08 - rise * 0.08
	p[J.HEAD] = Vector3(-0.2 - rise * 0.24, way * 0.8, way * 0.12)
	Anim.hand(p, L, Vector3(0.026, 0.225, 0.115), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.018, 0.218, 0.118), CHEST, 0.4)
	p[J.EXPR].x = 3.0 if burst > 0.3 else 5.0
	p[J.FACE] = Vector3(0, 0.3 + burst * 0.7, 0.4 + burst * 0.6)
	match g:
		0, 1:   # an arm shoots up to point, the other on a neighbour's arm
			var e := Anim.hill(c, 0.5, 0.95, 2.1, 2.7)
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.17 + way * 0.08, 0.455, 0.11), e)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.19, 0.24, 0.07), e)
			p[J.CHEST].y = way * 0.3 * e
			p[J.HIPS].y += burst * 0.006
		2:      # jumping and clapping
			var e := Anim.hill(c, 0.9, 1.1, 2.4, 2.8)
			var b := absf(sin((c - 0.95) * PI * 1.9)) * e
			p[J.HIPS].y += b * 0.06 - e * 0.008
			p[J.FOOT_L].y = b * 0.055
			p[J.FOOT_R].y = b * 0.055
			p[J.LEG_L].x = b * 0.7
			p[J.LEG_R].x = b * 0.7
			var w := Vector3(0.02 + b * 0.09, 0.33 + b * 0.05, 0.145)
			p[J.TGT_L] = p[J.TGT_L].lerp(w, e)
			p[J.TGT_R] = Vector3(-p[J.TGT_L].x, p[J.TGT_L].y, p[J.TGT_L].z)
			p[J.EXPR].x = 5.0
		3:      # that was loud
			var e := Anim.hill(c, 0.92, 1.12, 1.9, 2.5)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.158, 0.4, 0.03), e)
			p[J.TGT_R] = Vector3(-p[J.TGT_L].x, p[J.TGT_L].y, p[J.TGT_L].z)
			p[J.IK_L] = Vector3(1, HEAD if e > 0.5 else CHEST, 0.6)
			p[J.IK_R] = p[J.IK_L]
			p[J.HIPS].y -= e * 0.016
			p[J.CHEST].x += e * 0.14
			p[J.HEAD].x += e * 0.1
			p[J.FACE] = Vector3(e * (1.0 - smoothstep(1.4, 1.7, c)), 0.7, 0.9)
			p[J.EXPR].x = 5.0
		_:      # hands clasped under the chin
			var e := Anim.hill(c, 0.5, 1.0, 2.2, 2.8)
			p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.016, 0.315, 0.145), e)
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.01, 0.308, 0.148), e)
			p[J.HIPS].x += sin(t * 2.0) * 0.006
			p[J.EXPR].x = 3.0 if burst > 0.5 else 1.0

# ---------- games and play ----------

static func _squat(p: PackedVector3Array, w: float) -> void:
	p[J.HIPS] = Vector3(0, -0.066, -0.03) * w
	p[J.FOOT_L] = Vector3(0.018, 0, 0.012) * w
	p[J.FOOT_R] = Vector3(-0.018, 0, 0.012) * w
	p[J.LEG_L] = Vector3(0, 0.35, 0.65) * w
	p[J.LEG_R] = Vector3(0, 0.35, 0.65) * w

## Flying the moon kite: it rides high in front, swaying; tugs on the line, letting out from the reel, a step or two back.
static func _kite(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.0
	var a := r.ph * TAU
	var tug := Anim.bump(c, 0.8, 1.4) + Anim.bump(c, 1.6, 2.2) + Anim.bump(c, 6.6, 7.4)
	var out := Anim.hill(c, 3.0, 3.6, 5.2, 5.8)
	var back := Anim.hill(c, 6.2, 7.2, 8.0, 9.0)
	var x := sin(a) * 0.32 + sin(a * 2.0 + 1.0) * 0.1
	var sky := Vector3(x, 1.5 + sin(a * 2.0) * 0.1 + tug * 0.07 - out * 0.06, 1.75 + out * 0.1)
	_toes(p, 0.2, 0.12)
	p[J.HIPS] = Vector3(x * 0.03, -0.006 - tug * 0.008, -back * 0.06 - tug * 0.008)
	p[J.FOOT_R] = Vector3(-0.006, (Anim.bump(c, 6.2, 6.6) + Anim.bump(c, 8.5, 9.0)) * 0.025, -back * 0.085)
	p[J.FOOT_L] = Vector3(0.004, (Anim.bump(c, 6.6, 7.1) + Anim.bump(c, 8.0, 8.5)) * 0.025, 0.012 - back * 0.045)
	p[J.CHEST] = Vector3(-0.08 - tug * 0.1, x * 0.35, 0)
	p[J.HEAD] = Vector3(-0.32 + tug * 0.04, x * 0.7, x * 0.12)
	var h := Vector3(-0.05 + x * 0.05, 0.35, 0.18).lerp(Vector3(-0.09, 0.3, 0.1), tug)
	h.y += out * 0.02 * sin(t * 7.0)
	Anim.hand(p, R, h, ROOT, 0.4)
	Anim.hand(p, L, Vector3(0.05, 0.225, 0.13), ROOT, 0.45)
	p[J.ITEM_L] = Vector3(out * t * 9.0, 0.2, 0)
	p[J.PROP_P] = sky
	p[J.PROP_R] = Vector3(0.05 + tug * 0.12, PI + x * 0.5, -x * 0.5 + sin(t * 2.1) * 0.05)
	p[J.PROP_S] = Vector3.ONE * 0.8
	_line_to(p, J.PROP2_P, h + Vector3(0, 0.004, 0.014), sky + Vector3(0, -0.02, -0.03))
	p[J.EXPR].x = 5.0 if tug > 0.2 or out > 0.4 else 1.0
	p[J.FACE] = Vector3(0, 0.2 + tug * 0.5, 0.3 + tug * 0.4)

## The kite flown by the player's own thumb (PlayWau), which draws kite, line and tail itself: the figure holds the line and
## looks after it. The cue: y how high the kite is (0..1), z how hard it pulls (0..1).
static func _kite_led(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var up := r.cue.y
	var tug := r.cue.z
	var b := sin(t * 1.4)
	_toes(p, 0.2, 0.12)
	p[J.HIPS] = Vector3(b * 0.004, -0.006 - tug * 0.008, -tug * 0.014)
	p[J.FOOT_R] = Vector3(-0.006, 0, -0.02 - tug * 0.02)
	p[J.FOOT_L] = Vector3(0.004, 0, 0.012)
	p[J.CHEST] = Vector3(-0.07 - up * 0.08 - tug * 0.08, b * 0.04, 0)
	p[J.HEAD] = Vector3(-0.2 - up * 0.2 + tug * 0.04, b * 0.06, 0)
	var h := Vector3(-0.05, 0.34 + up * 0.03, 0.18).lerp(Vector3(-0.09, 0.3, 0.1), tug)
	Anim.hand(p, R, h, ROOT, 0.4)
	Anim.hand(p, L, Vector3(0.05, 0.225, 0.13), ROOT, 0.45)
	p[J.ITEM_L] = Vector3(0, 0.2, 0)
	p[J.EXPR].x = 5.0 if tug > 0.6 else 1.0
	p[J.FACE] = Vector3(0, 0.2 + tug * 0.4, 0.3 + tug * 0.3)

## Gasing: the cord wound tight, an overarm throw, down on the heels to watch it hum, then scooped up on a wooden paddle.
static func _gasing(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 11.0
	var wind := Anim.hill(c, 0.0, 0.4, 2.8, 3.1)
	var up := Anim.hill(c, 2.9, 3.6, 3.75, 4.0)
	var thrown := Anim.hill(c, 3.78, 4.02, 4.4, 5.0)
	var low := Anim.hill(c, 4.6, 5.3, 8.8, 9.5)
	var scoop := Anim.hill(c, 7.7, 8.3, 8.6, 9.5)
	var admire := Anim.hill(c, 8.7, 9.5, 10.3, 10.9)
	_toes(p, 0.25, 0.15)
	if low > 0.0:
		_squat(p, low)
	else:
		p[J.HIPS] = Vector3(0, -0.008 - thrown * 0.02, thrown * 0.02 - up * 0.015)
		p[J.FOOT_L] = Vector3(0.005, Anim.bump(c, 3.65, 3.95) * 0.03, 0.05 * Anim.hill(c, 3.65, 3.95, 4.3, 4.6))
	p[J.CHEST] = Vector3(0.12 * wind - up * 0.2 + thrown * 0.4 + low * 0.24 + scoop * 0.12, -up * 0.5 + thrown * 0.3, 0)
	p[J.HEAD] = Vector3(0.14 * wind - thrown * 0.1 - low * 0.05 + admire * 0.05, up * 0.35 - thrown * 0.2, 0)
	var held := Vector3(0.03, 0.225, 0.155)
	var wa := t * 9.0
	var h := Vector3(-0.09, 0.2, 0.12).lerp(held + Vector3(-0.045 + cos(wa) * 0.02, 0.035 + sin(wa) * 0.012, 0.02 + sin(wa) * 0.03), wind)
	h = h.lerp(Vector3(-0.13, 0.46, -0.03), up).lerp(Vector3(-0.08, 0.17, 0.2), thrown)
	h = h.lerp(Vector3(-0.09, 0.135, 0.12), low).lerp(Vector3(-0.055, 0.07, 0.185), scoop).lerp(Vector3(-0.07, 0.235, 0.15), admire)
	Anim.hand(p, R, h, ROOT, 0.35)
	var lh := held + Vector3(0.028, 0.0, -0.012)
	lh = lh.lerp(Vector3(0.17, 0.27, 0.06), maxf(up, thrown)).lerp(Vector3(0.09, 0.135, 0.12), low)
	Anim.hand(p, L, lh, ROOT, 0.35)
	var land := Vector3(-0.055, 0.0, 0.325)
	var top := held
	var spin := 0.0
	var tilt := 0.0
	if c < 3.0:
		tilt = 0.25
	elif c < 3.86:
		top = held.lerp(h + Vector3(0.0, 0.0, 0.02), smoothstep(3.0, 3.35, c))
	elif c < 4.3:    # out of the hand and down
		var u := (c - 3.86) / 0.44
		top = Vector3(-0.1, 0.4, 0.12).lerp(land, u)
		top.y = 0.4 * (1.0 - u * u)
		spin = t * 24.0
	elif c < 8.6:
		top = land + Vector3(sin(t * 1.3) * 0.02, 0, cos(t * 1.7) * 0.014) * (1.0 - smoothstep(7.0, 8.0, c))
		spin = t * 24.0
		tilt = 0.05 + 0.06 * smoothstep(6.0, 8.6, c)
	elif c < 10.6:   # riding on the paddle
		top = h + Vector3(0, 0.0, 0.07)
		spin = t * 24.0
		tilt = 0.07
	else:
		top = (h + Vector3(0, 0.0, 0.07)).lerp(held, smoothstep(10.6, 10.95, c))
	p[J.PROP_P] = top
	p[J.PROP_R] = Vector3(tilt * cos(t * 6.0) if spin != 0.0 else tilt, spin, tilt * sin(t * 6.0) if spin != 0.0 else 0.0)
	if c > 7.6 and c < 10.8:
		r.show("r", "paddle")
		p[J.ITEM_R] = Vector3(PI * 0.5, 0, 0)
	else:
		r.show("r", "")
	if c < 3.86:
		_line_to(p, J.PROP2_P, h + Vector3(0, 0, 0.01), top + Vector3(0, 0.03, 0))
	elif c < 4.7:
		_line_to(p, J.PROP2_P, h + Vector3(0, 0, 0.01), h + Vector3(-0.02, -0.12, 0.12 - (c - 3.86) * 0.13))
	else:
		p[J.PROP2_S] = Vector3.ONE * TINY
	if c > 4.0 and c < 5.4 or admire > 0.4:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0, 0.7, 0.8)
	elif low > 0.5:
		p[J.FACE] = Vector3(0, 0, 0.35)
		p[J.EXPR].x = 1.0
		p[J.HEAD].z = sin(t * 1.4) * 0.1

const CONGKAK_D := 0.6      # in the players' own scale: 0.372 for children

## Congkak, two players over one board, CONGKAK_D apart: six seconds to a turn, shells dropped hollow by hollow; the other
## watches chin in hand. "congkak" brings the board; "congkak_b" is half a cycle behind on the same clock.
static func _congkak(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_congkak_play(p, r, t, _uni(r, t, 12.0) * 12.0)
	p[J.PROP_P] = Vector3(0, 0, CONGKAK_D * 0.5)

static func _congkak_b(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_congkak_play(p, r, t, _uni(r, t, 12.0, -6.0) * 12.0)

static func _congkak_play(p: PackedVector3Array, r: Anim.Rig, t: float, c: float) -> void:
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	var rest := Vector3(-0.07, 0.085, 0.1)
	if c < 6.0:
		var on := Anim.hill(c, 0.05, 0.6, 4.6, 5.0)
		var u := clampf((c - 1.2) / 0.5, 0.0, 6.0)
		var n := floorf(u)
		var q := smoothstep(0.35, 1.0, u - n)
		var x := -0.16 + (n + q) * 0.056 if u > 0.0 else -0.16
		var hop := Anim.bump(u - n, 0.35, 1.0) * 0.022 if u > 0.0 and u < 6.0 else 0.0
		var dip := Anim.bump(c, 0.6, 1.2) * 0.02
		Anim.hand(p, R, rest.lerp(Vector3(x, 0.135 + hop - dip, 0.25), on), ROOT, 0.35)
		p[J.HND_R] = Vector3(0.6 * on, 0, 0)
		r.show("r", "seeds" if c > 0.95 and c < 4.3 else "")
		var win := Anim.hill(c, 4.8, 5.1, 5.5, 5.95)
		if win > 0.0:
			p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.13, 0.29 + sin(t * 14.0) * 0.012, 0.09), win)
		Anim.hand(p, L, Vector3(0.075, 0.085, 0.1), ROOT, 0.4)
		p[J.CHEST] += Vector3(0.3 * on + 0.03, -x * 0.9 * on, 0)
		p[J.HEAD] = Vector3(0.02 - win * 0.12, x * 0.8 * on, 0)
		p[J.EXPR].x = 5.0 if win > 0.3 else 0.0
		p[J.FACE] = Vector3(0, win * 0.8, 0.2 + win * 0.6)
	else:
		var e := Anim.hill(c, 6.1, 6.8, 10.4, 10.9)
		var oh := Anim.hill(c, 10.6, 10.9, 11.4, 11.9)      # not again!
		r.show("r", "")
		p[J.CHEST] += Vector3(0.1 * e + 0.04 - oh * 0.1, 0, -0.05 * e)
		Anim.hand(p, R, rest.lerp(Vector3(-0.03, 0.2, 0.135), e), ROOT, 0.45)
		if e > 0.5:
			Anim.hand(p, R, Vector3(-0.035, 0.318, 0.135), HEAD, 0.5)
		Anim.hand(p, L, Vector3(0.075, 0.085, 0.1).lerp(Vector3(0.13, 0.17, 0.12), oh), ROOT, 0.4)
		p[J.HEAD] = Vector3(0.1 * e, (0.18 - (c - 7.2) * 0.1) * e + sin(t * 9.0) * 0.16 * oh, -0.1 * e)
		if oh > 0.3:
			p[J.EXPR].x = 3.0
			p[J.FACE] = Vector3(0, 0.6, 0.8)
		else:
			p[J.EXPR].x = 0.0
			p[J.FACE] = Vector3(0, 0, 0.15)

const SEPAK_D := 1.1

## Which part of the body plays the ball at the n-th touch: 0 instep, 1 knee, 2 head.
static func _touch(n: int) -> int:
	var h := fposmod(sin(n * 12.9898) * 437.585, 1.0)
	return 0 if h < 0.6 else (1 if h < 0.8 else 2)

static func _touch_at(kind: int, side: float) -> Vector3:
	return Vector3(side * 0.03, 0.185, 0.1) if kind == 0 else (Vector3(side * 0.047, 0.225, 0.085) if kind == 1 else Vector3(0, 0.655, 0.035))

## q = seconds since the touch (negative before it).
static func _play_ball(p: PackedVector3Array, kind: int, side: int, q: float) -> void:
	var w := Anim.hill(q, -0.34, -0.03, 0.05, 0.36)
	var s := 1.0 if side == L else -1.0
	var ft := J.FOOT_L if side == L else J.FOOT_R
	var lg := J.LEG_L if side == L else J.LEG_R
	match kind:
		0:
			p[ft] = p[ft].lerp(Vector3(-s * 0.012, 0.098, 0.075), w)
			p[lg] = p[lg].lerp(Vector3(-0.1, 0.9, 1.0), w)
			p[J.HIPS] += Vector3(-s * 0.018, -0.004, -0.006) * w
			p[J.CHEST] += Vector3(-0.05, s * 0.1, s * 0.12) * w
		1:
			p[ft] = p[ft].lerp(Vector3(0, 0.082, 0.045), w)
			p[lg] = p[lg].lerp(Vector3(0.4, 0.05, 0.0), w)
			p[J.HIPS] += Vector3(-s * 0.016, 0, -0.008) * w
			p[J.CHEST].x -= 0.08 * w
		_:
			var dip := Anim.bump(q, -0.42, 0.0)
			var pop := Anim.bump(q, -0.06, 0.3)
			p[J.HIPS].y += pop * 0.02 - dip * 0.03
			p[J.LEG_L] += Vector3(0.3 * pop, 0.1, 0.4 * dip)
			p[J.LEG_R] += Vector3(0.3 * pop, 0.1, 0.4 * dip)
			p[J.CHEST].x += pop * 0.08 - dip * 0.08
	var o := w if kind < 2 else w * 0.6
	p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.18, 0.31, 0.06), o)
	p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.18, 0.31, 0.06), o)

static func _ready_stance(p: PackedVector3Array, t: float) -> void:
	var s := sin(t * 7.0)
	p[J.HIPS] = Vector3(s * 0.006, -0.012 - absf(s) * 0.004, 0)
	p[J.CHEST] = Vector3(0.08, 0, -s * 0.03)
	p[J.FOOT_L] = Vector3(0.012, maxf(0.0, -s) * 0.009, 0)
	p[J.FOOT_R] = Vector3(-0.012, maxf(0.0, s) * 0.009, 0)
	p[J.LEG_L] = Vector3(0, 0.25, 0.3)
	p[J.LEG_R] = Vector3(0, 0.25, 0.3)
	Anim.hand(p, BOTH, Vector3(0.135, 0.23, 0.09), CHEST, 0.45)

## The ball between two touches, u from 0 to 1.
static func _flight(a: Vector3, b: Vector3, u: float, high: float) -> Vector3:
	var v := a.lerp(b, u)
	v.y += 4.0 * high * u * (1.0 - u)
	return v

## Sepak raga in pairs, SEPAK_D apart, a touch every second: instep, knee or head, the ball never held.
static func _sepak(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_sepak_play(p, t / r.tempo, 0, r.age == 0)

static func _sepak_b(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_sepak_play(p, t / r.tempo, 1, r.age == 0)

static func _sepak_play(p: PackedVector3Array, c: float, me: int, child: bool) -> void:
	_ready_stance(p, c)
	var n := int(floorf(c))
	var q := c - n
	var mine := posmod(n, 2) == me      # the touch at the start of this second was mine
	var from := _touch_at(_touch(n), -1.0)
	var to := _touch_at(_touch(n + 1), -1.0)
	if child:
		from.y *= 1.0 if from.y < 0.5 else 1.05
		to.y *= 1.0 if to.y < 0.5 else 1.05
	if mine:
		to = Vector3(-to.x, to.y, SEPAK_D - to.z)
		_play_ball(p, _touch(n), R, q)
	else:
		from = Vector3(-from.x, from.y, SEPAK_D - from.z)
		_play_ball(p, _touch(n + 1), R, q - 1.0)
	var ball := _flight(from, to, q, 0.42)
	_eye(p, ball)
	if me == 0:
		p[J.PROP_P] = ball
		p[J.PROP_R] = Vector3(c * 5.0, 0, c * 2.0)
	p[J.EXPR].x = 5.0 if mine and q < 0.6 else 1.0
	p[J.FACE] = Vector3(0, 0.4, 0.5)

## The head follows something in ROOT space.
static func _eye(p: PackedVector3Array, at: Vector3) -> void:
	var z := maxf(at.z, 0.12)
	p[J.HEAD] += Vector3(clampf(-atan2(at.y - 0.42, z) * 0.45, -0.4, 0.35), clampf(atan2(at.x, z), -0.5, 0.5), 0)

const _SOLO := [0, 0, 1, 1, 0, 2]

## Keeping the rattan ball up alone: foot, foot, knee, knee, foot, head.
static func _sepak_solo(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_ready_stance(p, t)
	var c := r.ph * 6.0
	var n := int(c) % 6
	var q := c - floorf(c)
	var m := (n + 1) % 6
	var sa := -1.0 if n % 2 == 0 else 1.0
	var sb := -1.0 if m % 2 == 0 else 1.0
	if q < 0.5:
		_play_ball(p, _SOLO[n], R if n % 2 == 0 else L, q * 0.8)
	else:
		_play_ball(p, _SOLO[m], R if m % 2 == 0 else L, (q - 1.0) * 0.8)
	var ball := _flight(_touch_at(_SOLO[n], sa), _touch_at(_SOLO[m], sb), q, 0.2)
	ball.z += sin(q * PI) * 0.09      # clear of the face on its way up
	_eye(p, ball)
	p[J.PROP_P] = ball
	p[J.PROP_R] = Vector3(t * 4.0, 0, t * 2.0)
	p[J.EXPR].x = 5.0 if n == 5 else 0.0
	p[J.FACE] = Vector3(0, 0.4, 0.4)

## Batu seremban: one pebble thrown up, one snatched from the ground before it falls; then all the rest; then the handful
## tossed and caught on the back of the hand.
static func _batu(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	var n := int(c / 1.6)
	var q := c - n * 1.6
	_sit(p, r, Anim.CROSSED)
	_face_front(p)
	var hold := Vector3(-0.035, 0.165, 0.15)
	var pile := Vector3(-0.02, 0.0, 0.225)
	var fly := clampf((q - 0.25) / 0.8, 0.0, 1.0)
	var up := 4.0 * fly * (1.0 - fly)
	var h := hold + Vector3(0, -Anim.bump(q, 0.0, 0.2) * 0.02 + Anim.hill(q, 0.15, 0.27, 0.3, 0.42) * 0.045, 0)
	var stone := Vector3(-0.03, 0.022, 0.02)
	if n != 2:
		h = h.lerp(pile + Vector3(0.0, 0.035, 0.0), Anim.hill(q, 0.38, 0.62, 0.68, 0.95))
		p[J.PROP2_P] = h.lerp(hold, 1.0 if fly > 0.0 and fly < 1.0 else 0.0) + Vector3(0, 0.022 + up * 0.24, 0.018)
		p[J.PROP_P] = pile
		if n == 0:
			r.show("prop", "stones_4" if q < 0.65 else "stones_3")
		elif n == 1:
			r.show("prop", "stones_3" if q < 0.65 else "")
		else:
			r.show("prop", "" if q < 0.65 else "stones_4")
	else:          # the lot into the air
		r.show("prop", "stones_3" if fly > 0.0 else "")
		p[J.PROP_P] = hold + Vector3(0, 0.022 + up * 0.17, 0.018)
		p[J.PROP_S] = Vector3(0.45 + up * 0.35, 1, 0.45 + up * 0.35)
		p[J.PROP_R] = Vector3(0, fly * 3.0, 0)
		p[J.PROP2_P] = hold + Vector3(0, 0.03 + up * 0.21, 0.018)
	Anim.hand(p, R, h, ROOT, 0.35)
	var palm_up := 1.0 - Anim.hill(q, 0.36, 0.5, 0.75, 0.95)
	if n == 2:
		palm_up = 1.0 - Anim.hill(q, 0.4, 0.6, 1.3, 1.6)
	Anim.palm(p, R, Vector3(0, 0, 0))
	p[J.HND_R] = Vector3(-0.5 * palm_up + 0.5 * (1.0 - palm_up), 0, 0)
	Anim.hand(p, L, Vector3(0.075, 0.085, 0.1), ROOT, 0.4)
	p[J.CHEST] += Vector3(0.16 + Anim.hill(q, 0.35, 0.62, 0.68, 1.0) * (0.14 if n != 2 else 0.0), 0.08, 0)
	p[J.HEAD] = Vector3(0.12 - up * 0.34, -0.08, 0)
	var glad := n == 2 and q > 1.05
	p[J.EXPR].x = 5.0 if glad else 0.0
	p[J.FACE] = Vector3(0, 0.6 if glad else 0.0, 0.3 + up * 0.4)

## Marbles, down on the heels: one eye shut, a flick, the click, a cheer; gathering them for another go.
static func _marbles(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	Anim.seat(p, Anim.KNEEL if r.skirt else Anim.SQUAT)
	var aim := Anim.hill(c, 0.1, 0.7, 2.0, 2.5)
	var yay := Anim.hill(c, 2.6, 2.9, 3.7, 4.2)
	var gather := Anim.hill(c, 4.2, 4.8, 5.4, 5.9)
	var from := Vector3(-0.03, 0.0, 0.225)
	var pack := Vector3(0.0, 0.0, 0.46)
	var u := clampf((c - 1.8) / 0.55, 0.0, 1.0)
	var spread := smoothstep(2.35, 2.9, c) * (1.0 - smoothstep(4.7, 5.4, c))
	var home := smoothstep(4.7, 5.4, c)
	p[J.PROP_P] = from.lerp(pack + Vector3(-0.012, 0, -0.03), 1.0 - (1.0 - u) * (1.0 - u)) + Vector3(-0.05 * spread, 0, -0.03 * spread)
	if home > 0.0:
		p[J.PROP_P] = (pack + Vector3(-0.062, 0, -0.06)).lerp(from, home)
	p[J.PROP_R] = Vector3(u * 14.0, 0, 0)
	p[J.PROP2_P] = pack
	p[J.PROP2_S] = Vector3(1.0 + spread * 1.1, 1, 1.0 + spread * 0.9)
	p[J.PROP2_R] = Vector3(0, spread * 0.5, 0)
	Anim.hand(p, R, Vector3(-0.085, 0.125, 0.12).lerp(from + Vector3(-0.005, 0.022, -0.028 + Anim.bump(c, 1.74, 2.0) * 0.016), aim), ROOT, 0.45)
	Anim.hand(p, L, Vector3(0.085, 0.125, 0.12).lerp(Vector3(0.05, 0.03, 0.17), aim), ROOT, 0.45)
	p[J.HND_R] = Vector3(0.4 * aim - Anim.bump(c, 1.74, 2.1) * 0.8, 0, 0)
	if yay > 0.0:
		var b := absf(sin(c * 9.0)) * 0.02
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.17, 0.37 + b, 0.05), yay)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.17, 0.37 + b, 0.05), yay)
		p[J.HIPS].y += b * 0.4 * yay
	if gather > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.055, 0.035, 0.245), gather)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.055, 0.035, 0.245), gather)
	p[J.CHEST] = Vector3(0.24 + aim * 0.2 - yay * 0.26 + gather * 0.24, 0, 0)
	p[J.HEAD] = Vector3(-0.12 * aim - yay * 0.15, 0, -0.14 * aim)
	p[J.EXPR] = Vector3(5 if yay > 0.3 else 0, 0, 0)
	p[J.FACE] = Vector3(0.25 * aim, 0.8 * yay, 0.8 * yay)

## Tag: flat out, arms flung wide, a look back over the shoulder, laughing all the way.
static func _tag(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := _tread(p, r, 0.09 if not r.skirt else 0.07, 0.055, 0.42)
	var s := sin(a)
	var back := smoothstep(0.35, 0.8, sin(t * 1.5 + r.rnd(3) * 6.0))
	var to := 1.0 if r.seed % 2 == 0 else -1.0
	p[J.HIPS] = Vector3(s * 0.006, 0.004 + absf(cos(a)) * 0.02, 0)
	p[J.HIPR] = Vector3(0.1, -cos(a) * 0.14, s * 0.03)
	p[J.CHEST] = Vector3(0.12 - back * 0.12, cos(a) * 0.16 + to * back * 0.35, -s * 0.05)
	p[J.HEAD] = Vector3(-0.14, to * back * 0.8, s * 0.06)
	var fly := smoothstep(-0.2, 0.6, sin(t * 0.9 + r.rnd(4) * 6.0))
	Anim.hand(p, L, Vector3(0.135, 0.24, 0.05 - cos(a) * 0.09).lerp(Vector3(0.18, 0.36 + s * 0.02, -0.03), fly), CHEST, 0.35)
	Anim.hand(p, R, Vector3(-0.135, 0.24, 0.05 + cos(a) * 0.09).lerp(Vector3(-0.18, 0.36 - s * 0.02, -0.03), fly), CHEST, 0.35)
	p[J.EXPR].x = 5.0
	p[J.FACE] = Vector3(0, 0.7 + s * 0.2, 0.7)

## Hide and seek: hands over the eyes, counting; a turn on the spot; a hand to the brow, left, right... there you are!
static func _hide_count(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 11.0
	AnimsCore._stand(p, t)
	var hide := Anim.hill(c, 0.2, 0.7, 5.0, 5.5)
	var turn := smoothstep(5.4, 6.1, c) * PI + smoothstep(10.2, 10.9, c) * PI
	var seek := Anim.hill(c, 6.0, 6.5, 8.4, 8.8)
	var there := Anim.hill(c, 8.7, 9.0, 9.9, 10.3)
	var step := absf(sin(c * 9.0)) * (Anim.hill(c, 5.4, 5.5, 6.0, 6.1) + Anim.hill(c, 10.2, 10.3, 10.8, 10.9))
	p[J.FOOT_L].y = step * 0.018
	p[J.FOOT_R].y = (1.0 - step) * 0.018 * smoothstep(0.0, 0.1, step)
	var peek := Anim.hill(c, 3.1, 3.3, 3.8, 4.0)      # just a little look
	Anim.hand(p, L, Vector3(0.09, 0.2, 0.09), CHEST, 0.35)
	Anim.hand(p, R, Vector3(-0.09, 0.2, 0.09), CHEST, 0.35)
	if hide > 0.0:
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.048 + peek * 0.035, 0.405, 0.176), hide)
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.048, 0.405, 0.176), hide)
		p[J.IK_L] = Vector3(1, HEAD if hide > 0.5 else CHEST, 0.6)
		p[J.IK_R] = p[J.IK_L]
	if seek > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.07, 0.445, 0.155), seek)
		p[J.IK_R] = Vector3(1, HEAD if seek > 0.5 else CHEST, 0.5)
	if there > 0.0:
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.08, 0.34, 0.215), there)
		p[J.HIPS].y += absf(sin(c * 10.0)) * there * 0.014
	p[J.CHEST].x = 0.12 * hide + 0.08 * seek
	p[J.HEAD] = Vector3(0.12 * hide + absf(sin(c * PI)) * 0.06 * hide, sin((c - 6.4) * 3.0) * 0.6 * seek, 0)
	p[J.HIPS].x += sin(c * PI) * 0.007 * hide
	if hide > 0.4:
		p[J.EXPR].x = 2.0 if fposmod(c, 1.0) < 0.5 else 1.0
		p[J.FACE] = Vector3(1.0 - peek, 0.6 if fposmod(c, 1.0) < 0.5 else 0.0, 0)
	elif there > 0.3:
		p[J.EXPR].x = 5.0
		p[J.FACE] = Vector3(0, 0.9, 0.9)
	else:
		p[J.EXPR].x = 1.0
	_spin(p, turn)

## Skipping: one light hop to each turn of the rope, wrists circling at the hips.
static func _skip_rope(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := r.ph
	var jump := Anim.bump(u, 0.26, 0.74)
	var land := Anim.bump(u, 0.72, 1.0) + Anim.bump(u, 0.05, 0.28) * 0.8
	var f := (u - 0.5) * TAU
	p[J.HIPS] = Vector3(0, jump * 0.055 - land * 0.012, 0)
	p[J.FOOT_L] = Vector3(-0.008, jump * 0.05, 0)
	p[J.FOOT_R] = Vector3(0.008, jump * 0.05, 0)
	p[J.LEG_L] = Vector3(jump * 0.7, 0.05, land * 0.2)
	p[J.LEG_R] = Vector3(jump * 0.7, 0.05, land * 0.2)
	p[J.CHEST] = Vector3(0.05 + land * 0.04, 0, 0)
	p[J.HEAD] = Vector3(-0.03 + land * 0.05, 0, sin(t * 2.0) * 0.05)
	var h := Vector3(0.17, 0.205 + jump * 0.02 - cos(f) * 0.008, 0.05 + sin(f) * -0.01)
	Anim.hand(p, BOTH, h, ROOT, 0.15)
	p[J.PROP_P] = Vector3(0, h.y, h.z)
	p[J.PROP_R] = Vector3(f, 0, 0)
	p[J.PROP_S] = Vector3(1, lerpf(h.y - 0.006, 0.47, 0.5 - 0.5 * cos(f)), 1)
	p[J.EXPR].x = 5.0
	p[J.FACE] = Vector3(0, 0.3 + jump * 0.4, 0.5)

## The village cat: a feather on a string swung to and fro, the cat turning and pouncing after it; then a long stroke.
static func _cat_play(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.0
	if r.sit < 0:
		Anim.seat(p, Anim.KNEEL if r.skirt else Anim.SQUAT)
	else:
		_sit(p, r, r.sit)
	var play := Anim.hill(c, 0.0, 0.5, 5.0, 5.6)
	var pat := Anim.hill(c, 5.5, 6.2, 8.4, 9.0)
	var x := sin(c * 2.5) * play
	var hop := absf(sin(c * 2.5 + 0.9)) * play
	var cat := Vector3(sin(c * 2.5 - 0.5) * 0.05 * play, maxf(0.0, hop - 0.55) * 0.09, 0.27)
	p[J.PROP_P] = cat
	# the cat model looks towards the player; it rears up at the feather and arches under the hand
	var st := sin(c * 4.0)
	p[J.PROP_R] = Vector3(hop * 0.22 * play + 0.06 * pat * st, x * -0.5 + pat * 0.5, sin(c * 2.5 - 0.3) * -0.12 * play)
	p[J.PROP_S] = Vector3(1, 1.0 + 0.05 * pat * st + hop * 0.06, 1)
	p[J.CHEST] = Vector3(0.24 + pat * 0.16, x * -0.15, 0)
	Anim.hand(p, R, Vector3(-0.1, 0.13, 0.11).lerp(Vector3(-0.03 + x * 0.07, 0.235, 0.115), play), ROOT, 0.35)
	p[J.ITEM_R] = Vector3(1.2, x * 0.25, 0)
	if pat > 0.45:
		r.show("r", "")
	Anim.hand(p, L, Vector3(0.08, 0.125, 0.12).lerp(cat + Vector3(0.012, 0.142 - 0.016 * st, 0.0 + st * 0.032), pat), ROOT, 0.35)
	p[J.HND_L] = Vector3(0.5 * pat, 0, 0)
	p[J.HEAD] = Vector3(0.02 + pat * 0.06, x * 0.25, 0.12 * pat + x * 0.05)
	p[J.EXPR].x = 5.0 if play > 0.5 and hop > 0.6 else 1.0
	p[J.FACE] = Vector3(pat * 0.35, 0.5 * hop, 0.4)

## Children dancing to somebody else's drum: a twist, a jump with a spin, clapping from side to side.
static func _dance_free(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var u := _uni(r, t, 6.4, _late(r, 0.4)) * 16.0      # beats of 0.4 s
	var a := u * PI
	var s := sin(a)
	var b := absf(s)
	_toes(p, 0.25, 0.2)
	if u < 8.0:      # twisting, one arm up and then the other
		var x := sin(a * 0.5)
		p[J.HIPS] = Vector3(x * 0.022, -0.016 + b * 0.012, 0)
		p[J.HIPR] = Vector3(0, x * 0.3, x * 0.1)
		p[J.CHEST] = Vector3(0, -x * 0.5, -x * 0.16)
		p[J.HEAD] = Vector3(-0.04, x * 0.15, x * 0.2)
		p[J.FOOT_L] = Vector3(0.012, maxf(0.0, -x) * 0.022, 0)
		p[J.FOOT_R] = Vector3(-0.012, maxf(0.0, x) * 0.022, 0)
		Anim.hand(p, L, Vector3(0.165, 0.32 + x * 0.11, 0.08), CHEST, 0.3)
		Anim.hand(p, R, Vector3(-0.165, 0.32 - x * 0.11, 0.08), CHEST, 0.3)
	elif u < 12.0:   # hops round in a ring, arms up
		var j := absf(sin(a))
		p[J.HIPS] = Vector3(0, j * 0.045 - 0.012, 0)
		p[J.FOOT_L] = Vector3(0.008, j * 0.042, 0)
		p[J.FOOT_R] = Vector3(-0.008, j * 0.042, 0)
		p[J.LEG_L].x = j * 0.6
		p[J.LEG_R].x = j * 0.6
		p[J.CHEST].x = -0.05
		p[J.HEAD] = Vector3(-0.1, 0, s * 0.1)
		Anim.hand(p, BOTH, Vector3(0.17, 0.425 + j * 0.02, 0.03), CHEST, 0.2)
		_spin(p, smoothstep(8.0, 12.0, u) * TAU)
	else:            # clap to this side, clap to that
		var x := signf(sin((u - 12.0) * PI * 0.5 + 0.001)) * minf(1.0, absf(sin((u - 12.0) * PI * 0.5)) * 2.0)
		var clap := 1.0 - b
		p[J.HIPS] = Vector3(x * 0.026, -0.014 + b * 0.01, 0)
		p[J.HIPR] = Vector3(0, x * 0.15, x * 0.08)
		p[J.CHEST] = Vector3(0, x * 0.3, -x * 0.1)
		p[J.HEAD] = Vector3(-0.03, x * 0.1, x * 0.18)
		p[J.FOOT_L] = Vector3(0.012, maxf(0.0, -x) * 0.02, 0)
		p[J.FOOT_R] = Vector3(-0.012, maxf(0.0, x) * 0.02, 0)
		Anim.hand(p, BOTH, Vector3(0.016 + (1.0 - clap) * 0.08, 0.31, 0.14), CHEST, 0.35)
	p[J.EXPR].x = 5.0
	p[J.FACE] = Vector3(0, 0.5 + b * 0.3, 0.6)
