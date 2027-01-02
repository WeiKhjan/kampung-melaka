class_name Woods
extends RefCounted
## Which tree a Lumber Camp fells next: the nearest one on its own side of the water, however far off it stands.
##
## Nearest is meant as the crow flies, with what the way round a river, a gorge or a rock adds to it: a tree on the far
## bank comes after one that is a little farther off but on this side, and one that nobody can walk to never comes at all.
##
## The land is looked over once for a place a camp stands on (or is being held over): every trunk that can be reached, in
## the order they will be felled. After that the next one is simply the first in the row that still stands. `from` is
## where the row begins that is not felled yet, and it only goes back when something has changed there: a tree has grown, a
## neighbour has been felled, a house is gone (Terrain.turned). So a camp with no tree left costs nothing while it waits.

const WADE := 4          # tiles: round a pool or a rock one walks without thinking; only what a way round is longer than this counts
const LOOK := 20         # steps: so far round a camp in hand the land is looked over first
const KEEP := 16         # so many places are kept in mind (more than there can be camps; those of camps that have moved are among them)

class Row:
	var order := PackedInt32Array()    # tile numbers of the trunks that can be reached, the next one first
	var far := PackedFloat64Array()    # how far each of them is
	var rank := PackedInt32Array()     # tile number -> its place in `order`, -1: no trunk, or none that can be reached
	var steps := PackedInt32Array()    # tile number -> tiles to walk from the camp, -1: no way there
	var from := 0                      # all before this one are down, or have no room for the axe

var g: Game
var _land := PackedByteArray()         # where one can walk (Terrain.walk_map), as it was when the rows were made
var _trunks := 0
var _rows := {}                        # Vector4i(tile, width, depth) -> Row
var _held := Vector4i(-9, -9, 0, 0)    # where a camp is being held over the land, and its row
var _held_row: Row
var tried := 0                         # trunks looked at so far, over and over (for the check)

func _init(game: Game) -> void:
	g = game

## The ground has been looked over again (Game._refresh_grid): a new bridge or boat opens new land.
func ground(open: PackedByteArray) -> void:
	if open != _land:
		_land = open
		_forget()

func _forget() -> void:
	_rows.clear()
	_held_row = null

func _row(at: Vector4i, held := false) -> Row:
	if _trunks != g.terrain._timber.size():
		_trunks = g.terrain._timber.size()
		_forget()
	if _land.is_empty():
		_land = g.terrain.walk_map()
	_look_again()
	if _rows.has(at):
		return _rows[at]
	if held:
		if _held_row == null or _held != at:
			_held = at
			_held_row = _make(at, LOOK)   # (at every step of the finger: the land close by will do, as a rule)
			if _first(_held_row, {}) < 0 or _held_row.far[_held_row.from] > (LOOK - WADE) / 1.5:   # (a tree that takes more steps than that is farther off than this, whatever the way: see `far`)
				_held_row = _make(at)
		return _held_row
	if _rows.size() >= KEEP:
		_rows.clear()
	_rows[at] = _make(at)
	return _rows[at]

## What has changed since somebody last asked: there, and beside it, the rows are looked through once more.
func _look_again() -> void:
	var turned: PackedInt32Array = g.terrain.turned
	if turned.is_empty():
		return
	for r: Row in _rows.values() + ([_held_row] if _held_row != null else []):
		if turned.size() > 64:
			r.from = 0
			continue
		for key in turned:
			for d: int in [0, 1, -1, Terrain.N, -Terrain.N]:
				var k := key + d
				if k >= 0 and k < r.rank.size() and r.rank[k] >= 0:
					r.from = mini(r.from, r.rank[k])
	g.terrain.turned = PackedInt32Array()

## `most`: no farther than so many steps.
func _make(at: Vector4i, most := 9999) -> Row:
	const N := Terrain.N
	var r := Row.new()
	r.steps.resize(N * N)
	r.steps.fill(-1)
	r.rank.resize(N * N)
	r.rank.fill(-1)
	var todo := PackedInt32Array()
	todo.resize(N * N)
	var n := 0
	for j in range(at.y, at.y + at.w):
		for i in range(at.x, at.x + at.z):
			if i >= 0 and j >= 0 and i < N and j < N:
				r.steps[j * N + i] = 0
				todo[n] = j * N + i
				n += 1
	var k := 0
	while k < n:
		var key := todo[k]
		k += 1
		var s := r.steps[key] + 1
		if s > most:
			break
		var x := key % N
		if x > 0 and _land[key - 1] == 1 and r.steps[key - 1] < 0:
			r.steps[key - 1] = s
			todo[n] = key - 1
			n += 1
		if x < N - 1 and _land[key + 1] == 1 and r.steps[key + 1] < 0:
			r.steps[key + 1] = s
			todo[n] = key + 1
			n += 1
		if key >= N and _land[key - N] == 1 and r.steps[key - N] < 0:
			r.steps[key - N] = s
			todo[n] = key - N
			n += 1
		if key < N * N - N and _land[key + N] == 1 and r.steps[key + N] < 0:
			r.steps[key + N] = s
			todo[n] = key + N
			n += 1
	# the trunks by how far they are (and of two as far off the one in the upper row, as it always was): one number each, which sorts fast
	var c := Vector2(at.x + at.z * 0.5, at.y + at.w * 0.5)
	var row := PackedInt64Array()
	for q in n:
		var key := todo[q]
		if not g.terrain._timber.has(key):
			continue
		var x := key % N
		@warning_ignore("integer_division")
		var y := key / N
		var plain := maxi(0, maxi(at.x - x, x - at.x - at.z + 1)) + maxi(0, maxi(at.y - y, y - at.y - at.w + 1))
		var d := Vector2(x + 0.5, y + 0.5).distance_to(c) + maxi(0, r.steps[key] - plain - WADE)
		row.append((int(d * 1048576.0) << 12) | key)
	row.sort()
	r.order.resize(row.size())
	r.far.resize(row.size())
	for e in row.size():
		r.order[e] = row[e] & 4095
		r.far[e] = float(row[e] >> 12) / 1048576.0
		r.rank[r.order[e]] = e
	return r

static func _at(b) -> Vector4i:
	return Vector4i(b.i, b.j, b.w(), b.d())

static func _tile(key: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(key % Terrain.N, key / Terrain.N)

## Can it be felled now: a trunk, and room beside it for somebody with an axe?
func _stands(t: Vector2i) -> bool:
	return g.terrain.has_trunk(t.x, t.y) and g.tree_stand(t, 0).x >= 0

## The place in the row of the next tree, or -1. `skip`: tiles somebody else is at.
func _first(r: Row, skip: Dictionary) -> int:
	var all := true   # nothing stands in the row so far
	for e in range(r.from, r.order.size()):
		var t := _tile(r.order[e])
		tried += 1
		if not _stands(t):
			if all:
				r.from = e + 1
			continue
		if not skip.has(t):
			return e
		all = false
	return -1

## The tree this camp fells next; (-1, -1) if there is none left that one could walk to. Land the player has marked comes first.
func next(b: Game.Bld, skip := {}) -> Vector2i:
	var r := _row(_at(b))
	var mine := b.tree.x >= 0 and not skip.has(b.tree) and r.rank[b.tree.y * Terrain.N + b.tree.x] >= 0 and _stands(b.tree)
	if mine and g.marked.has(b.tree):
		return b.tree
	var best := Vector2i(-1, -1)
	var bd := 1e9
	for t: Vector2i in g.marked:
		var e := r.rank[t.y * Terrain.N + t.x]
		if e < r.from:   # (no trunk, no way there, or down already)
			continue
		var d := r.far[e] - (HALF_CUT if g.tree_hp.has(t) else 0.0)
		if d < bd and not skip.has(t) and _stands(t):
			bd = d
			best = t
	if best.x >= 0 or mine:
		return best if best.x >= 0 else b.tree
	var k := _first(r, skip)
	if k < 0:
		return best
	best = _tile(r.order[k])
	bd = r.far[k] - (HALF_CUT if g.tree_hp.has(best) else 0.0)
	for t: Vector2i in g.tree_hp:   # a tree that is half cut is finished first, when it is about as near
		var e := r.rank[t.y * Terrain.N + t.x]
		if e < 0 or skip.has(t):
			continue
		var d := r.far[e] - HALF_CUT
		if (d < bd or (d == bd and (t.y < best.y or (t.y == best.y and t.x < best.x)))) and _stands(t):
			bd = d
			best = t
	return best

const HALF_CUT := 1.5

## How many tiles it is from the edge of a camp that would stand there to its first tree; -1 if there is none.
func nearest(i: int, j: int, w: int, d: int) -> int:
	var r := _row(Vector4i(i, j, w, d), true)
	var k := _first(r, {})
	return maxi(1, roundi(r.far[k] - w * 0.5)) if k >= 0 else -1

## Is there a way from the camp to this tile?
func reaches(b: Game.Bld, t: Vector2i) -> bool:
	return _row(_at(b)).steps[t.y * Terrain.N + t.x] >= 0

## Is this tree close by the camp? If not, the camp is nothing they pass on their way with a load.
func at_hand(b: Game.Bld, t: Vector2i) -> bool:
	return Vector2(t.x + 0.5, t.y + 0.5).distance_to(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)) <= D.CHOP_RANGE
