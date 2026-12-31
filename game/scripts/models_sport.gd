class_name ModelsSport
extends RefCounted
## The places for play: the sports ground (padang), the sepak raga court, the target ground of the hunters (sasar) and the
## bathing landing at the water (tepian). Called from the dispatcher in models.gd; what is played there is in sports.gd,
## which takes its marks from the constants here. Also the things of the games: rope, ball, arrow, sash, garland.

const GRASS := Color(0.47, 0.66, 0.3)
const TRACK := Color(0.72, 0.58, 0.4)
const SAND := Color(0.86, 0.76, 0.54)
const STRAW := Color(0.88, 0.74, 0.4)
const TEAMS := [Color(0.82, 0.2, 0.16), Color(0.95, 0.76, 0.16), Color(0.2, 0.42, 0.78)]   # red, yellow, blue: the sashes

# ---- the sports ground, 4 x 3 ----
const PAD_W := 4.0
const PAD_D := 3.0
const LANE := Rect2(0.62, 1.02, 2.76, 1.5)   # the middle line of the running track (its corners rounded by LANE_R)
const LANE_R := 0.5
const LANE_W := 0.56
const TUG := Vector2(2.0, 1.78)              # the middle of the rope, which lies along x
const STAND_Z := 0.34                        # where the onlookers sit, faces to the field

# ---- the sepak raga court, 2 x 2 ----
const RAGA := Vector2(1.0, 1.12)             # the middle of the ring
const RAGA_R := 0.5

# ---- the target ground, 3 x 2: the line on the left, the targets on the right ----
const LINE_X := 0.52
const BUTT_X := 2.52
const LANES := [0.62, 1.12, 1.62]            # z of each lane: a butt, a butt (a deer from level 2), the boar
const BUTT_Y := 0.3                          # the height of the middle of a target

# ---- the bathing landing, 2 x 2 at the water (+z) ----
const DECK := 0.23
const DECK_END := 2.9
const PODIUM_Y := [0.12, 0.07]           # the step of the winners: its middle, its sides

static func build(b: MB, id: String, lvl: int) -> void:
	match id:
		"padang": padang(b, lvl)
		"sepak_raga": sepak_raga(b, lvl)
		"sasar": sasar(b, lvl)
		"tepian": tepian(b, lvl)

## A point of the track's middle line, s tiles along it from the start post (front left, going right first).
static func lane_at(s: float, out := 0.0) -> Vector2:
	var r := LANE_R
	var w := LANE.size.x - 2.0 * r
	var d := LANE.size.y - 2.0 * r
	var q := PI * 0.5 * r
	s = fposmod(s, lane_len())
	var x0 := LANE.position.x
	var z0 := LANE.position.y
	var x1 := LANE.end.x
	var z1 := LANE.end.y
	var c := Vector2.ZERO
	var a := 0.0
	if s < w:
		return Vector2(x0 + r + s, z1 + out)
	s -= w
	if s < q:
		c = Vector2(x1 - r, z1 - r)
		a = PI * 0.5 - s / r
		return c + Vector2(cos(a), sin(a)) * (r + out)
	s -= q
	if s < d:
		return Vector2(x1 + out, z1 - r - s)
	s -= d
	if s < q:
		c = Vector2(x1 - r, z0 + r)
		a = -s / r
		return c + Vector2(cos(a), sin(a)) * (r + out)
	s -= q
	if s < w:
		return Vector2(x1 - r - s, z0 - out)
	s -= w
	if s < q:
		c = Vector2(x0 + r, z0 + r)
		a = -PI * 0.5 - s / r
		return c + Vector2(cos(a), sin(a)) * (r + out)
	s -= q
	if s < d:
		return Vector2(x0 - out, z0 + r + s)
	s -= d
	c = Vector2(x0 + r, z1 - r)
	a = PI - s / r
	return c + Vector2(cos(a), sin(a)) * (r + out)

static func lane_len() -> float:
	return 2.0 * (LANE.size.x - 2.0 * LANE_R) + 2.0 * (LANE.size.y - 2.0 * LANE_R) + TAU * LANE_R

static func _round_rect(b: MB, rc: Rect2, r: float, y: float, col: Color, mat := MB.EARTH) -> void:
	var pts := PackedVector3Array()
	for k in 4:
		var c := Vector2(rc.end.x - r if k == 0 or k == 3 else rc.position.x + r, rc.end.y - r if k < 2 else rc.position.y + r)
		for q in 5:
			var a := PI * 0.5 * (k + q / 4.0)
			pts.append(Vector3(c.x + cos(a) * r, y, c.y + sin(a) * r))
	pts.reverse()
	Models._w_poly(b, pts, col, mat, Vector3.UP)

## A low post with a pennant, the colours of the three teams in turn.
static func _flag_post(b: MB, x: float, z: float, h: float, k: int, dir := Vector3(1, 0, 0)) -> void:
	b.cyl(0.011, 0.016, h, x, 0, z, Models.BAMBOO.darkened(0.15), MB.BAMBOO, 5)
	Models._w_pennant(b, x, h - 0.02, z, dir, 0.3, 0.14, TEAMS[k % 3], Models.LIME)

static func _rail(b: MB, p0: Vector2, p1: Vector2, h: float, col: Color, rope := false) -> void:
	var n := maxi(1, int(round(p0.distance_to(p1) / 0.62)))
	for k in n + 1:
		var p := p0.lerp(p1, float(k) / n)
		b.cyl(0.017, 0.021, h + 0.03, p.x, 0, p.y, col.darkened(0.2), MB.WOOD, 5)
	if rope:
		for k in n:
			var a := p0.lerp(p1, float(k) / n)
			var c := p0.lerp(p1, float(k + 1) / n)
			Models._w_rope(b, Vector3(a.x, h, a.y), Vector3(c.x, h, c.y), 0.035, 0.008)
	else:
		Models._w_bar(b, Vector3(p0.x, h, p0.y), Vector3(p1.x, h, p1.y), 0.012, col, 4)
		Models._w_bar(b, Vector3(p0.x, h * 0.55, p0.y), Vector3(p1.x, h * 0.55, p1.y), 0.01, col, 4)

## Sports ground. A field of short grass inside a running track of beaten earth, pennants at its corners; from level 2 low
## timber stands along the back and a gateway with bunting; at level 3 the stands are roofed and the great drum is out.
# people: the track is LANE (lane_at); the rope lies along x through TUG; onlookers sit at z STAND_Z facing the field.
static func padang(b: MB, lvl: int) -> void:
	b.quad(3.94, 2.94, 2.0, 0.006, 1.5, GRASS.darkened(0.08), MB.TURF)
	var o := LANE.grow(LANE_W * 0.5)
	_round_rect(b, o, LANE_R + LANE_W * 0.5, 0.012, TRACK if lvl < 3 else TRACK.lightened(0.1))
	_round_rect(b, LANE.grow(-LANE_W * 0.5), LANE_R - LANE_W * 0.5, 0.028, GRASS, MB.TURF)
	if lvl >= 2:   # the lanes are marked with lime
		_round_rect(b, LANE.grow(-LANE_W * 0.5 + 0.012), LANE_R - LANE_W * 0.5 + 0.012, 0.02, Models.LIME, MB.LIMEWASH)
	# mown stripes, and the worn patch where the rope is pulled
	for k in 4:
		b.quad(0.42, LANE.size.y - LANE_W - 0.06, 0.95 + k * 0.7, 0.034, LANE.get_center().y, GRASS.lightened(0.07), MB.TURF)
	b.quad(2.0, 0.2, TUG.x, 0.039, TUG.y, GRASS.darkened(0.1).lerp(TRACK, 0.35), MB.TURF)
	b.quad(0.035, 0.42, TUG.x, 0.044, TUG.y, Models.LIME, MB.LIMEWASH)
	# start and finish: two posts at the front straight, a line of lime across the track
	var sx := LANE.position.x + LANE_R + 0.1
	b.quad(0.035, LANE_W, sx, 0.021, LANE.end.y, Models.LIME, MB.LIMEWASH)
	for z: float in [LANE.end.y - LANE_W * 0.5 - 0.03, LANE.end.y + LANE_W * 0.5 + 0.03]:
		b.cyl(0.013, 0.017, 0.5, sx, 0, z, Models.RED.darkened(0.1), MB.WOOD, 5)
		b.sph(0.022, sx, 0.51, z, Models.ROYAL, MB.GOLD, Vector3.ONE, 5, 3)
	# pennants at the four corners, tufts of longer grass outside the track
	var k := 0
	for p: Vector2 in [Vector2(0.14, 0.72), Vector2(3.86, 0.72), Vector2(0.14, 2.84), Vector2(3.86, 2.84)]:
		_flag_post(b, p.x, p.y, 0.72 + 0.1 * lvl, k, Vector3(1, 0, 0.2))
		k += 1
	for q in 7:
		Models._w_blades(b, [0.1, 3.9, 0.3, 3.7, 1.2, 2.9, 0.12][q], 0, [1.5, 1.9, 2.9, 0.62, 2.92, 2.93, 2.2][q], 5, 0.14, q + 40)
	# the back: at first a rope on posts to lean on, then the stands
	if lvl == 1:
		_rail(b, Vector2(0.7, 0.42), Vector2(3.3, 0.42), 0.24, Models.BAMBOO, true)
		ModelsTown._bench(b, 2.0, 0.0, 0.2, 1.3, 0.15, 0.13)
	else:
		var wood := Models.WM if lvl == 2 else Color(0.5, 0.24, 0.16)
		# two tiers of benches on a timber frame, steps at both ends
		b.box(2.7, 0.1, 0.5, 2.0, 0.0, 0.31, wood.darkened(0.25), MB.WOOD)
		Models._w_planks(b, 0.65, 3.35, 0.36, 0.58, 0.14, 2, true, wood.lightened(0.1), 0.03, 0.02)
		Models._w_planks(b, 0.65, 3.35, 0.08, 0.3, 0.27, 2, true, wood.lightened(0.16), 0.03, 0.02)
		for x: float in [0.68, 1.34, 2.0, 2.66, 3.32]:
			b.box(0.035, 0.26, 0.03, x, 0.0, 0.06, wood.darkened(0.3), MB.WOOD)
		for x: float in [0.52, 3.48]:
			b.box(0.2, 0.07, 0.24, x, 0.0, 0.47, wood, MB.WOOD)
		if lvl >= 3:   # an attap roof over the stands on four carved posts, the kampung's colours along its eaves
			for x: float in [0.66, 3.34]:
				for z: float in [0.07, 0.6]:
					b.cyl(0.022, 0.026, 0.98 if z > 0.3 else 1.1, x, 0.0, z, wood, MB.WOOD, 6)
			b.box(2.96, 0.035, 0.74, 2.0, 1.02, 0.33, Models._th(1), Models._w_rm(), Vector3(0.2, 0, 0))
			b.box(2.98, 0.03, 0.05, 2.0, 0.93, 0.69, wood.darkened(0.2), MB.CARVE)
			Models._w_bunting(b, Vector3(0.66, 0.9, 0.64), Vector3(3.34, 0.9, 0.64), 11, TEAMS, 0.075, 0.05)
			Models._w_drum(b, 3.62, 0.0, 0.3, 0.1, 0.2)
	if lvl >= 2:   # the gateway at the front, bunting between its posts
		for x: float in [1.58, 2.42]:
			b.cyl(0.02, 0.025, 0.86, x, 0.0, 2.93, Models.RED.darkened(0.15) if lvl >= 3 else Models.WM, MB.WOOD, 6)
			b.box(0.07, 0.04, 0.07, x, 0.0, 2.93, Models.W_STONE, MB.DRESSED)
		Models._w_bunting(b, Vector3(1.58, 0.84, 2.93), Vector3(2.42, 0.84, 2.93), 7, TEAMS, 0.085, 0.07)
		for x: float in [0.9, 3.1]:
			_flag_post(b, x, 2.93, 0.62, int(x), Vector3(1, 0, 0))
	if lvl >= 3:   # lamps for the evening, a rack with the rope and the tops
		ModelsTown._lamp(b, 0.3, 0.3, 0.5)
		ModelsTown._lamp(b, 3.86, 2.3, 0.5)
		Models._w_coil(b, 0.34, 0.02, 0.78, 0.07)
	else:
		Models._w_coil(b, 0.36, 0.02, 0.4, 0.07)

## Sepak raga court. A ring of raked sand inside a kerb of bamboo, where a circle of players keeps the rattan ball in the air;
## a bench under a leaf shade for those who wait their turn; from level 2 a kerb of lime and pennants, at level 3 lamps.
# people: the players stand RAGA_R round RAGA, faces to the middle; the bench is at the back (z 0.24), facing the ring.
static func sepak_raga(b: MB, lvl: int) -> void:
	b.quad(1.92, 1.92, 1.0, 0.006, 1.0, GRASS.darkened(0.05), MB.TURF)
	var sand := SAND if lvl > 1 else Color(0.8, 0.68, 0.48)
	Models._w_disc(b, Vector3(RAGA.x, 0.014, RAGA.y), Vector3.UP, 0.8, sand, MB.EARTH, 22)
	b.torus(0.8, 0.018, RAGA.x, 0.012, RAGA.y, Models.LIME if lvl >= 2 else Models.BAMBOO.darkened(0.1), MB.LIMEWASH, 22, 4)
	Models._w_disc(b, Vector3(RAGA.x, 0.017, RAGA.y), Vector3.UP, 0.13, sand.darkened(0.08), MB.EARTH, 10)
	for k in 7:   # the sand is scuffed where feet have turned
		var a := Models._w_h(k, 31) * TAU
		b.box(0.11, 0.003, 0.028, RAGA.x + cos(a) * 0.52, 0.016, RAGA.y + sin(a) * 0.52, sand.darkened(0.1), MB.EARTH, Vector3(0, a, 0))
	# the bench and its shade at the back, a basket of rattan balls beside it
	ModelsTown._bench(b, 1.0, 0.0, 0.2, 1.0, 0.16, 0.13)
	var post := Models.BAMBOO.darkened(0.15) if lvl < 3 else Color(0.5, 0.24, 0.16)
	for x: float in [0.4, 1.6]:
		b.cyl(0.016, 0.02, 0.86, x, 0.0, 0.07, post, MB.WOOD, 5)
		b.cyl(0.016, 0.02, 0.74, x, 0.0, 0.38, post, MB.WOOD, 5)
	b.box(1.4, 0.03, 0.5, 1.0, 0.8, 0.22, Models._th(1) if lvl > 1 else Color(0.5, 0.56, 0.3), MB.THATCH, Vector3(0.24, 0, 0))
	Props.basket(b, 1.74, 0.0, 0.22)
	for q in 3:
		raga_ball(b, Vector3(1.72 + 0.03 * q, 0.1 + 0.02 * (q % 2), 0.2 + 0.03 * (q - 1)))
	for k in 4:
		Models._w_blades(b, [0.1, 1.9, 0.12, 1.88][k], 0, [0.6, 0.7, 1.86, 1.84][k], 5, 0.13, k + 60)
	if lvl >= 2:
		for k in 2:
			_flag_post(b, 0.12 + 1.76 * k, 1.3, 0.66, k + 1, Vector3(0.3, 0, 1))
	if lvl >= 3:
		ModelsTown._lamp(b, 0.14, 0.5, 0.5)
		ModelsTown._lamp(b, 1.86, 0.5, 0.5)
		Models._w_bunting(b, Vector3(0.4, 0.72, 0.4), Vector3(1.6, 0.72, 0.4), 6, TEAMS, 0.07, 0.05)

## One hollow ball of plaited rattan, at p.
static func raga_ball(b: MB, p: Vector3, r := 0.034) -> void:
	b.sph(r, p.x, p.y, p.z, Color(0.82, 0.68, 0.4), MB.WEAVE, Vector3.ONE, 7, 5)

## A round butt of plaited straw on three bamboo legs, its face to -x.
static func _butt(b: MB, x: float, z: float) -> void:
	for q: Vector3 in [Vector3(0.15, 0, 0), Vector3(-0.02, 0, 0.12), Vector3(-0.02, 0, -0.12)]:
		Models._w_bar(b, Vector3(x + q.x, 0, z + q.z), Vector3(x + 0.03, BUTT_Y + 0.12, z), 0.011, Models.BAMBOO.darkened(0.2), 4, -1.0, MB.BAMBOO)
	_boss(b, Vector3(x, BUTT_Y, z), 0.17, 0.092)
	b.box(0.014, 0.3, 0.022, x + 0.04, BUTT_Y - 0.15, z, Models.BAMBOO.darkened(0.12), MB.BAMBOO)   # the splint it is tied to

## The straw of a target: a thick coil bound with rattan at both rims, closed on every side, its painted face to -x.
## Its front lies at p.x - 0.06 (see target).
static func _boss(b: MB, p: Vector3, r: float, thick: float) -> void:
	var side := Vector3(0, 0, PI * 0.5)
	var front := p.x - 0.06
	b.cyl(r - 0.006, r - 0.006, thick, front + thick, p.y, p.z, STRAW, MB.WEAVE, 14, side, 0.12)
	for x: float in [front + 0.012, front + thick - 0.012]:
		b.torus(r - 0.004, 0.012, x, p.y, p.z, STRAW.darkened(0.16), MB.ROPE, 14, 5, side)
	for k in 2:   # the turns of the coil, front and back
		b.torus(r * (0.78 - 0.4 * k), 0.006, front + thick, p.y, p.z, STRAW.darkened(0.1), MB.ROPE, 12, 3, side)
	b.torus(r * 0.84, 0.005, front, p.y, p.z, STRAW.darkened(0.1), MB.ROPE, 14, 3, side)
	for q in 2:
		Models._w_disc(b, Vector3(front - 0.006 - q * 0.005, p.y, p.z), Vector3(-1, 0, 0), r * (0.68 - q * 0.41), [Models.RED, Models.LIME][q], MB.WEAVE, 12)

## A boar or a deer of bound straw, broadside to the line, on two stakes. Nobody shoots at a living thing here.
static func _beast(b: MB, x: float, z: float, deer: bool) -> void:
	var y := 0.3 if deer else 0.22
	var ln := 0.2 if deer else 0.19
	for s: float in [-1.0, 1.0]:
		b.cyl(0.012, 0.014, y, x, 0, z + s * ln * 0.55, Models.BAMBOO.darkened(0.25), MB.BAMBOO, 4)
	b.sph(0.1, x, y, z, STRAW.darkened(0.04), MB.WEAVE, Vector3(0.62, 0.78 if deer else 0.9, ln / 0.1 * (1.0 if deer else 1.15)), 8, 5)
	for q in 3:   # the bindings
		b.torus(0.066 if deer else 0.074, 0.006, x, y, z + (q - 1) * ln * 0.5, Models.W_ROPE.darkened(0.2), MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
	if deer:
		Models._w_bar(b, Vector3(x, y + 0.04, z + ln), Vector3(x, y + 0.2, z + ln + 0.07), 0.034, STRAW, 5, 0.026, MB.WEAVE)
		b.sph(0.042, x, y + 0.22, z + ln + 0.1, STRAW.lightened(0.05), MB.WEAVE, Vector3(0.8, 0.85, 1.35), 6, 4)
		for s: float in [-1.0, 1.0]:
			Models._w_bar(b, Vector3(x + s * 0.012, y + 0.25, z + ln + 0.08), Vector3(x + s * 0.05, y + 0.36, z + ln + 0.05), 0.006, Models.WD, 3)
	else:
		b.sph(0.055, x, y - 0.01, z + ln + 0.05, STRAW.lightened(0.05), MB.WEAVE, Vector3(0.85, 0.9, 1.25), 6, 4)
		for s: float in [-1.0, 1.0]:
			b.cyl(0.0, 0.012, 0.035, x + s * 0.028, y + 0.04, z + ln + 0.03, STRAW.darkened(0.2), MB.COL, 3)

## Target ground of the hunters. A shooting line of rope on the left; on the right, against a bank of earth, a butt of
## plaited straw, a second one (a straw deer from level 2) and a straw boar; a rack for bows and spears. From level 2
## a leaf shelter over the rack; at level 3 a far mark up on the bank, a lamp and more pennants.
# people: archers stand at x LINE_X in the lanes LANES facing +x; onlookers along the back (z 0.2).
static func sasar(b: MB, lvl: int) -> void:
	b.quad(2.92, 1.92, 1.5, 0.006, 1.0, GRASS.darkened(0.06), MB.TURF)
	b.quad(0.5, 1.6, LINE_X - 0.02, 0.012, 1.1, TRACK, MB.EARTH)
	for k in 3:   # (they begin where the trodden strip ends)
		b.quad(2.2 - LINE_X - 0.23, 0.05, (2.43 + LINE_X) * 0.5, 0.012, LANES[k] + 0.25, GRASS.lightened(0.08), MB.TURF)
	# the line: a rope pegged to the ground
	Models._w_rope(b, Vector3(LINE_X + 0.17, 0.02, 0.36), Vector3(LINE_X + 0.17, 0.02, 1.86), 0.0, 0.009)
	for z: float in [0.36, 1.86]:
		b.cyl(0.012, 0.014, 0.07, LINE_X + 0.17, 0, z, Models.WD, MB.WOOD, 4)
	# the bank behind the targets, so that no arrow goes astray
	b.box(0.22, 0.34, 1.7, 2.84, 0.0, 1.08, Models.EARTH.lightened(0.05), MB.EARTH, Vector3(0, 0, 0.12), 0.3)
	b.box(0.2, 0.05, 1.72, 2.82, 0.32, 1.08, GRASS.darkened(0.12), MB.TURF, Vector3(0, 0, 0.12))
	_butt(b, BUTT_X, LANES[0])
	if lvl >= 2:
		_beast(b, BUTT_X, LANES[1], true)
	else:
		_butt(b, BUTT_X, LANES[1])
	_beast(b, BUTT_X, LANES[2], false)
	if lvl >= 3:   # a far mark for the best of them, up on the bank
		b.cyl(0.012, 0.014, 0.4, 2.81, 0.0, 0.34, Models.BAMBOO.darkened(0.2), MB.BAMBOO, 4)
		_boss(b, Vector3(2.8, 0.42, 0.34), 0.092, 0.06)
	# the rack at the back: bows unstrung, a sheaf of arrows, spears
	var rx := 0.4
	for x: float in [rx - 0.22, rx + 0.22]:
		b.cyl(0.014, 0.018, 0.42, x, 0, 0.13, Models.WM, MB.WOOD, 5)
	Models._w_bar(b, Vector3(rx - 0.25, 0.36, 0.13), Vector3(rx + 0.25, 0.36, 0.13), 0.011, Models.WM, 4)
	for q in 3:
		bow(b, Vector3(rx - 0.14 + q * 0.14, 0.2, 0.15), 0.3, false)
	Models._w_spear(b, Vector3(rx + 0.34, 0.0, 0.1), Vector3(rx + 0.3, 0.6, 0.13), 0.09, lvl >= 2)
	if lvl >= 2:   # a leaf shelter over the rack, a pennant by the line
		for x: float in [0.1, 0.96]:
			b.cyl(0.016, 0.02, 0.78, x, 0, 0.06, Models.BAMBOO.darkened(0.15), MB.BAMBOO, 5)
			b.cyl(0.016, 0.02, 0.66, x, 0, 0.36, Models.BAMBOO.darkened(0.15), MB.BAMBOO, 5)
		b.box(1.02, 0.03, 0.46, 0.53, 0.72, 0.2, Models._th(1), MB.THATCH, Vector3(0.24, 0, 0))
		_flag_post(b, 0.12, 1.9, 0.7, 0, Vector3(1, 0, 0))
	if lvl >= 3:
		_flag_post(b, 2.86, 0.14, 0.8, 1, Vector3(-0.4, 0, 1))
		ModelsTown._lamp(b, 1.4, 0.12, 0.5)
		Models._w_spear(b, Vector3(rx + 0.42, 0.0, 0.12), Vector3(rx + 0.4, 0.62, 0.15), 0.09)
	for k in 4:
		Models._w_blades(b, [1.2, 1.9, 2.92, 0.1][k], 0, [1.9, 0.08, 1.92, 1.0][k], 5, 0.13, k + 80)

## Where the arrows of a lane are meant to go: (x, height, z) in the ground's own frame.
static func target(lvl: int, k: int) -> Vector3:
	k = k % 3
	if k == 2:
		return Vector3(BUTT_X - 0.062, 0.22, LANES[2])
	if k == 1 and lvl >= 2:
		return Vector3(BUTT_X - 0.062, 0.3, LANES[1])
	return Vector3(BUTT_X - 0.064, BUTT_Y, LANES[k])

## A bow of bent wood and its string, upright, the grip at p. Drawn: the string is pulled back (-z) by `pull`.
static func bow(b: MB, p: Vector3, h := 0.34, strung := true, pull := 0.0) -> void:
	var pts := PackedVector3Array()
	for k in 7:
		var t := k / 6.0 - 0.5
		pts.append(p + Vector3(0, t * h, 0.05 - 0.2 * t * t * (1.0 + pull)))
	b.tube(pts, 0.008, Color(0.45, 0.3, 0.18), MB.WOOD, 4, 0.005)
	if strung:
		var top := pts[6]
		var bot := pts[0]
		var mid := p + Vector3(0, 0, top.z - p.z - pull * 0.12)
		b.tube(PackedVector3Array([bot, mid, top]), 0.0025, Color(0.92, 0.88, 0.76), MB.ROPE, 3, -1.0, 0.0, false)

## An arrow, its point at the origin, the shaft back along -z.
static func arrow_mesh() -> ArrayMesh:
	var b := MB.new()
	Models._w_bar(b, Vector3(0, 0, 0), Vector3(0, 0, -0.24), 0.004, Color(0.8, 0.7, 0.48), 3, -1.0, MB.BAMBOO)
	b.cyl(0.0, 0.008, 0.03, 0, 0, -0.015, Models.W_STEEL, MB.COL, 4, Vector3(PI * 0.5, 0, 0))
	for a: float in [0.0, 2.1, 4.2]:
		Models._w_poly(b, PackedVector3Array([Vector3(0, 0, -0.19), Vector3(cos(a) * 0.02, sin(a) * 0.02, -0.215), Vector3(cos(a) * 0.02, sin(a) * 0.02, -0.24), Vector3(0, 0, -0.24)]), Color(0.95, 0.93, 0.86), MB.LEAF, Vector3(-sin(a), cos(a), 0))
	return b.build()

## Bathing landing, 2 x 2 on the bank with its deck out over the water (+z). Steps from the sand, a deck of planks, a
## ladder at its end and a rope with floats of coconut husk alongside; from level 2 a changing screen of woven leaf
## and a springing plank, at level 3 a small roof for those who look on and lamps for the evening.
# people: the deck runs x 0.55..1.45, z 0.82..DECK_END at height DECK; swimmers go in at its end; onlookers on the sand.
static func tepian(b: MB, lvl: int) -> void:
	b.quad(1.92, 0.95, 1.0, 0.01, 0.5, Color(0.86, 0.78, 0.56), MB.EARTH)   # sand
	for k in 5:
		Models._w_blades(b, [0.14, 0.3, 1.72, 1.86, 1.6][k], 0, [0.3, 0.72, 0.25, 0.6, 0.8][k], 5, 0.16, k + 90)
	ModelsPlay._deck(b, 0.5, 1.5, 0.82, DECK_END + 0.05, false)
	b.box(0.6, 0.1, 0.16, 1.0, 0.0, 0.76, Color(0.56, 0.42, 0.28), MB.WOOD)
	b.box(0.6, 0.18, 0.12, 1.0, 0.0, 0.88, Color(0.56, 0.42, 0.28), MB.WOOD)
	# the ladder at the end of the deck, down into the water
	Models._w_ladder(b, Vector3(1.0, DECK, DECK_END + 0.07), Vector3(1.0, -0.42, DECK_END + 0.13), Vector3(0.11, 0, 0), 5)
	# two posts at the corners with a rope to hold on to, and the line of floats out along the deck
	for x: float in [0.52, 1.48]:
		b.cyl(0.024, 0.028, 0.5, x, DECK - 0.02, DECK_END, Models.WD.lightened(0.08), MB.WOOD, 6)
	Models._w_rope(b, Vector3(0.52, DECK + 0.4, DECK_END), Vector3(0.52, DECK + 0.34, 1.0), 0.05, 0.008)
	for k in 6:
		b.sph(0.032, 0.3, -0.07, 1.25 + k * 0.32, [Models.RED, Color(0.78, 0.62, 0.36)][k % 2], MB.WOOD, Vector3(1, 0.8, 1), 6, 4)
	Models._w_bar(b, Vector3(0.3, -0.065, 1.1), Vector3(0.3, -0.065, 3.0), 0.005, Models.W_ROPE, 3, -1.0, MB.ROPE)
	b.cyl(0.02, 0.024, 0.55, 0.3, -0.45, 3.0, Models.WD, MB.WOOD, 5)
	# a bench on the sand, cloths hung up to dry
	ModelsTown._bench(b, 0.32, 0.0, 0.42, 0.44, 0.16, 0.13)
	Props.clothesline(b, 1.3, 0.2, 1.84, 0.32, lvl)
	if lvl >= 2:
		# the screen behind which one changes, and a plank that springs
		for x: float in [1.42, 1.86]:
			b.cyl(0.014, 0.016, 0.5, x, 0, 0.68, Models.BAMBOO.darkened(0.2), MB.BAMBOO, 4)
		b.box(0.46, 0.4, 0.014, 1.64, 0.06, 0.68, Color(0.7, 0.62, 0.38), MB.WEAVE)
		b.box(0.2, 0.022, 0.5, 1.28, DECK, DECK_END + 0.2, Models.WL, MB.WOOD, Vector3(-0.06, 0, 0))
		ModelsTown._pot(b, 0.62, 0.0, 0.66, 0.8, Color(0.3, 0.45, 0.62))
	if lvl >= 3:
		for x: float in [0.12, 0.56]:
			for z: float in [0.22, 0.62]:
				b.cyl(0.016, 0.02, 0.7, x, 0, z, Color(0.5, 0.24, 0.16), MB.WOOD, 5)
		Models._w_pyr(b, 0.66, 0.26, 0.62, 0.34, 0.7, 0.42, Models._th(1), Models._w_rm(), 0.0, 0.3, 0.05)
		ModelsTown._lamp(b, 1.62, 0.3, 0.5)
		for x: float in [0.52, 1.48]:
			ModelsPlay._lantern(b, x, DECK + 0.62, DECK_END)
			b.cyl(0.006, 0.006, 0.14, x, DECK + 0.48, DECK_END, Models.WD, MB.WOOD, 3)

# ---------- the things of the games ----------

## The rope of the tug of war, along x, its middle at the origin: thick plaited rattan with a red cloth at the middle.
static func rope_mesh(half := 1.12) -> ArrayMesh:
	var b := MB.new()
	var pts := PackedVector3Array()
	for k in 25:
		var t := k / 24.0 * 2.0 - 1.0
		var droop := smoothstep(0.78, 1.0, absf(t))   # beyond the last pair of hands the ends hang to the ground
		pts.append(Vector3(t * half, -droop * (Later.of("anims_sport").ROPE_Y - 0.02), 0.0))
	b.tube(pts, 0.011, Models.W_ROPE, MB.WEAVE, 5)
	b.box(0.03, 0.09, 0.012, 0, -0.09, 0, Models.RED, MB.CLOTH)
	b.cyl(0.015, 0.015, 0.03, 0, -0.015, 0, Models.RED, MB.CLOTH, 6, Vector3(0, 0, PI * 0.5))
	return b.build()

## The water thrown up where somebody goes in: a ring that widens and a crown of drops (Swim scales it).
static func splash_mesh() -> ArrayMesh:
	var b := MB.new()
	var w := Color(0.93, 0.97, 1.0)
	b.torus(0.12, 0.014, 0, 0, 0, w, MB.COL, 12, 4)
	for k in 7:
		var a := TAU * k / 7.0
		b.sph(0.016, cos(a) * 0.09, 0.07 + 0.03 * (k % 2), sin(a) * 0.09, w, MB.COL, Vector3(1, 1.6, 1), 5, 3)
	b.sph(0.02, 0, 0.13, 0, w, MB.COL, Vector3(1, 1.8, 1), 5, 3)
	return b.build()

## The pole out in the water that the swimmers turn at, a pennant on it. Its origin is at the water.
static func pole_mesh() -> ArrayMesh:
	var b := MB.new()
	b.cyl(0.016, 0.022, 0.95, 0, -0.5, 0, Models.BAMBOO.darkened(0.2), MB.BAMBOO, 5)
	Models._w_pennant(b, 0, 0.42, 0, Vector3(1, 0, 0.3), 0.22, 0.12, TEAMS[0], Models.LIME)
	b.torus(0.03, 0.008, 0, 0.0, 0, Models.W_ROPE, MB.ROPE, 8, 3)
	return b.build()

## The step the winners stand on before the hall: three planks' height in the middle, two at the sides, the
## kampung's colours along its front. Its middle is at the origin, its front to +z.
static func podium() -> ArrayMesh:
	var b := MB.new()
	b.box(1.5, PODIUM_Y[1], 0.36, 0, 0, 0, Models.WM, MB.WOOD)
	b.box(0.5, PODIUM_Y[0] - PODIUM_Y[1], 0.36, 0, PODIUM_Y[1], 0, Models.WL, MB.WOOD)
	b.box(1.52, 0.012, 0.38, 0, PODIUM_Y[1] - 0.006, 0, Models.WD, MB.WOOD)
	b.box(0.52, 0.012, 0.38, 0, PODIUM_Y[0] - 0.006, 0, Models.WD, MB.WOOD)
	Models._w_bunting(b, Vector3(-0.74, PODIUM_Y[1] - 0.005, 0.185), Vector3(0.74, PODIUM_Y[1] - 0.005, 0.185), 9, TEAMS, 0.06, 0.02)
	return b.build()

static func ball_mesh() -> ArrayMesh:
	var b := MB.new()
	raga_ball(b, Vector3.ZERO)
	b.torus(0.034, 0.004, 0, 0, 0, Color(0.6, 0.46, 0.26), MB.ROPE, 8, 3)
	b.torus(0.034, 0.004, 0, 0, 0, Color(0.6, 0.46, 0.26), MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
	return b.build()

## The bow held in the left hand: grip at the origin, limbs along y, the belly towards +z.
static func bow_item(pull: float) -> ArrayMesh:
	var b := MB.new()
	bow(b, Vector3(0, 0, -0.05), 0.34, true, pull)
	if pull > 0.3:   # the arrow on the string
		Models._w_bar(b, Vector3(0, 0, 0.05), Vector3(0, 0, -0.19), 0.004, Color(0.8, 0.7, 0.48), 3, -1.0, MB.BAMBOO)
	return b.build()

## A sash of the team's colour, worn from the right shoulder to the left hip and knotted there (slot "back": the
## origin is between the shoulder blades). With `won`, a garland of jasmine and marigold hangs round the neck as well.
static func sash(k: int, won := false) -> ArrayMesh:
	var b := MB.new()
	var o := Vector3(0, -0.23, 0.085)   # the figure's own ground under the middle, seen from the slot
	var col: Color = TEAMS[k % 3]
	var pts := PackedVector3Array()
	for q in 17:
		var a := TAU * q / 16.0
		pts.append(o + Vector3(-cos(a) * 0.083, 0.243 + cos(a) * 0.056, sin(a) * 0.074 + 0.004))
	b.tube(pts, 0.021, col, MB.CLOTH, 5, -1.0, 0.2, false)
	# the knot at the hip and its two ends
	b.sph(0.02, o.x + 0.085, o.y + 0.187, o.z + 0.02, col.lightened(0.12), MB.CLOTH, Vector3(1, 1, 1), 5, 4)
	for s: float in [0.0, 1.0]:
		Models._w_bar(b, o + Vector3(0.088, 0.185, 0.022), o + Vector3(0.1 + s * 0.02, 0.12 - s * 0.012, 0.03 - s * 0.03), 0.011, col, 4, 0.006, MB.CLOTH)
	if won:
		var g := PackedVector3Array()
		for q in 13:
			var a := TAU * q / 12.0
			g.append(o + Vector3(sin(a) * 0.062, 0.285 - 0.05 * (1.0 - cos(a)) * 0.5 + (0.03 if absf(a - PI) > 2.2 else 0.0), 0.02 - cos(a) * 0.07 + 0.012))
		for q in 12:
			var c: Color = [Color(0.98, 0.96, 0.88), Color(1.0, 0.62, 0.1)][q % 2]
			var m := g[q].lerp(g[q + 1], 0.5)
			b.sph(0.014, m.x, m.y, m.z, c, MB.COL, Vector3.ONE, 5, 3)
	return b.build()
