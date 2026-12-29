class_name ReviewSmall
extends RefCounted
## The small animals (SmallLife), looked at.
##   --small=<kind>            that kind out and under the camera, for a picture (--zoom, --t and --wait as usual)
##   --small=<kind>,strip      six moments of it side by side in the file of --shot (--every=<seconds between two>,
##                             --near=<cell>: somebody comes walking close from that cell on)
##   --check=smalllife         see check()

static func _wait(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

## Somebody who is not there, walking past p: what the animals take for a person (SmallLife looks people up in _cells).
static func ghost(life: SmallLife, p: Vector2) -> void:
	life._scan_t = 1e9   # nobody else is looked for meanwhile
	life._cells.clear()
	var u := Agents.Unit.new()
	u.pos = p
	u.vel = 1.0
	life._cells[Vector2i(floori(p.x * 0.5), floori(p.y * 0.5))] = [u]

static func no_ghost(life: SmallLife) -> void:
	life._cells.clear()
	life._scan_t = 0.0

## The middle of where a band is now (its first place, when none of it shows).
static func middle(life: SmallLife, band: SmallLife.Band) -> Vector3:
	var pl := life._places(band)
	if pl.is_empty():
		return life._spot_mid(band, maxi(band.at, 0)) if not band.spots.is_empty() else Vector3.INF
	var mid := Vector3.ZERO
	for p in pl:
		mid += p
	return mid / pl.size()

## The camera on a point, also one up on a roof or in the air.
static func look(m: Node, at: Vector3) -> void:
	m.rig.refresh()
	var d: Vector3 = m.rig.dir()
	m.rig.target = Vector3(at.x, 0, at.z) - Vector3(d.x, 0, d.z) * (maxf(at.y, 0.0) / maxf(d.y, 0.1))
	m.rig._has_goal = false
	m.rig.refresh()

static func stage(m: Node, what: String) -> void:
	var life: SmallLife = m.small
	var ids := what.get_slice(",", 0).split("+")
	var strips := what.get_slice(",", 1) == "strip"
	for id: String in ids:
		if life == null or not life.bands.has(id):
			print("bad: no such small animal: ", id)
			continue
		var band: SmallLife.Band = life.bands[id]
		life.hold = PackedStringArray([id])
		life._cast_t = 0.0
		no_ghost(life)
		RenderingServer.render_loop_enabled = false
		await _wait(m, 30)
		if band.spots.is_empty():
			print("SMALL %s has no place on this land" % id)
			continue
		for k in 900:   # until it has come in
			if not life._places(band).is_empty() and band.state != "up":
				break
			await m.get_tree().process_frame
		var at := middle(life, band)
		m.rig.zoom = float(m.arg("zoom", "3.4"))
		look(m, at)
		print("SMALL %s at %.1f,%.1f: %s" % [id, at.x, at.z, band.state])
		if strips:
			await strip(m, band, m.arg("shot").replace(".png", "-%s.png" % id) if ids.size() > 1 else m.arg("shot"))
	if strips:
		m.get_tree().quit()

static func strip(m: Node, band: SmallLife.Band, file: String) -> void:
	var life: SmallLife = m.small
	var every := float(m.arg("every", "1.5"))
	var near := int(m.arg("near", "99"))
	var cell := Vector2i(480, 380)
	var out := Image.create(cell.x * 3, cell.y * 2, false, Image.FORMAT_RGB8)
	m.ui.visible = false
	for k in 6:
		RenderingServer.render_loop_enabled = false
		var at := middle(life, band)
		if k == near and at != Vector3.INF:
			ghost(life, Vector2(at.x + 0.25, at.z + 0.2))
			band.t = 99.0   # (long enough at rest to mind it)
		await m.get_tree().create_timer(every if k > 0 else 0.3, true, false, true).timeout
		at = middle(life, band)
		if at != Vector3.INF:
			look(m, at)
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var size := Vector2i(mini(im.get_width(), int(cell.x * 1.5)), mini(im.get_height(), int(cell.y * 1.5)))
		im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
		im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((k % 3) * cell.x, (k / 3) * cell.y))
		print("  cell %d: %s %s %s" % [k, band.state, band.what, band.did])
	out.save_png(file)

static func check(m: Node) -> void:
	print("bad: the check is not written yet")
