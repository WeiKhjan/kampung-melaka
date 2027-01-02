class_name DecorList
extends RefCounted
## What decorations there are. They are drawn in models_decor.gd; the game itself needs to know no more of them than this, and
## whoever names a script makes the engine read the whole of it once more (later.gd).

## w, d footprint in tiles; variants; group (tab section); tris of the heaviest standalone variant (no neighbours).
## Optional: joins (see above), flat (no shadow needed, people may walk on it), pass (people walk through it), glow (radius of the night light pool).
const CATALOGUE := {
	"pagar": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 1130, "joins": true},
	"gate": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 1866, "joins": true, "pass": true, "glow": 0.9},
	"laluan": {"w": 1, "d": 1, "variants": 4, "group": "border", "tris": 252, "joins": true, "flat": true, "pass": true},
	"bunga": {"w": 1, "d": 1, "variants": 6, "group": "garden", "tris": 3248},
	"pokok": {"w": 1, "d": 1, "variants": 7, "group": "garden", "tris": 3218},
	"pokok_hujan": {"w": 2, "d": 2, "variants": 1, "group": "garden", "tris": 5318, "glow": 1.4},
	"kolam": {"w": 1, "d": 1, "variants": 3, "group": "garden", "tris": 2054},
	"kolam_teratai": {"w": 2, "d": 2, "variants": 1, "group": "garden", "tris": 6174, "glow": 1.0},
	"kebun_mini": {"w": 1, "d": 1, "variants": 4, "group": "garden", "tris": 2278},
	"pasu": {"w": 1, "d": 1, "variants": 4, "group": "garden", "tris": 2493},
	"lampu": {"w": 1, "d": 1, "variants": 5, "group": "street", "tris": 1824, "glow": 1.7},
	"bangku": {"w": 1, "d": 1, "variants": 4, "group": "street", "tris": 2551},
	"tiang_panji": {"w": 1, "d": 1, "variants": 5, "group": "street", "tris": 1162},
	"sangkar_merbok": {"w": 1, "d": 1, "variants": 2, "group": "street", "tris": 2081},
	"wau": {"w": 1, "d": 1, "variants": 3, "group": "street", "tris": 1043},
	"papan_tanda": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1305, "glow": 0.9},
	"gerai": {"w": 1, "d": 1, "variants": 2, "group": "street", "tris": 4446, "glow": 1.0},
	"kereta_lembu": {"w": 2, "d": 1, "variants": 1, "group": "street", "tris": 3861},
	"perahu": {"w": 2, "d": 1, "variants": 1, "group": "street", "tris": 2309},
	"congkak": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1282},
	"unggun": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1566, "glow": 1.8},
	"rumah_merpati": {"w": 1, "d": 1, "variants": 1, "group": "street", "tris": 1932},
	"tugu_kancil": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2409},
	"tugu_keris": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 1580},
	"tugu_timah": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2362},
	"tugu_enggang": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2259},
	"singa_batu": {"w": 1, "d": 1, "variants": 2, "group": "monument", "tris": 4427},
	"kolam_rangoli": {"w": 1, "d": 1, "variants": 3, "group": "monument", "tris": 798, "flat": true, "pass": true},
	"gong_besar": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2142},
	"pintu_gerbang": {"w": 1, "d": 1, "variants": 4, "group": "monument", "tris": 2598, "pass": true, "glow": 1.3},
	"tiang_matahari": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2719},
	"taman_batu": {"w": 2, "d": 2, "variants": 1, "group": "monument", "tris": 4455, "glow": 1.0},
	"pentas_kecil": {"w": 2, "d": 2, "variants": 1, "group": "monument", "tris": 3777, "glow": 1.8},
	# a shrine, a drum, an altar or a memorial of each community (ModelsShrine)
	"datuk_kong": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 3387, "glow": 1.0},
	"beduk": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2110},
	"kuil_kecil": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2395, "glow": 1.0},
	"sininggazanak": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2109},
	"pandong": {"w": 1, "d": 1, "variants": 1, "group": "monument", "tris": 2824},
	# the trophies of the short runs (Cabaran): look 0 for a bronze medal, 1 for silver, 2 for gold (ModelsTrophyA, ModelsTrophyB)
	"rumah_api": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4110, "glow": 2.2},
	"taman_rafflesia": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4979, "glow": 0.8},
	"tugu_helang": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4965, "glow": 0.6},
	"tugu_harimau": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4810, "glow": 0.8},
	"tempayan_naga": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4717, "glow": 1.0},
	"astaka_juara": {"w": 2, "d": 2, "variants": 3, "group": "trophy", "tris": 4569, "glow": 1.4},
}

## How the look of a piece and the neighbours it joins are told to Models.mesh in one number (see models_decor.gd).
static func pack(variant: int, mask: int) -> int:
	return (variant & 15) | (mask << 4)
