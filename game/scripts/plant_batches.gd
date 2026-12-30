extends RefCounted
## Share one MultiMesh per plant variant. Godot culls a MultiMesh as a whole, so
## keep only the cells in view (including their shadows) in its visible prefix.
## A pan only moves the plants along the edges that entered or left the view.

const CELL := 2.5
const PAN := 0.25  # tiles of camera or zoom movement between scans
const SUN := 0.025  # projected shadow movement per tile of height

class Batch:
	var mm: MultiMesh
	var transforms: Array
	var colors: Array
	var slot := PackedInt32Array()  # stable plant index -> GPU slot
	var order := PackedInt32Array() # GPU slot -> stable plant index
	var count: int
	var shape: AABB
	var seen := true   # one of them stands in the picture itself, not only near it for the sake of its shadow

	func _init(mesh: MultiMesh, xs: Array, tints: Array) -> void:
		mm = mesh
		transforms = xs
		colors = tints
		count = xs.size()
		slot = PackedInt32Array(range(count))
		order = slot.duplicate()

	func place(i: int, at: int) -> void:
		slot[i] = at
		order[at] = i
		mm.set_instance_transform(at, transforms[i])
		mm.set_instance_color(at, colors[i])

	# Fill a vacated slot with the last visible plant. The tile indices stay fixed.
	func show(i: int, on: bool) -> void:
		if on:
			place(i, count)
			count += 1
		else:
			count -= 1
			if slot[i] != count:
				place(order[count], slot[i])
			slot[i] = -1

	func show_group(ids: PackedInt32Array, on: bool) -> void:
		for i in ids:
			if (transforms[i] as Transform3D).basis.x != Vector3.ZERO:
				show(i, on)
		mm.visible_instance_count = count

class Cell:
	var bounds: AABB
	var groups := {}   # batch -> indices
	var shown := true

	func show(on: bool) -> void:
		if on == shown:
			return
		shown = on
		for batch: Batch in groups:
			batch.show_group(groups[batch], on)

var grid := CELL   # how large a cell is, in tiles
var also: Array = []   # another camera that looks: [where, which way, how wide (a tangent), how far] (Terrain.also)
var again := false     # ...has come or gone: look at every cell once more
var changed := false   # which plants are seen has changed (is_seen): set by update, taken back by whoever has looked
var _batches := {}
var _cells := {}
var _last := Transform3D()
var _half := Vector2.ZERO
var _shadow := Vector2.ZERO

func _cell_key(xf: Transform3D) -> Vector2i:
	return Vector2i(int(xf.origin.x / grid), int(xf.origin.z / grid))

func add(mm: MultiMesh, far_mesh: Mesh, xs: Array, tints: Array) -> void:
	var batch := Batch.new(mm, xs, tints)
	_batches[mm] = batch
	var shape := mm.mesh.get_aabb().expand(Vector3.ZERO)
	if far_mesh:
		shape = shape.merge(far_mesh.get_aabb())
	batch.shape = shape
	# Include the overshoot of the regrowth tween and leaf movement in gusts.
	shape = shape.merge(Transform3D.IDENTITY.scaled(Vector3.ONE * 1.11) * shape)
	for i in xs.size():
		var xf: Transform3D = xs[i]
		var key := _cell_key(xf)
		var box := (xf * shape).grow(0.4 * xf.basis.x.length())
		if not _cells.has(key):
			_cells[key] = Cell.new()
			_cells[key].bounds = box
		var cell: Cell = _cells[key]
		cell.bounds = cell.bounds.merge(box)
		if not cell.groups.has(batch):
			cell.groups[batch] = PackedInt32Array()
		cell.groups[batch].append(i)
	for i in xs.size():   # one that is not there yet takes no room in the draw
		if (xs[i] as Transform3D).basis.x == Vector3.ZERO:
			batch.show(i, false)
	mm.visible_instance_count = batch.count

## The selection outline needs the current transform even when the plant has no GPU slot.
func plant_transform(mm: MultiMesh, i: int) -> Transform3D:
	var batch: Batch = _batches[mm]
	return batch.transforms[i]

## A building, axe or regrowth can change a plant even while it is off screen.
func move(mm: MultiMesh, i: int, xf: Transform3D) -> void:
	var batch: Batch = _batches[mm]
	batch.transforms[i] = xf
	# Zero scale means the plant was cleared. Omit it from the draw entirely.
	var shown := xf.basis.x != Vector3.ZERO and (_cells[_cell_key(xf)] as Cell).shown
	if shown != (batch.slot[i] >= 0):
		batch.show(i, shown)
		mm.visible_instance_count = batch.count
	elif shown:
		mm.set_instance_transform(batch.slot[i], xf)

## A patch of turf on ground that has become another (Turf.refresh).
func tint(mm: MultiMesh, i: int, c: Color) -> void:
	var batch: Batch = _batches[mm]
	batch.colors[i] = c
	if batch.slot[i] >= 0:
		mm.set_instance_color(batch.slot[i], c)

## Whether any plant of this kind is in the picture.
func is_seen(mm: MultiMesh) -> bool:
	return (_batches[mm] as Batch).seen

func _see(seen: Dictionary, all := false) -> void:
	for batch: Batch in _batches.values():
		var on := all or seen.has(batch)
		if on != batch.seen:
			batch.seen = on
			changed = true

## Whether one of these plants of a batch is in the picture, or about to come into it.
func _one_in(batch: Batch, ids: PackedInt32Array, view: Transform3D, half: Vector2) -> bool:
	for i in ids:
		var xf: Transform3D = batch.transforms[i]
		var size := xf.basis.y.length()
		if size > 0.0:
			var to := xf * batch.shape.get_center() - view.origin
			var r := batch.shape.size * (0.5 * size)
			if absf(to.dot(view.basis.x)) < half.x + maxf(r.x, r.z) + PAN and absf(to.dot(view.basis.y)) < half.y + r.y + maxf(r.x, r.z) * 0.6 + PAN:
				return true
	return false

func update(cam: Camera3D, sun: DirectionalLight3D, floor_y: float) -> void:
	if not cam or cam.projection != Camera3D.PROJECTION_ORTHOGONAL or not sun or sun.global_basis.z.y <= 0.0:
		if _half != Vector2.ZERO:
			for cell: Cell in _cells.values():
				cell.show(true)
			_see({}, true)
			_half = Vector2.ZERO
		return
	var view := cam.get_camera_transform()
	var x := view.basis.x
	var y := view.basis.y
	var size := cam.get_viewport().get_visible_rect().size
	var half := size * (0.5 * cam.size / (size.y if cam.keep_aspect == Camera3D.KEEP_HEIGHT else size.x))
	var cast := -sun.global_basis.z / sun.global_basis.z.y if sun.shadow_enabled else Vector3.ZERO
	var shadow := Vector2(cast.dot(x), cast.dot(y))
	# Pad by the movement allowed between scans, including the changing sun angle.
	if not again and view.basis.is_equal_approx(_last.basis) and view.origin.distance_to(_last.origin) + half.distance_to(_half) < PAN and shadow.distance_to(_shadow) < SUN:
		return
	again = false
	_last = view
	_half = half
	_shadow = shadow
	var across := shadow.orthogonal().normalized()
	var axis := (x * across.x + y * across.y).abs()
	var margin := across.abs().dot(half)
	# Projection of the box's vertical axis after its shadow reaches the slab.
	var vertical := Vector2(x.y, y.y)
	var spread := (vertical + shadow).abs() - vertical.abs()
	var seen := {}
	for cell: Cell in _cells.values():
		if not also.is_empty() and _also(cell.bounds):
			cell.show(true)
			seen.merge(cell.groups)
			continue
		var extent := cell.bounds.size * 0.5
		var offset := cell.bounds.get_center() - view.origin
		var height := cell.bounds.end.y - floor_y
		var center := Vector2(offset.dot(x), offset.dot(y))
		var pad := PAN + SUN * height
		# Test the axis across the shadow too. Long diagonal shadows easily miss the view.
		if absf(center.dot(across)) > margin + axis.dot(extent) + pad:
			cell.show(false)
			continue
		var radius := Vector2(x.abs().dot(extent), y.abs().dot(extent)) + half + Vector2.ONE * pad
		if absf(center.x) < radius.x and absf(center.y) < radius.y:
			for batch: Batch in cell.groups:
				if not seen.has(batch) and _one_in(batch, cell.groups[batch], view, half):
					seen[batch] = true
		# All possible shadow receivers lie between the box and its projection on the floor.
		var end := center + shadow * (height - extent.y)
		var reach := radius + spread * extent.y
		var lo := (center - radius).min(end - reach)
		var hi := (center + radius).max(end + reach)
		cell.show(lo.x <= 0.0 and hi.x >= 0.0 and lo.y <= 0.0 and hi.y >= 0.0)
	_see(seen)

func _also(box: AABB) -> bool:
	var to: Vector3 = box.get_center() - also[0]
	var deep: float = to.dot(also[1])
	var r := box.size.length() * 0.5
	return deep > -r and deep < float(also[3]) and (to - (also[1] as Vector3) * deep).length() < deep * float(also[2]) + r + 1.0
