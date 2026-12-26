class_name Chars
extends RefCounted
## Chibi villagers and animals: a body mesh plus separately pivoted limbs, animated by code.

const SKIN := [Color(0.82, 0.6, 0.44), Color(0.74, 0.52, 0.36), Color(0.9, 0.72, 0.56)]
const HAIR := Color(0.12, 0.1, 0.1)

static var _cache := {}

# kind -> costume
const COSTUMES := {
	"petani": {"top": ["d9cba3", "c9b78a", "e3d6b4"], "bottom": ["7a5a3c", "5f6a4a", "6a4e3a"], "hat": "terendak", "item": "hoe", "skirt": false},
	"petani_f": {"top": ["d98a7a", "7fb0a0", "e0b868"], "bottom": ["7a3c4a", "3c5a7a", "6a4a2a"], "hat": "selendang", "item": "basket", "skirt": true},
	"nelayan": {"top": ["6f93a8", "8aa0a0", "5c7f96"], "bottom": ["4a4238", "3c4650", "5a4a3a"], "hat": "semutar", "item": "rod", "skirt": false},
	"pemburu": {"top": ["4f6a3e", "5a5a3a", "3f5f4a"], "bottom": ["4a3a2a", "3f3a30", "4a4030"], "hat": "band", "item": "spear", "skirt": false},
	"pendekar": {"top": ["7a1f24", "1f2a44", "20423c"], "bottom": ["7a1f24", "1f2a44", "20423c"], "hat": "tanjak", "item": "keris", "skirt": false, "samping": true},
	"baba": {"top": ["2f4f8a", "3a6a5a", "5a3a6a"], "bottom": ["2f4f8a", "3a6a5a", "5a3a6a"], "hat": "cap", "item": "", "skirt": true, "robe": true},
	"nyonya": {"top": ["e88aa8", "58b8b0", "f0c060"], "bottom": ["8a2a3a", "2a4a7a", "4a6a2a"], "hat": "bun", "item": "", "skirt": true, "kebaya": true},
	"lanun": {"top": ["3a3038", "4a2a2a", "2a3a3a"], "bottom": ["222226", "2a2420", "1f2428"], "hat": "bandana", "item": "parang", "skirt": false},
	"ming": {"top": ["9a3a2a", "3a6a4a", "8a6a2a"], "bottom": ["9a3a2a", "3a6a4a", "8a6a2a"], "hat": "cap", "item": "", "skirt": true, "robe": true},
	# heroes
	"awang": {"top": ["1a1a22"], "bottom": ["1a1a22"], "hat": "tanjak", "item": "keris", "skirt": false, "samping": true, "gold": true, "scale": 1.12},
	"timah": {"top": ["3f8f7a"], "bottom": ["7a2f3a"], "hat": "terendak", "item": "basket", "skirt": true, "scale": 1.05},
	"jaafar": {"top": ["6a4a2a"], "bottom": ["3a3026"], "hat": "band", "item": "spear", "skirt": false, "pelt": true, "scale": 1.1},
	"laksamana": {"top": ["1f3f8a"], "bottom": ["1f3f8a"], "hat": "tanjak", "item": "keris", "skirt": false, "samping": true, "gold": true, "scale": 1.16},
	"nakhoda": {"top": ["2a6a5a"], "bottom": ["2a6a5a"], "hat": "cap", "item": "", "skirt": true, "robe": true, "gold": true, "scale": 1.1},
}

static func _meshes(kind: String, variant: int) -> Dictionary:
	var key := "%s:%d" % [kind, variant]
	if _cache.has(key):
		return _cache[key]
	var cs: Dictionary = COSTUMES[kind]
	var tops: Array = cs["top"]
	var bots: Array = cs["bottom"]
	var top := MB.C(tops[variant % tops.size()])
	var bot := MB.C(bots[variant % bots.size()])
	var skin: Color = SKIN[(variant + kind.length()) % 3]
	var gold := Color(0.93, 0.76, 0.2)
	var b := MB.new()
	# --- body ---
	var robe: bool = cs.get("robe", false)
	var skirt: bool = cs.get("skirt", false)
	if robe:
		b.cyl(0.08, 0.115, 0.27, 0, 0.04, 0, top, MB.CLOTH, 9)
		b.box(0.012, 0.22, 0.012, 0.0, 0.08, 0.1, gold if cs.get("gold", false) else top.lightened(0.3))
	else:
		b.cyl(0.074, 0.092, 0.19, 0, 0.13, 0, top, MB.COL, 9)
		if skirt:
			b.cyl(0.092, 0.108, 0.14, 0, 0.035, 0, bot, MB.CLOTH, 9)
		else:
			b.cyl(0.09, 0.085, 0.07, 0, 0.1, 0, bot, MB.COL, 9)
	if cs.get("samping", false):
		b.cyl(0.097, 0.104, 0.085, 0, 0.1, 0, gold.darkened(0.12) if cs.get("gold", false) else Color(0.75, 0.6, 0.25), MB.CLOTH, 9)
		b.cyl(0.096, 0.096, 0.028, 0, 0.19, 0, Color(0.9, 0.85, 0.7), MB.COL, 9)
		b.box(0.02, 0.09, 0.02, 0.04, 0.17, 0.09, Color(0.4, 0.26, 0.14), MB.WOOD, Vector3(0, 0, 0.6))
	if cs.get("kebaya", false):
		b.box(0.03, 0.17, 0.012, 0, 0.14, 0.085, top.lightened(0.35))
		b.sph(0.014, 0, 0.26, 0.09, gold, MB.GOLD, Vector3.ONE, 4, 3)
	if cs.get("pelt", false):
		b.box(0.17, 0.2, 0.02, 0, 0.12, -0.09, Color(0.85, 0.5, 0.15), MB.CLOTH)
		for k in 3:
			b.box(0.15, 0.015, 0.022, 0, 0.16 + k * 0.05, -0.092, Color(0.15, 0.1, 0.08))
	if kind == "lanun":
		b.cyl(0.076, 0.094, 0.19, 0, 0.13, 0, skin, MB.COL, 9)
		for s: float in [-1.0, 1.0]:
			b.box(0.05, 0.18, 0.16, s * 0.06, 0.13, 0, top)
	# neck + head
	b.sph(0.145, 0, 0.455, 0, skin, MB.COL, Vector3(1, 0.96, 1), 12, 8, 0.0, 0, 0.12)
	for s: float in [-1.0, 1.0]:
		b.sph(0.021, s * 0.055, 0.45, 0.128, Color(0.1, 0.08, 0.08), MB.COL, Vector3(0.9, 1.25, 0.5), 6, 4, 0.0, 0, 0.0)
		b.sph(0.022, s * 0.088, 0.415, 0.112, Color(0.95, 0.55, 0.5), MB.COL, Vector3(1, 0.6, 0.4), 5, 3, 0.0, 0, 0.0)
	b.box(0.03, 0.008, 0.01, 0, 0.405, 0.14, Color(0.55, 0.25, 0.22))
	# hair
	var hat: String = cs["hat"]
	if hat != "selendang":
		b.sph(0.152, 0, 0.475, -0.018, HAIR, MB.COL, Vector3(1, 0.92, 1), 10, 6, 0.0, 0, 0.1)
	match hat:
		"terendak":
			b.cyl(0.0, 0.215, 0.1, 0, 0.555, 0, Color(0.85, 0.74, 0.46), MB.WEAVE, 12)
			b.cyl(0.215, 0.215, 0.01, 0, 0.55, 0, Color(0.7, 0.6, 0.36), MB.WEAVE, 12)
		"selendang":
			var sc := top.lightened(0.45)
			b.sph(0.16, 0, 0.47, -0.02, sc, MB.CLOTH, Vector3(1.02, 0.98, 1.0), 10, 6, 0.0, 0, 0.1)
			b.box(0.2, 0.2, 0.03, 0, 0.2, -0.1, sc, MB.CLOTH, Vector3(-0.12, 0, 0))
			b.sph(0.05, 0, 0.5, 0.11, HAIR, MB.COL, Vector3(1.8, 0.7, 0.6), 6, 4)
		"semutar":
			b.cyl(0.13, 0.15, 0.06, 0, 0.535, 0, Color(0.85, 0.82, 0.74), MB.CLOTH, 9)
			b.sph(0.035, 0.06, 0.55, -0.13, Color(0.85, 0.82, 0.74), MB.CLOTH, Vector3.ONE, 5, 3)
		"band":
			b.cyl(0.151, 0.153, 0.03, 0, 0.5, -0.015, Color(0.7, 0.2, 0.15), MB.CLOTH, 10)
			b.sph(0.045, 0, 0.62, -0.03, HAIR, MB.COL, Vector3.ONE, 6, 4)
		"tanjak":
			var tc := gold.darkened(0.1) if cs.get("gold", false) else top.lightened(0.12)
			b.cyl(0.148, 0.156, 0.07, 0, 0.525, -0.012, tc, MB.CLOTH, 10)
			b.cyl(0.0, 0.075, 0.17, 0.05, 0.57, 0.03, tc, MB.CLOTH, 6, Vector3(0.15, 0, -0.5))
			b.box(0.16, 0.012, 0.012, 0, 0.545, 0.14, gold, MB.GOLD)
		"cap":
			b.cyl(0.11, 0.135, 0.085, 0, 0.555, -0.01, Color(0.1, 0.1, 0.12), MB.COL, 10)
			b.sph(0.02, 0, 0.65, -0.01, Color(0.75, 0.15, 0.12), MB.COL, Vector3.ONE, 5, 3)
		"bun":
			b.sph(0.065, 0, 0.6, -0.07, HAIR, MB.COL, Vector3.ONE, 7, 5)
			b.cyl(0.006, 0.006, 0.14, 0, 0.6, -0.07, gold, MB.GOLD, 4, Vector3(0, 0, 1.2))
			b.sph(0.03, 0.09, 0.56, 0.02, Color(0.95, 0.3, 0.35), MB.COL, Vector3.ONE, 5, 3)
		"bandana":
			b.sph(0.156, 0, 0.485, -0.012, Color(0.75, 0.16, 0.14), MB.CLOTH, Vector3(1, 0.86, 1), 10, 6, 0.0, 0, 0.1)
			b.box(0.03, 0.1, 0.02, 0.07, 0.42, -0.15, Color(0.75, 0.16, 0.14), MB.CLOTH, Vector3(0.3, 0, 0.3))
	var body := b.build()
	# --- arms (pivot at the shoulder, hanging down -y) ---
	var arms: Array = []
	var item: String = cs["item"]
	for side in 2:
		var a := MB.new()
		var sleeve := skin if kind == "lanun" else top
		a.cyl(0.03, 0.026, 0.11, 0, -0.11, 0, sleeve, MB.COL, 6)
		a.sph(0.03, 0, -0.135, 0, skin, MB.COL, Vector3.ONE, 6, 4)
		if side == 1:
			match item:
				"hoe":
					a.cyl(0.01, 0.01, 0.5, 0, -0.14, 0.02, Color(0.5, 0.38, 0.24), MB.WOOD, 4, Vector3(PI * 0.5, 0, 0))
					a.box(0.09, 0.1, 0.015, 0, -0.2, 0.5, Color(0.5, 0.5, 0.55))
				"spear":
					a.cyl(0.009, 0.009, 0.78, 0, -0.14, -0.25, Color(0.55, 0.42, 0.28), MB.WOOD, 4, Vector3(PI * 0.5, 0, 0))
					a.cyl(0.0, 0.02, 0.09, 0, -0.14, 0.53, Color(0.8, 0.82, 0.86), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
				"keris":
					a.box(0.012, 0.022, 0.2, 0, -0.15, 0.1, Color(0.82, 0.84, 0.9), MB.GOLD)
					a.box(0.05, 0.03, 0.02, 0, -0.155, 0.02, Color(0.45, 0.3, 0.16), MB.WOOD)
				"parang":
					a.box(0.012, 0.045, 0.26, 0, -0.16, 0.13, Color(0.7, 0.72, 0.76), MB.GOLD)
				"rod":
					a.cyl(0.004, 0.009, 0.8, 0, -0.14, 0.0, Color(0.6, 0.5, 0.3), MB.WOOD, 4, Vector3(PI * 0.5 - 0.5, 0, 0))
				"basket":
					a.cyl(0.07, 0.05, 0.08, 0, -0.23, 0.02, Color(0.75, 0.62, 0.38), MB.WEAVE, 7)
		arms.append(a.build())
	# --- leg (pivot at the hip) ---
	var l := MB.new()
	var legc := top if robe else (skin if (skirt or kind == "nelayan") else bot)
	l.cyl(0.036, 0.03, 0.11, 0, -0.115, 0, legc, MB.COL, 6)
	l.box(0.055, 0.03, 0.085, 0, -0.135, 0.012, Color(0.3, 0.22, 0.16) if not skirt else skin.darkened(0.1))
	var d := {"body": body, "arm_l": arms[0], "arm_r": arms[1], "leg": l.build(), "scale": cs.get("scale", 1.0)}
	_cache[key] = d
	return d

## Build a character node: children are body, arm_l, arm_r, leg_l, leg_r (in that order).
static func make(kind: String, variant := 0) -> Node3D:
	var m := _meshes(kind, variant)
	var root := Node3D.new()
	var parts := [[m["body"], Vector3.ZERO], [m["arm_l"], Vector3(-0.108, 0.305, 0)], [m["arm_r"], Vector3(0.108, 0.305, 0)], [m["leg"], Vector3(-0.045, 0.135, 0)], [m["leg"], Vector3(0.045, 0.135, 0)]]
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.position = p[1]
		root.add_child(mi)
	var s: float = m["scale"]
	root.scale = Vector3(s, s, s)
	root.set_meta("s", s)
	return root

## Pose a character for an animation at time t (seconds).
static func pose(n: Node3D, anim: String, t: float) -> void:
	var body: Node3D = n.get_child(0)
	var al: Node3D = n.get_child(1)
	var ar: Node3D = n.get_child(2)
	var ll: Node3D = n.get_child(3)
	var lr: Node3D = n.get_child(4)
	var bob := 0.0
	var lean := 0.0
	var alx := 0.0
	var arx := 0.0
	var alz := 0.0
	var arz := 0.0
	var llx := 0.0
	var lrx := 0.0
	match anim:
		"walk", "run":
			var sp := 9.0 if anim == "walk" else 14.0
			var s := sin(t * sp)
			llx = s * 0.75
			lrx = -s * 0.75
			alx = -s * 0.6
			arx = s * 0.6
			bob = absf(cos(t * sp)) * 0.018
			lean = 0.06 if anim == "walk" else 0.2
		"carry":
			var s := sin(t * 9.0)
			llx = s * 0.7
			lrx = -s * 0.7
			alx = -1.1
			arx = -1.1
			bob = absf(cos(t * 9.0)) * 0.018
		"work":  # hoeing / chopping
			var s := sin(t * 5.0)
			arx = -1.6 + s * 0.9
			alx = -1.2 + s * 0.7
			lean = 0.18 + s * 0.12
		"harvest":
			var s := sin(t * 4.0)
			lean = 0.55 + s * 0.1
			arx = -0.9 + s * 0.4
			alx = -0.9 - s * 0.4
		"fish":
			arx = -1.25 + sin(t * 1.6) * 0.08
			alx = -0.3
		"throw":
			var k := fmod(t, 0.9) / 0.9
			arx = lerpf(-2.9, -0.6, smoothstep(0.3, 0.55, k))
			lean = lerpf(-0.15, 0.25, smoothstep(0.3, 0.55, k))
			llx = 0.4
			lrx = -0.4
		"silat":  # flowing forms: guard, punch, kick
			var ph := fmod(t * 1.4, 4.0)
			bob = -0.02
			if ph < 1.0:
				alx = -1.3; arx = -0.7; alz = 0.5; arz = -0.5
				llx = 0.5; lrx = -0.3
			elif ph < 2.0:
				var k := smoothstep(0.0, 0.3, ph - 1.0) - smoothstep(0.6, 1.0, ph - 1.0)
				arx = -0.7 - k * 0.9; alx = -1.2; lean = k * 0.2
				llx = 0.5; lrx = -0.3
			elif ph < 3.0:
				var k := smoothstep(0.0, 0.3, ph - 2.0) - smoothstep(0.6, 1.0, ph - 2.0)
				lrx = -0.3 - k * 1.3; lean = -k * 0.25
				alx = -1.2; arx = -1.0; alz = 0.6; arz = -0.6
			else:
				var k := sin((ph - 3.0) * PI)
				alx = -2.6 * k; arx = -2.6 * k; alz = 0.5 * k; arz = -0.5 * k
				bob = -0.02 - 0.03 * k
				llx = 0.6 * k; lrx = -0.6 * k
		"attack":
			var k := fmod(t * 2.2, 1.0)
			var sw := smoothstep(0.0, 0.35, k) - smoothstep(0.5, 1.0, k)
			arx = -0.5 - sw * 1.7
			alx = -0.9
			lean = sw * 0.3
			llx = 0.45; lrx = -0.35
		"cheer":
			var s := absf(sin(t * 6.0))
			alx = -2.8; arx = -2.8; alz = 0.3; arz = -0.3
			bob = s * 0.06
		"sit":
			llx = -1.4; lrx = -1.4; bob = -0.09; alx = -0.5; arx = -0.5
		_:  # idle
			bob = sin(t * 2.0) * 0.004
			alx = sin(t * 1.3) * 0.05
			arx = -sin(t * 1.3) * 0.05
	body.position.y = bob
	body.rotation.x = lean
	al.position.y = 0.305 + bob
	ar.position.y = 0.305 + bob
	al.position.z = lean * 0.17
	ar.position.z = lean * 0.17
	al.rotation = Vector3(alx, 0, alz)
	ar.rotation = Vector3(arx, 0, arz)
	ll.rotation.x = llx
	lr.rotation.x = lrx

# ---------- animals ----------

const ANIMALS := {
	"rusa": {"len": 0.4, "h": 0.36, "col": "9a6a3c", "belly": "d9c29a", "legs": 0.26, "antlers": true, "spots": true},
	"kancil": {"len": 0.2, "h": 0.17, "col": "f4efe6", "belly": "ffffff", "legs": 0.12, "glow": true},
	"harimau": {"len": 0.56, "h": 0.34, "col": "e08a2a", "belly": "f6e6c8", "legs": 0.2, "stripes": true, "tail": 0.42},
	"ayam": {"len": 0.12, "h": 0.12, "col": "9a3a1e", "belly": "2a3a2a", "legs": 0.07, "bird": true},
	"kerbau": {"len": 0.5, "h": 0.36, "col": "4a4448", "belly": "5a5458", "legs": 0.2, "horns": true},
}

static func make_animal(kind: String) -> Node3D:
	var key := "animal:" + kind
	var sp: Dictionary = ANIMALS[kind]
	if not _cache.has(key):
		var col := MB.C(sp["col"])
		var belly := MB.C(sp["belly"])
		var ln: float = sp["len"]
		var hh: float = sp["h"]
		var lg: float = sp["legs"]
		var b := MB.new()
		var mat := MB.FIRE if sp.get("glow", false) else MB.COL
		if sp.get("bird", false):
			b.sph(ln * 0.5, 0, lg + ln * 0.4, 0, col, MB.COL, Vector3(0.75, 0.8, 1.15), 7, 5)
			b.sph(ln * 0.26, 0, lg + ln * 0.95, ln * 0.45, col.lightened(0.15), MB.COL, Vector3.ONE, 6, 4)
			b.box(0.012, 0.03, 0.03, 0, lg + ln * 1.15, ln * 0.45, Color(0.8, 0.15, 0.12))
			b.cyl(0.0, 0.01, 0.03, 0, lg + ln * 0.92, ln * 0.72, Color(0.9, 0.7, 0.2), MB.COL, 4, Vector3(PI * 0.5, 0, 0))
			b.box(0.02, 0.1, 0.08, 0, lg + ln * 0.5, -ln * 0.6, belly, MB.COL, Vector3(-0.6, 0, 0))
		else:
			b.sph(hh * 0.42, 0, lg + hh * 0.3, 0, col, MB.COL if not sp.get("glow", false) else MB.COL, Vector3(0.8, 0.82, ln / (hh * 0.42) * 0.62), 9, 6, 0.0, 0, 0.3)
			b.sph(hh * 0.3, 0, lg + hh * 0.18, 0, belly, MB.COL, Vector3(0.7, 0.6, ln / (hh * 0.3) * 0.5), 7, 4, 0.0, 0, 0.1)
			# neck and head
			var hz := ln * 0.62
			var hy := lg + hh * (0.72 if not sp.get("stripes", false) and not sp.get("horns", false) else 0.42)
			b.cyl(hh * 0.13, hh * 0.18, hh * 0.5, 0, lg + hh * 0.3, ln * 0.4, col, MB.COL, 6, Vector3(0.7, 0, 0))
			b.sph(hh * 0.25, 0, hy, hz, col, MB.COL, Vector3(0.85, 0.85, 1.25), 8, 5)
			b.sph(hh * 0.13, 0, hy - hh * 0.06, hz + hh * 0.26, belly, MB.COL, Vector3(0.9, 0.75, 1.0), 6, 4)
			b.sph(hh * 0.045, 0, hy - hh * 0.04, hz + hh * 0.38, Color(0.12, 0.1, 0.1), MB.COL, Vector3.ONE, 4, 3)
			for s: float in [-1.0, 1.0]:
				b.sph(hh * 0.04, s * hh * 0.14, hy + hh * 0.06, hz + hh * 0.17, Color(0.08, 0.07, 0.07), MB.COL, Vector3.ONE, 4, 3)
				b.sph(hh * 0.09, s * hh * 0.2, hy + hh * 0.22, hz - hh * 0.05, col.darkened(0.15), MB.COL, Vector3(0.5, 1.0, 0.6), 5, 3)
				if sp.get("antlers", false):
					b.cyl(0.008, 0.014, hh * 0.5, s * hh * 0.1, hy + hh * 0.2, hz - hh * 0.05, Color(0.85, 0.8, 0.7), MB.COL, 4, Vector3(-0.3, 0, -s * 0.5))
					b.cyl(0.005, 0.01, hh * 0.25, s * hh * 0.28, hy + hh * 0.52, hz - hh * 0.1, Color(0.85, 0.8, 0.7), MB.COL, 4, Vector3(0.6, 0, s * 0.2))
				if sp.get("horns", false):
					b.cyl(0.006, 0.022, hh * 0.5, s * hh * 0.16, hy + hh * 0.14, hz - hh * 0.05, Color(0.2, 0.18, 0.18), MB.COL, 5, Vector3(-0.5, 0, -s * 1.2))
			if sp.get("spots", false):
				for k in 6:
					b.sph(0.018, (0.07 if k % 2 == 0 else -0.07), lg + hh * 0.5, -ln * 0.35 + k * ln * 0.14, Color(0.95, 0.9, 0.8), MB.COL, Vector3(1, 0.6, 1), 4, 3)
			if sp.get("stripes", false):
				for k in 7:
					b.box(hh * 0.7, hh * 0.34, 0.022, 0, lg + hh * 0.22, -ln * 0.5 + k * ln * 0.16, Color(0.13, 0.1, 0.08), MB.COL, Vector3.ZERO, 0.0)
				b.sph(hh * 0.43, 0, lg + hh * 0.3, 0, col, MB.COL, Vector3(0.74, 0.8, ln / (hh * 0.43) * 0.62), 9, 6, 0.0, 0, 0.3)
			var tl: float = sp.get("tail", 0.08)
			b.cyl(hh * 0.03, hh * 0.06, tl, 0, lg + hh * 0.4, -ln * 0.6, col.darkened(0.1), MB.COL, 5, Vector3(-2.0, 0, 0))
		var l := MB.new()
		l.cyl(maxf(0.012, hh * 0.07), maxf(0.01, hh * 0.055), lg, 0, -lg, 0, col.darkened(0.12) if not sp.get("bird", false) else Color(0.85, 0.7, 0.25), MB.COL, 5)
		_cache[key] = {"body": b.build(), "leg": l.build()}
	var m: Dictionary = _cache[key]
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = m["body"]
	root.add_child(body)
	var ln2: float = sp["len"]
	var lg2: float = sp["legs"]
	var hh2: float = sp["h"]
	var pts: Array = [Vector3(-0.03, lg2, 0), Vector3(0.03, lg2, 0)] if sp.get("bird", false) else [Vector3(-hh2 * 0.2, lg2, ln2 * 0.35), Vector3(hh2 * 0.2, lg2, ln2 * 0.35), Vector3(-hh2 * 0.2, lg2, -ln2 * 0.35), Vector3(hh2 * 0.2, lg2, -ln2 * 0.35)]
	for p: Vector3 in pts:
		var mi := MeshInstance3D.new()
		mi.mesh = m["leg"]
		mi.position = p
		root.add_child(mi)
	return root

static func pose_animal(n: Node3D, moving: float, t: float) -> void:
	var cnt := n.get_child_count()
	var sp := 8.0 + moving * 6.0
	for k in range(1, cnt):
		var leg: Node3D = n.get_child(k)
		var ph := 0.0 if (k == 1 or k == 4) else PI
		leg.rotation.x = sin(t * sp + ph) * 0.6 * minf(1.0, moving)
	(n.get_child(0) as Node3D).position.y = absf(sin(t * sp)) * 0.015 * minf(1.0, moving)
