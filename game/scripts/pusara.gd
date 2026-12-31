class_name Pusara
extends RefCounted
## The places for graves INSIDE the five burial grounds, and how people stand and walk there. A funeral is held in
## the burial ground of its community, not beside it: the grave is dug at one of the ground's own places, the family
## comes in by the gate and stands among the graves, where there is room and where the camera sees them.
##
## Everything here is in the ground's own frame, as the models are drawn (ModelsTown.kubur, ModelsRest): 3 x 3 tiles,
## x to the right, z toward the front; the gate is in the middle of the front (z = 3) and the path runs in from it.
##   PLACES   where the graves of the game lie, in the order in which they are used. Rows across the ground with a
##            strip of grass at the head and the foot of each row, so that somebody can always stand by a grave.
##   OLD      graves that have always been there: part of the model, never dug.
##   blocks   what else of the model stands on the ground (a shelter, a jar, a tree): nobody stands there.
## The models are built from the same numbers, so a place is free ground in the model; the check `burial` reads the
## finished model (Solid) to make sure of it, for every place and every turn of the grounds as they are built.
##
## THE CAMERA looks from one corner of the map and a ground can be turned four ways. Whatever is tall (trees, the hut
## of the Kadazan ground) stands in the corners the camera looks toward, never in the one it looks from: near(),
## corners(). A model is drawn once for each turn (the turn is kept above the variant: variant()).

const IN := 0.3               # nobody stands nearer than this to the fence or the wall
const CORNER := 0.6           # nor in the corners, where the trees and the tufts of grass are
const POSTS := [1.1, 1.9]     # the gate posts: wide enough for a bier and those who carry it

const PLACES := {
	"kubur": [[2.06, 2.05], [2.06, 1.0], [0.94, 1.0], [2.58, 2.05], [0.94, 2.05], [0.42, 2.05]],
	"kubur_cina": [[2.02, 1.72], [2.54, 1.72], [0.98, 1.72], [0.46, 1.72], [0.98, 0.5], [0.46, 0.5]],
	"kubur_india": [[2.02, 1.8], [2.58, 1.8], [0.98, 1.8], [2.02, 2.44], [2.58, 2.44], [0.42, 1.8], [0.98, 2.44], [0.42, 2.44]],
	"kubur_kadazan": [[2.02, 2.2], [2.02, 1.14], [0.98, 1.14], [2.56, 2.2], [0.98, 2.2], [0.44, 2.2]],
	"kubur_iban": [[2.02, 2.2], [2.02, 1.14], [0.98, 1.14], [2.56, 2.2], [0.98, 2.2], [0.44, 2.2]],
}
const OLD := {
	"kubur": [[0.42, 1.0], [2.58, 1.0]],
	"kubur_kadazan": [[0.44, 1.14], [2.56, 1.14]],
	"kubur_iban": [[0.44, 1.14], [2.56, 1.14]],
}
## The ground a grave takes, about its middle: [half its width, how far it reaches back, how far to the front].
const SIZE := {
	"kubur": [0.15, 0.31, 0.31],
	"kubur_cina": [0.22, 0.36, 0.24],
	"kubur_india": [0.14, 0.14, 0.14],
	"kubur_kadazan": [0.25, 0.34, 0.34],
	"kubur_iban": [0.25, 0.34, 0.34],
}
## How much higher than the grass the graves of a ground lie: the beds of stone of the Indian one (ModelsRest.india).
const BED := {"kubur_india": 0.013}
## How far in the procession walks, on the path (z).
const HEAD := {"kubur": 1.12, "kubur_cina": 1.5, "kubur_india": 1.6, "kubur_kadazan": 1.02, "kubur_iban": 1.02}

## Where each one stands at a burial, from the middle of the grave: (to the side, away from the camera). "A" and "B"
## are the two who dig, lower and fill, "kin" lets earth fall, "cl" leads the prayers, "f1" and "f2" are of the family.
const SPOTS := {"A": Vector2(-0.45, 0.0), "B": Vector2(0.3, 0.6), "kin": Vector2(-0.38, 0.78), "cl": Vector2(-0.04, 1.1), "f1": Vector2(0.48, 1.06), "f2": Vector2(-0.52, 1.22)}
const REACH := {"A": 0.5, "B": 0.55, "kin": 0.6, "cl": 0.9, "f1": 0.9, "f2": 0.9}   # how far from there they may be put
const CLOSE := ["A", "B", "kin"]   # these work at the grave: never far from it
## The family at a visit, likewise.
const VISIT := [Vector2(-0.04, 0.56), Vector2(0.44, 0.62), Vector2(-0.5, 0.66), Vector2(-0.5, 0.0)]

# ---------- the turn ----------

## The turn of a ground (0..3) from its angle.
static func turn_of(rot: float) -> int:
	return posmod(roundi(rot / (PI * 0.5)), 4)

## Toward which corner of the ground the camera is, in the ground's own frame: (1, 1) if it was not turned.
static func near(turn: int) -> Vector2:
	return [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][posmod(turn, 4)]

## The corners that can take something tall: the one the camera looks toward first, then the two at the sides (the
## one at the back of the ground before the one at its front). Never the corner the camera looks from; and in the
## Chinese cemetery not the back left one, where a grave lies on the upper terrace.
static func corners(turn: int, id := "") -> Array[Vector2]:
	var s := near(turn)
	var a := Vector2(-s.x, s.y)
	var b := Vector2(s.x, -s.y)
	var out: Array[Vector2] = [-s]
	out.append_array([a, b] if a.y < b.y else [b, a])
	if id == "kubur_cina":
		out.erase(Vector2(-1, -1))
	return out

## A point so far in from a corner (given as its two signs).
static func corner(c: Vector2, inset: float) -> Vector2:
	return Vector2(1.5, 1.5) + c * (1.5 - inset)

## The variant a ground is drawn with: its own look (0 or 1), and above it the turn (in fours, so that the variants
## 0 to 2 that every building may be asked for stay what they were).
static func variant(id: String, turn: int) -> int:
	return int(D.B[id].get("variant", 0)) % 2 + 4 * posmod(turn, 4)

static func turn_in(variant_: int) -> int:
	return (variant_ >> 2) & 3

## The corner where the hut of the Kadazan ground stands (it is at the back), and the corners of its trees.
static func hut_corner(turn: int) -> Vector2:
	for c in corners(turn):
		if c.y < 0.0:
			return c
	return Vector2(-1, -1)

## The back corner where the tree of the Indian ground stands, with the seat about its foot.
static func tree_corner(turn: int) -> Vector2:
	return hut_corner(turn)

# ---------- the ground ----------

## How high the ground is at a point (the Chinese cemetery lies on a slope).
static func lift(id: String, p: Vector2) -> float:
	if id != "kubur_cina" or p.y > 3.0 or p.y < 0.0 or p.x < 0.0 or p.x > 3.0:
		return 0.0
	var y := ModelsTown._hy(p.x, p.y) - 0.004
	if absf(p.x - 1.5) < 0.22:   # on the path: its steps
		for q: Array in STEPS:
			if absf(p.y - float(q[0])) <= float(q[1]) * 0.5:
				y = maxf(y, float(q[2]) + 0.015)
	return y

## The steps of the path up the Chinese cemetery: [z, how deep, how high] (ModelsTown._kubur_cina draws them).
const STEPS := [[2.45, 0.12, 0.07], [2.34, 0.14, 0.14], [1.8, 0.96, 0.2], [1.3, 0.12, 0.27], [1.19, 0.12, 0.34], [0.7, 0.9, 0.4]]

static func _box(x: float, z: float, hx: float, hz: float) -> Rect2:
	return Rect2(x - hx, z - hz, hx * 2.0, hz * 2.0)

## The ground one grave takes.
static func grave_rect(id: String, at: Vector2) -> Rect2:
	var s: Array = SIZE[id]
	return Rect2(at.x - float(s[0]), at.y - float(s[1]), float(s[0]) * 2.0, float(s[1]) + float(s[2]))

## What of the model stands on the ground, at this level and turn (the fence, the corners and the graves apart).
static func blocks(id: String, lvl: int, turn: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for q: Array in OLD.get(id, []):
		out.append(grave_rect(id, Vector2(q[0], q[1])).grow(0.04))
	match id:
		"kubur":
			if lvl >= 2:
				out.append(Rect2(1.12, 0.2, 0.76, 0.8))    # the wakaf and its step
			else:
				out.append(Rect2(1.2, 0.48, 0.6, 0.26))    # the bench
			out.append(_box(2.36, 0.44, 0.16, 0.16))       # the water jar
			out.append(_box(0.64, 0.44, 0.14, 0.14))       # pandan
			if lvl >= 3:
				for q: Array in LANTERNS["kubur"]:
					out.append(_box(q[0], q[1], 0.13, 0.13))
		"kubur_cina":
			out.append(Rect2(1.86, 0.14, 1.0, 0.94))       # the old tomb and the stones that end its wall
			out.append(_box(0.98, 2.62, 0.18, 0.18))       # the earth god's little house
			out.append(_box(2.42, 2.62, 0.15, 0.15))       # the urn where paper is burnt
			if lvl >= 3:
				out.append(Rect2(1.2, 0.1, 0.6, 0.64))     # the pavilion
				out.append(_box(2.1, 2.8, 0.1, 0.1))
				for q: Array in LANTERNS["kubur_cina"]:
					out.append(_box(q[0], q[1], 0.13, 0.13))
		"kubur_india":
			out.append(Rect2(0.8, 0.26, 1.4, 1.2))         # the platform, its pillars and its step
			var tx := corner(tree_corner(turn), 0.5).x
			out.append(_box(tx, 0.5, 0.34, 0.34))          # the tree and its seat
			out.append(_box(3.0 - tx, 0.5, 0.14, 0.14))    # the tulasi
			out.append(_box(3.0 - tx, 1.04, 0.3, 0.2))     # the water jar and the pots
			if lvl >= 3:
				out.append(_box(tx, 1.08, 0.3, 0.12))      # the bench
				for q: Array in LANTERNS["kubur_india"]:
					out.append(_box(q[0], q[1], 0.08, 0.08))
		"kubur_kadazan":
			out.append(Rect2(1.1, 0.24, 0.84, 0.4))        # the standing stones
			out.append(Rect2(1.32, 0.66, 0.36, 0.24))      # the slab before them
			if lvl >= 2:
				var hx := corner(hut_corner(turn), 0.585).x
				out.append(Rect2(hx - 0.42, 0.14, 0.84, 0.64))   # the hut to rest in
			if lvl >= 3:
				var gx := 3.0 - corner(hut_corner(turn), 0.9).x
				out.append(_box(gx, 0.42, 0.2, 0.1))       # the gong
				for q: Array in LANTERNS["kubur_kadazan"]:
					out.append(_box(q[0], q[1], 0.08, 0.08))
		"kubur_iban":
			out.append(Rect2(0.6, 0.0, 1.8, 0.44))         # the pandan along the edge of the forest
			if lvl >= 3:
				out.append(Rect2(1.3, 0.42, 0.4, 0.46))    # the carved post and the shelf
				for q: Array in LANTERNS["kubur_iban"]:
					out.append(_box(q[0], q[1], 0.08, 0.08))
	return out

## The lamps of the third level.
const LANTERNS := {
	"kubur": [[1.0, 0.4], [2.0, 0.4]],
	"kubur_cina": [[1.14, 2.78], [1.86, 2.78], [1.16, 1.14], [1.84, 1.14]],
	"kubur_india": [[0.98, 1.46], [2.02, 1.46]],
	"kubur_kadazan": [[1.16, 2.8], [1.84, 2.8]],
	"kubur_iban": [[1.14, 0.66], [1.86, 0.66]],
}

## Where the tufts of grass and the wild flowers of a ground grow: in its corners, where nobody stands.
static func tufts(id := "") -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		if id == "kubur_cina" and c == Vector2(-1, -1):
			continue
		out.append_array([corner(c, 0.2), corner(c, 0.2) + Vector2(-c.x * 0.14, 0.0)])
	return out

## Can somebody stand here, as far as the model goes? (The model is read in squares of a tenth of a tile, Solid: so
## is this.)
static func open(p: Vector2, bl: Array[Rect2]) -> bool:
	if p.x < IN or p.y < IN or p.x > 3.0 - IN or p.y > 3.0 - IN:
		return false
	if absf(p.x - 1.5) > 1.5 - CORNER and absf(p.y - 1.5) > 1.5 - CORNER:
		return false
	var cell := Rect2(floorf(p.x * 10.0) * 0.1 - 0.02, floorf(p.y * 10.0) * 0.1 - 0.02, 0.14, 0.14)
	for r in bl:
		if r.intersects(cell):
			return false
	return true

## Where one walks but nobody stands: the steps of the path up the Chinese cemetery, and their edges.
static func steep(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if id == "kubur_cina":
		out.append_array([Rect2(1.2, 0.2, 0.1, 2.3), Rect2(1.7, 0.2, 0.1, 2.3), Rect2(1.2, 2.2, 0.6, 0.4), Rect2(1.2, 1.1, 0.6, 0.3)])
	return out

## The direction toward the camera when it has come close, in the frame of a ground turned so.
static func cam(turn: int) -> Vector3:
	var s := near(turn)
	return Vector3(Later.of("cam").DIR.x * s.x, Later.of("cam").LOW_Y, Later.of("cam").DIR.z * s.y).normalized()

## Is a grave at this place of a ground seen from the camera, far off and as near as it comes for an event: does
## nothing of the model stand before it (a rail of the fence or the bar of a gate is not counted, a shelter, a tree
## or a stone is)? `grid`: the model as it was read (Solid).
static func seen(grid: Solid.Grid, id: String, turn: int, p: Vector2) -> bool:
	if grid == null or not grid.ready:
		return true
	var s := near(turn)
	var sz: Array = SIZE[id]
	for zoom: float in [Later.of("cam").FAR, Later.of("event_cam").BUILDING]:   # (from far off, and as the camera comes for the rite)
		var hid := 0
		var e: Vector3 = Later.of("event_cam")._dir(zoom)
		var dir := Vector3(e.x * s.x, e.y, e.z * s.y)
		for o: Vector2 in [Vector2.ZERO, Vector2(float(sz[0]) * 0.6, 0), Vector2(-float(sz[0]) * 0.6, 0), Vector2(0, float(sz[2]) * 0.6), Vector2(0, -float(sz[1]) * 0.6)]:
			for h: float in [0.09, 0.26]:
				var q := Vector3(p.x + o.x, lift(id, p + o) + h, p.y + o.y) + dir * 0.3
				var run := 0
				while q.y < Solid.TALL * Solid.SLICE and q.x >= 0.0 and q.z >= 0.0 and q.x < 3.0 and q.z < 3.0:
					if grid.bits[(int(q.z / Solid.CELL) + Solid.ROUND) * grid.gw + int(q.x / Solid.CELL) + Solid.ROUND] & (1 << int(q.y / Solid.SLICE)):
						run += 1
						if run >= 6:
							hid += 1
							break
					else:
						run = 0
					q += dir * 0.04
		if hid > 2:
			return false
	return true

## The places of a ground in the order in which they are taken: as they are listed, but those the camera sees
## first (a ground turned its back to the camera has its shelter before one or two of them).
static func order(id: String, turn: int, grid: Solid.Grid) -> Array[int]:
	var out: Array[int] = []
	var later: Array[int] = []
	var pl: Array = PLACES[id]
	for k in pl.size():
		if seen(grid, id, turn, Vector2(pl[k][0], pl[k][1])):
			out.append(k)
		else:
			later.append(k)
	out.append_array(later)
	return out

# ---------- a burial, a visit ----------

## Where everybody stands at the grave `at`. `others`: the ground the other graves take. `things`: where something
## is set down. `out`: may somebody stand at this place outside the fence (Callable(Vector2) -> bool)? `grid`: the
## model as it was read (Solid), if it has been: then nobody is put where the model leaves no room, and rather not
## behind something tall.
## Gives {"side", "rest", "across", "heap", "A" ... "f2", "rows": [...]}: places in the ground's frame; rest and heap
## from the middle of the grave; across: what is laid to rest waits lying across (in the strip of grass at the head
## or the foot of the grave, where there is no room beside it).
static func plan(id: String, lvl: int, turn: int, at: Vector2, others: Array[Rect2], things: Array, rows: int, out: Callable, pit := Vector2.ONE, grid: Solid.Grid = null) -> Dictionary:
	var side := near(turn)
	var bl := blocks(id, lvl, turn)
	bl.append_array(others)
	var d := {"side": side}
	# what waits beside the grave, and the earth: on the side the camera is on if there is room, else where there is
	var small := pit.y < 0.7   # (an urn, a jar: the opening is small, and so is what waits)
	var rw := 0.13 if small else 0.15
	var rl := 0.13 if small else 0.3
	var sz: Array = SIZE[id]
	var beside: Array = []   # [where, lying across]
	for s: float in [1.0, -1.0]:
		beside.append([Vector2((0.26 if small else 0.3) * side.x * s, 0.0), false])
	for s: float in [1.0, -1.0]:
		var far := float(sz[2 if s * side.y > 0.0 else 1]) + rw + 0.04
		for dx: float in [0.0, -0.1, 0.1, -0.2, 0.2, -0.3, 0.3]:
			beside.append([Vector2(dx * side.x, far * side.y * s), not small])
	d["rest"] = beside[0][0]
	d["across"] = false
	var lies := Rect2()
	for c: Array in beside:
		var q: Vector2 = c[0]
		var r := _box(at.x + q.x, at.y + q.y, rl if c[1] else rw, rw if c[1] else rl)
		if _fits(id, r, bl, grid):
			d["rest"] = q
			d["across"] = c[1]
			lies = r
			break
	d["rest_up"] = _top(id, lies) - lift(id, at) if lies.has_area() else 0.0
	# the earth is heaped at the end of the grave; where that is taken, as near as there is room (and where there is
	# little, a smaller heap, close to the fence)
	var half := ModelsBurial.PIT_D * pit.y * 0.5
	var dug := _box(at.x, at.y, ModelsBurial.PIT_W * pit.x * 0.5 + 0.04, half + 0.04)
	var hr := 0.14 if small else 0.19
	d["heap"] = Vector2(0.0, (half + 0.27) * side.y)
	d["heap_k"] = 1.0
	for k: float in [1.0, 0.78]:
		var first := Vector2(0.0, (half + (0.08 if k == 1.0 else 0.04) + hr * k) * side.y)
		var hc := 1e9
		for j in range(-19, 20):
			for i in range(-19, 20):
				var q := first + Vector2(i * 0.05, j * 0.05)
				var c := q.distance_to(first) + (0.2 if q.dot(side) < 0.0 else 0.0)   # (rather on the camera's side: it is low)
				if c >= hc or q.length() > 0.95:
					continue
				var r := _box(at.x + q.x, at.y + q.y, hr * k, hr * k)
				if r.intersects(dug.grow(-0.004)) or r.intersects(lies) or not _fits(id, r, bl, grid, 0.22 if k == 1.0 else 0.16):
					continue
				hc = c
				d["heap"] = q
				d["heap_k"] = k
		if hc < 1e9:
			break
	var hp: Vector2 = d["heap"]
	var earth: Array[Rect2] = [_box(at.x, at.y, ModelsBurial.PIT_W * 0.5 + 0.09, ModelsBurial.PIT_D * 0.5 + 0.09), grave_rect(id, at).grow(0.03),
		_box(at.x + hp.x, at.y + hp.y, 0.25 * float(d["heap_k"]), 0.25 * float(d["heap_k"])), lies.grow(0.03)]
	for t: Vector2 in things:
		earth.append(_box(t.x, t.y, 0.1, 0.1))
	earth.append_array(steep(id))
	var free := _free(id, turn, bl, earth, grid)
	var taken: Array[Vector2] = []
	for slot: String in SPOTS:
		var q: Vector2 = SPOTS[slot]
		var want := at + Vector2(q.x * side.x, -q.y * side.y)
		var p := _stand(free, want, at, side, taken, float(REACH[slot]), 0.85 if slot in CLOSE else 9.0, 0.4)
		if p == Vector2.INF:   # no room near: wherever there is, as near the grave as can be
			p = _stand(free, at, at, side, taken, 9.0, 9.0, 0.36)
		if p == Vector2.INF:   # (a crowded ground: shoulder to shoulder then)
			p = _stand(free, at, at, side, taken, 9.0, 9.0, 0.3)
		if p == Vector2.INF:
			p = want
		taken.append(p)
		d[slot] = p
	var back: Array = []
	var gate: Array = [Vector2(1.3, 2.66), Vector2(1.7, 2.66), Vector2(1.28, 3.3), Vector2(1.72, 3.3), Vector2(0.83, 3.3), Vector2(2.17, 3.3), Vector2(0.38, 3.32), Vector2(2.62, 3.32), Vector2(1.5, 3.7)]
	for k in rows:   # two rows behind the family; who finds no room stands at the gate, inside it or along the fence outside
		var q := Vector2(-0.75 + (k % 4) * 0.5 + (0.25 if k > 3 else 0.0), 1.68 + (k / 4) * 0.46)   # (a hat's width and more between any two)
		var p := _stand(free, at + Vector2(q.x * side.x, -q.y * side.y), at, side, taken, 0.95, 9.0, 0.44)
		if p == Vector2.INF:
			p = _stand(free, at, at, side, taken, 1.7, 9.0, 0.38)
		while p == Vector2.INF and not gate.is_empty():
			var c: Vector2 = gate.pop_front()
			if in_view(c - at, side) or not _clear(c, taken, 0.36):
				continue
			if c.y < 3.0 and not (open(c, bl) and (grid == null or not grid.ready or Solid.floor_at(grid, c.x, c.y, lift(id, c), UP) >= 0.0)):
				continue
			if c.y > 3.0 and not (out.is_valid() and out.call(c)):
				continue
			p = c
		if p == Vector2.INF and back.size() < 4:   # (a crowded ground: a few closer together, rather than next to nobody)
			p = _stand(free, at, at, side, taken, 1.7, 9.0, 0.3)
		if p != Vector2.INF:
			taken.append(p)
			back.append(p)
	d["rows"] = back
	return d

## The family at a later visit to the grave `at`: so many places.
static func visit(id: String, lvl: int, turn: int, at: Vector2, others: Array[Rect2], things: Array, n: int, held: Array = [], grid: Solid.Grid = null) -> Array:
	var side := near(turn)
	var bl := blocks(id, lvl, turn)
	bl.append_array(others)
	var earth: Array[Rect2] = [grave_rect(id, at).grow(0.06), grave_rect(id, at).grow(0.03)]
	for t: Vector2 in things:
		earth.append(_box(t.x, t.y, 0.1, 0.1))
	earth.append_array(steep(id))
	var free := _free(id, turn, bl, earth, grid)
	var taken: Array[Vector2] = []
	for h: Vector2 in held:
		taken.append(h)
	var l: Array = []
	for k in n:
		var q: Vector2 = VISIT[k % VISIT.size()]
		var p := _stand(free, at + Vector2(q.x * side.x, -q.y * side.y), at, side, taken, 0.8, 9.0, 0.4)
		if p == Vector2.INF:
			p = _stand(free, at, at, side, taken, 9.0, 9.0, 0.36)
		if p != Vector2.INF:
			taken.append(p)
			l.append(p)
	return l

const UP := 0.12              # the step somebody takes onto a stone of the path or a hump of the slope

## Is there room on the ground for something this large: clear of the fence, of the graves and of what stands in the
## ground, and on the level?
static func _fits(id: String, r: Rect2, bl: Array[Rect2], grid: Solid.Grid, edge := 0.22) -> bool:
	if r.position.x < edge or r.position.y < edge or r.end.x > 3.0 - edge or r.end.y > 3.0 - edge:
		return false
	var inner := r.grow(-0.004)
	for o in bl:
		if o.intersects(inner):
			return false
	var lo := 1e9
	var hi := -1e9
	for q: Vector2 in [r.get_center(), r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		var y := lift(id, q)
		lo = minf(lo, y)
		hi = maxf(hi, y)
		if grid != null and grid.ready and Solid.floor_at(grid, q.x, q.y, y, UP) < 0.0:
			return false
	return hi - lo < 0.06

## The highest ground under something lying there.
static func _top(id: String, r: Rect2) -> float:
	var hi := -1e9
	for q: Vector2 in [r.get_center(), r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		hi = maxf(hi, lift(id, q))
	return hi

const GRID := 0.07

## Every small square of the ground where somebody can stand: (x, z, 1 if it is behind something tall, seen from
## the camera).
static func _free(id: String, turn: int, bl: Array[Rect2], earth: Array[Rect2], grid: Solid.Grid) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := int(3.0 / GRID)
	var read := grid != null and grid.ready
	var dir := cam(turn)
	var walk: Array[Rect2] = bl.duplicate()   # one must be able to walk there from the gate: round the graves, this one too
	walk.append(earth[1])
	var reach := _reach(_walks(id, walk))
	for j in n:
		for i in n:
			var p := Vector2((i + 0.5) * GRID, (j + 0.5) * GRID)
			if not open(p, bl) or reach[clampi(floori(p.y * 10.0), 0, 29) * 30 + clampi(floori(p.x * 10.0), 0, 29)] == 0:
				continue
			var ok := true
			for r in earth:
				if r.has_point(p):
					ok = false
					break
			if not ok:
				continue
			var hid := 0.0
			if read:
				var y := lift(id, p)
				if Solid.floor_at(grid, p.x, p.y, y, UP) < 0.0:
					continue
				hid = float(Solid.hides(grid, p.x, p.y, y, dir))
			out.append(Vector3(p.x, p.y, hid))
	return out

static func _clear(p: Vector2, taken: Array[Vector2], gap: float) -> bool:
	for t in taken:
		if t.distance_squared_to(p) < gap * gap:
			return false
	return true

## Does somebody standing here stand between the camera and the grave? (As Burial.in_view; far off they do not.)
static func in_view(q: Vector2, side: Vector2) -> bool:
	return q.dot(side) > 0.25 and absf(q.x * side.y - q.y * side.x) < 0.9 and q.dot(side) < 2.2

## The free square nearest to `want`, not further from it than `reach`, nor further from the grave than `close`;
## rather on the far side of the grave than on the camera's, and rather not behind something tall. Vector2.INF:
## there is none.
static func _stand(free: PackedVector3Array, want: Vector2, at: Vector2, side: Vector2, taken: Array[Vector2], reach: float, close: float, gap: float) -> Vector2:
	var best := Vector2.INF
	var bc := 1e9
	for f in free:
		var p := Vector2(f.x, f.y)
		var c := p.distance_to(want)
		if c > reach or c >= bc:
			continue
		var q := p - at
		if q.length() > close or in_view(q, side):
			continue
		c += maxf(0.0, q.dot(side)) * 0.25 + f.z * 0.5
		if c < bc and _clear(p, taken, gap):
			bc = c
			best = p
	return best

# ---------- the ways ----------

static var _net: AStarGrid2D     # the ground in squares of a tenth of a tile: where one can walk
static var _net_key := ""

## The squares of a ground one can walk on: not the fence (but the gate), a grave, or what stands there.
static func _walks(id: String, bl: Array[Rect2]) -> AStarGrid2D:
	var key := "%s/%d" % [id, bl.hash()]
	if key == _net_key and _net != null:
		return _net
	var a := AStarGrid2D.new()
	a.region = Rect2i(0, 0, 30, 30)
	a.cell_size = Vector2(0.1, 0.1)
	a.offset = Vector2(0.05, 0.05)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for j in 30:
		for i in 30:
			var shut := i < 2 or j < 2 or i > 27 or (j > 27 and (i < 12 or i > 17))
			if not shut:
				var p := Vector2(i * 0.1 + 0.05, j * 0.1 + 0.05)   # (whatever lies in a free square is then clear of them all)
				for r in bl:
					if r.grow(0.05).has_point(p):
						shut = true
						break
			if shut:
				a.set_point_solid(Vector2i(i, j))
	_net = a
	_net_key = key
	return a

## The squares that can be reached from the gate (1: yes), by row.
static func _reach(net: AStarGrid2D) -> PackedByteArray:
	var seen_ := PackedByteArray()
	seen_.resize(900)
	var todo: Array[Vector2i] = [Vector2i(15, 27)]
	seen_[27 * 30 + 15] = 1
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x > 29 or n.y > 29 or seen_[n.y * 30 + n.x] == 1 or net.is_point_solid(n):
				continue
			seen_[n.y * 30 + n.x] = 1
			todo.append(n)
	return seen_

## Is the straight line between two points of the ground free to walk?
static func _straight(net: AStarGrid2D, a: Vector2, b: Vector2, ends: Array[Vector2i]) -> bool:
	var n := maxi(1, int(a.distance_to(b) / 0.04))
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		var c := Vector2i(clampi(floori(p.x * 10.0), 0, 29), clampi(floori(p.y * 10.0), 0, 29))
		if net.is_point_solid(c) and not c in ends:
			return false
	return true

## The points between a and b (without them) of a way inside the ground: round the graves and what stands there,
## along the strips of grass and the path.
static func way(id: String, a: Vector2, b: Vector2, bl: Array[Rect2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var net := _walks(id, bl)
	var ca := Vector2i(clampi(floori(a.x * 10.0), 0, 29), clampi(floori(a.y * 10.0), 0, 29))
	var cb := Vector2i(clampi(floori(b.x * 10.0), 0, 29), clampi(floori(b.y * 10.0), 0, 29))
	var ends: Array[Vector2i] = [ca, cb]
	if ca == cb or _straight(net, a, b, ends):
		return out
	var sa := net.is_point_solid(ca)
	var sb := net.is_point_solid(cb)
	net.set_point_solid(ca, false)
	net.set_point_solid(cb, false)
	var pts := net.get_point_path(ca, cb)
	net.set_point_solid(ca, sa)
	net.set_point_solid(cb, sb)
	if pts.size() < 3:
		return out
	pts[0] = a
	pts[pts.size() - 1] = b
	var k := 0   # straight on for as long as nothing is in the way
	while k < pts.size() - 1:
		var n := k + 1
		while n < pts.size() - 1 and _straight(net, pts[k], pts[n + 1], ends):
			n += 1
		if n < pts.size() - 1:
			out.append(pts[n])
		k = n
	return out

## Sets somebody on the way to a place inside a burial ground (Festival.send): from outside, along the kampung's
## paths to the gate and in through it; then along the strips of grass, never across a grave. `graves`: the ground
## the graves take. False: there is no coming in by the gate (something stands before it), and nothing was done.
static func send(f, p, v, from: Vector2, graves: Array[Rect2]) -> bool:
	var g = f.g
	var u = p.u
	var id = v.b.id
	var here = f._local(v, from)
	var to = f._local(v, p.goal)
	if not Rect2(0.1, 0.1, 2.8, 2.8).has_point(here):
		var gate = v.at(1.5, 3.42)
		if not f.free_at(gate):
			return false
		var a := Vector2i(floori(from.x), floori(from.y))
		var b := Vector2i(floori(gate.x), floori(gate.y))
		var land := Rect2i(0, 0, Later.of("terrain").N, Later.of("terrain").N)
		if a != b and land.has_point(a) and land.has_point(b) and not g.grid.is_point_solid(b) and not g.grid.is_point_solid(a):
			var pts = g.grid.get_point_path(a, b)
			for k in range(1, pts.size() - 1):
				u.path.append(pts[k] + Vector2(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2)))
			if Later.of("gorge").on and pts.is_empty() and Later.of("gorge").between(from, gate):   # (over the bridges all the same)
				pts = Later.of("gorge").way(g.terrain, g.grid, a, b)
				for k in range(1, pts.size() - 1):
					u.path.append(pts[k])
		var jx := randf_range(-0.15, 0.15)
		u.path.append(v.at(1.5 + jx, 3.4))
		here = Vector2(1.5 + jx, 2.7)
		u.path.append(v.at(here.x, here.y))
	var bl := blocks(id, v.b.lvl, turn_of(v.rot))
	bl.append_array(graves)
	for q in way(id, here, to, bl):
		u.path.append(v.at(q.x, q.y))
	u.path.append(p.goal)
	return true

## The way out for somebody who is inside a burial ground: along the strips of grass to the path and out by the gate,
## never across a grave or over the wall. Empty: they are not in one, there is no going out by the gate (something
## stands before it), or `dest` is in the same ground. The last point is the place outside the gate.
static func leave(g, from: Vector2, dest: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var b = g.occ.get(Vector2i(floori(from.x), floori(from.y)))
	if b == null or not D.GRAVES.has(b.id) or g.fest == null or g.occ.get(Vector2i(floori(dest.x), floori(dest.y))) == b:
		return out
	var v = g.fest.of(b)
	var gate = v.at(1.5, 3.42)
	if not g.fest.free_at(gate):
		return out
	var here = g.fest._local(v, from)
	var bl := blocks(b.id, b.lvl, turn_of(v.rot))
	bl.append_array(g.fest.events.in_ground(v))
	for q in way(b.id, here, Vector2(1.5, 2.7), bl):
		out.append(v.at(q.x, q.y))
	out.append(v.at(1.5, 2.7))
	out.append(gate)
	return out
