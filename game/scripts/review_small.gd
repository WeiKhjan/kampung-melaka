class_name ReviewSmall
extends RefCounted
## The small animals (SmallLife), looked at.
##   --small=<kind>            that kind out and under the camera, for a picture (--zoom, --t and --wait as usual)
##   --small=<kind>[+<kind>..],strip   six moments of each side by side, in <shot>-<kind>.png: each a new thing it
##                             does, and from cell --near (4) on with somebody close ("all": every kind this land has)
##   --small=tour              the usual camera by day, at dusk and at night, into <shot>-day.png and so on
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
	_due(life)

## Every kind takes its step at the next _process: out of the picture they move in longer steps, and whether one is
## where it may be beside somebody who has just come is asked after its step, not before it.
static func _due(life: SmallLife) -> void:
	for id: String in life.bands:
		(life.bands[id] as SmallLife.Band).lag = SmallLife.COARSE

## A place beside one of a band for somebody to come to: a short step from it, and not on top of another of them
## (people walk up to animals, they do not drop onto them).
static func _beside(life: SmallLife, band: SmallLife.Band, at: Vector3) -> Vector2:
	for k in 8:
		var q := Vector2(at.x, at.z) + Vector2.from_angle(0.69 + k * TAU / 8.0) * 0.285
		var ok := true
		for p in life._places(band):
			if Vector2(p.x, p.z).distance_to(q) < 0.22:
				ok = false
		if ok:
			return q
	return Vector2(at.x + 0.22, at.z + 0.18)

static func no_ghost(life: SmallLife) -> void:
	life._cells.clear()
	life._scan_t = 0.0

## The middle of where a band is now (its first place, when none of it shows).
static func middle(life: SmallLife, band: SmallLife.Band) -> Vector3:
	var pl := life._places(band)
	if pl.is_empty():
		return life._spot_mid(band, maxi(band.at, 0)) if not band.spots.is_empty() else Vector3.INF
	var mid := Vector3.ZERO   # (of those that are together with the first: two on different trees have no middle worth looking at)
	var n := 0
	for p in pl:
		if p.distance_to(pl[0]) < 1.3:
			mid += p
			n += 1
	return mid / n

## The camera on a point, also one up on a roof or in the air.
static func look(m: Node, at: Vector3) -> void:
	m.rig.refresh()
	var d: Vector3 = m.rig.dir()
	m.rig.target = Vector3(at.x, 0, at.z) - Vector3(d.x, 0, d.z) * (maxf(at.y, 0.0) / maxf(d.y, 0.1))
	m.rig._has_goal = false
	m.rig.refresh()

## How close the camera goes for a strip of each kind (those not named: 3).
const ZOOM := {"pepatung": 1.6, "ketam": 1.8, "belacak": 1.5, "tupai": 2.0, "enggang": 7.0, "kelawar": 7.0, "kelip": 5.0, "ibu_ayam": 2.0,
	"ikan": 2.4, "raja_udang": 2.0, "layang": 3.0, "tekukur": 2.2, "bangau": 2.6, "itik": 2.2}

static func stage(m: Node, what: String) -> void:
	var life: SmallLife = m.small
	if life == null:
		print("bad: no small life here")
		return
	if what == "tour":
		await tour(m)
		return
	var ids := what.get_slice(",", 0).split("+")
	if ids[0] == "all":
		ids = PackedStringArray(SmallLife.KINDS.keys())
	var strips := what.get_slice(",", 1) == "strip"
	for b in m.game.blds:   # (ripe rice, for the munias)
		if b.id == "sawah" and "pipit" in ids:
			b.prog = 0.88
			Paddy.update(b)
	for id: String in ids:
		if id == "kucing":
			await cats(m, m.arg("shot").replace(".png", "-kucing.png"))
			continue
		if not life.bands.has(id):
			print("bad: no such small animal: ", id)
			continue
		var band: SmallLife.Band = life.bands[id]
		if strips and FileAccess.file_exists(m.arg("shot").replace(".png", "-%s.png" % id)):
			continue   # (made in an earlier go of this run)
		RenderingServer.render_loop_enabled = false
		if id == "pipit":   # (ripe rice now: the fields have gone on growing and been cut since the picture began)
			for b in m.game.blds:
				if b.id == "sawah":
					b.prog = 0.88
					Paddy.update(b)
		if m.arg("t") == "":
			m.sky.t = float(WHEN.get(id, 0.3))
		await _wait(m, 20)
		life._survey_built()
		if band.spots.is_empty() or (SmallLife.KINDS[id].has("sites") and not Terrain.site_id in (SmallLife.KINDS[id]["sites"] as Array)):
			print("SMALL %s has no place on this land" % id)
			continue
		life.set_process(false)
		life.hold = PackedStringArray([id])
		life._cast_t = 0.0
		no_ghost(life)
		life._scan_people()
		life._scan_t = 1e9
		band.did.clear()
		m.rig.zoom = float(m.arg("zoom", str(ZOOM.get(id, 2.4))))
		look(m, life._spot_mid(band, 0))   # (they come out where the picture is, if they can)
		for k in 4500:   # until it has come in
			life._process(DT)
			if not life._places(band).is_empty() and band.state != "up":
				break
		var at := middle(life, band)
		look(m, at)
		print("SMALL %s at %.1f,%.1f: %s" % [id, at.x, at.z, band.state])
		if strips:
			await strip(m, band, m.arg("shot").replace(".png", "-%s.png" % id))
			life.hold = PackedStringArray(["-"])
			life._cast_t = 0.0
			for k in 900:
				life._process(DT)
			life.set_process(true)
	if strips:
		m.get_tree().quit()

## Six moments of a band side by side: each a new thing it does, and from cell `--near` (4) on with somebody close.
static func strip(m: Node, band: SmallLife.Band, file: String) -> void:
	var life: SmallLife = m.small
	var near := int(m.arg("near", "4"))
	var cell := Vector2i(480, 380)
	var out := Image.create(cell.x * 3, cell.y * 2, false, Image.FORMAT_RGB8)
	m.ui.visible = false
	var seen := {}
	for k in 6:
		RenderingServer.render_loop_enabled = false
		var at := middle(life, band)
		if k == near and at != Vector3.INF:
			var pl := life._places(band)
			at = pl[0] if not pl.is_empty() else at
			ghost(life, _beside(life, band, at))
			if band.id == "kera":
				(life._cells.values()[0][0] as Agents.Unit).age = 0
			band.t = 99.0
			for c in band.all:
				c.t = maxf(c.t, 9.0) if band.id in ["raja_udang", "pucung"] else c.t
		for q in (45 if k > near else 600):   # on to the next thing it does
			if k >= near and band.id in ["tekukur", "bangau", "layang", "pipit"] and band.state == "sit":
				band.t = maxf(band.t, 99.0)   # (they have sat long enough to mind somebody)
			life._process(DT)
			if k == 0 and q > 30:
				break
			var fresh := false
			for w: String in band.did:
				if not seen.has(w) and band.what == w and band.stir > 0.0:
					fresh = true
					seen[w] = true
			if fresh and (q > 20 or k >= near):
				for q2 in (0 if band.id == "kelip" else (6 if band.id == "ikan" else (12 if k < near else 20))):
					life._process(DT)
				break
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
		print("  cell %d: %s %s %s" % [k, band.state, band.what, band.did.keys()])
	no_ghost(life)
	out.save_png(file)

## One picture of the strip: the camera on a point, a few frames drawn, the middle of the picture into cell k.
static func _cell(m: Node, out: Image, k: int, at: Vector3) -> void:
	var cell := Vector2i(480, 380)
	look(m, at)
	await m.get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for q in 3:
		await RenderingServer.frame_post_draw
	var im: Image = m.get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	im.convert(Image.FORMAT_RGB8)
	var size := Vector2i(mini(im.get_width(), int(cell.x * 1.5)), mini(im.get_height(), int(cell.y * 1.5)))
	im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
	im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
	out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((k % 3) * cell.x, (k / 3) * cell.y))

## The cats of the yards (Kin's): sitting, asleep beside the step, the stretch on waking, after somebody a little
## way, and the cat of the jetty.
static func cats(m: Node, file: String) -> void:
	var kith: Kin = m.game.agents.kith
	var out := Image.create(480 * 3, 380 * 2, false, Image.FORMAT_RGB8)
	m.ui.visible = false
	m.sky.t = 0.3
	m.rig.zoom = 2.0
	RenderingServer.render_loop_enabled = false
	var cat: Kin.Pet = null
	var jetty: Kin.Pet = null
	var pier: Game.Bld = m.game.find("jeti")
	for k in 600:
		for p: Kin.Pet in kith.pets:
			if p.cat and cat == null and (pier == null or p.home.distance_to(m.game.door(pier)) > 2.0):
				cat = p
			if p.cat and pier != null and p.home.distance_to(m.game.door(pier)) < 0.5:
				jetty = p
		if cat != null:
			break
		await m.get_tree().process_frame
	if cat == null:
		print("bad: no cat in the kampung")
		return
	look(m, Vector3(cat.pos.x, 0, cat.pos.y))
	await _wait(m, 30)
	cat.timer = 30.0
	cat.speed = 0.0
	await _wait(m, 20)
	await _cell(m, out, 0, cat.node.position)
	print("  cell 0: sits (speed %.1f)" % cat.speed)
	cat.nap = 60.0
	await _wait(m, 50)
	await _cell(m, out, 1, cat.node.position)
	print("  cell 1: asleep (nap %.0f)" % cat.nap)
	cat.nap = 0.01
	await _wait(m, 30)
	await _cell(m, out, 2, cat.node.position)
	print("  cell 2: stretches (long %.1f) %s" % [cat.long, cat.did])
	var best: Agents.Unit = null
	for u: Agents.Unit in m.game.agents.folk:
		if u.node != null and u.node.visible and not u.gone and (best == null or u.pos.distance_to(cat.pos) < best.pos.distance_to(cat.pos)):
			best = u
	cat.long = 0.0
	if best != null:
		cat.tag = best
		cat.tag_t = 30.0
		cat.home = best.pos   # (so that it is not called back at once: this is a picture)
		await _wait(m, 90)
	await _cell(m, out, 3, cat.node.position)
	print("  cell 3: after somebody (%s, %.2f away)" % ["yes" if cat.tag != null else "no", best.pos.distance_to(cat.pos) if best != null else -1.0])
	await _wait(m, 60)
	await _cell(m, out, 4, cat.node.position)
	if jetty != null:
		jetty.timer = 30.0
		look(m, jetty.node.position)
		await _wait(m, 40)
		await _cell(m, out, 5, jetty.node.position)
		print("  cell 5: the cat of the jetty at %s" % jetty.pos)
	out.save_png(file)

## --small=tour: the usual camera by day, at dusk and at night, each into its own file (<shot>-day.png ...), with
## whoever is out at that hour; and what is out is printed.
static func tour(m: Node) -> void:
	var life: SmallLife = m.small
	m.ui.visible = m.arg("noui") == ""
	for e: Array in [["day", 0.27], ["dusk", 0.5], ["night", 0.75]]:
		RenderingServer.render_loop_enabled = false
		m.sky.t = float(e[1])
		await _wait(m, 30)
		life._cast_t = 0.0
		life.set_process(false)
		life._scan_people()
		for k in 1500:   # the hour's own come out and settle
			life._process(DT)
		life.set_process(true)
		m.sky.t = float(e[1])
		if m.arg("tag") == e[0]:   # --tag=day: as if one of those in the picture had been tapped
			SmallLife.told.clear()
			for id: String in life.bands:
				var done := false
				for p in life._places(life.bands[id]):
					if Rect2(m.rig.vp_size() * 0.2, m.rig.vp_size() * 0.6).has_point(m.rig.screen_of(p)):
						life.show_tag(id, p)
						done = true
						break
				if done:
					break
		await _wait(m, 8)
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.save_png(m.arg("shot").replace(".png", "-%s.png" % e[0]))
		var shown := PackedStringArray()
		for id: String in life.bands:
			var band: SmallLife.Band = life.bands[id]
			var n := 0
			for p in life._places(band):
				var sp: Vector2 = m.rig.screen_of(p)
				if Rect2(Vector2.ZERO, m.rig.vp_size()).has_point(sp):
					n += 1
			if band.out():
				shown.append("%s(%d in the picture)" % [id, n])
		print("SMALL tour %s: %s" % [e[0], ", ".join(shown)])
	m.get_tree().quit()

# ---------- the check ----------

const DT := 1.0 / 30.0
## The hour at which each kind is looked at (those not named: by day).
const WHEN := {"kelip": 0.75, "kelawar": 0.565, "pelanduk": 0.5, "penyu": 0.75, "pucung": 0.5, "layang": 0.5}
## What each kind is seen to do when somebody comes close (any of them; none: it is out of everybody's reach).
const REACT := {
	"tekukur": ["flush"], "bangau": ["flush"], "ikan": [], "raja_udang": ["flit"], "kelip": ["dark"], "ibu_ayam": ["aside"],
	"itik": ["paddle", "splash"], "pipit": ["rise"], "pepatung": ["dart"], "kera": ["shooed", "flee"], "tupai": ["hide"],
	"pelanduk": ["dart"], "memerang": ["dive", "slide"], "biawak": ["slide"], "ketam": ["hole"], "belacak": ["plop"],
	"penyu": ["still"], "pucung": ["flap"], "kelawar": [], "layang": ["flush"], "enggang": [],
}
const ROOF := ["tekukur", "layang"]
const AIR := ["up", "fly", "hop", "flit", "dart", "off", "leap", "dive", "skim", "hover", "plop", "out", "skip"]

static var _bad := 0
static var _said := {}
static var _tops := {}

## Something wrong: said twice for each kind of thing at the most (the count at the end is of all of them).
static func _fail(what: String) -> void:
	_bad += 1
	var rx := RegEx.create_from_string("[-0-9.]+")
	var key := rx.sub(what, "#", true)
	_said[key] = int(_said.get(key, 0)) + 1
	if int(_said[key]) <= 2:
		print("bad: ", what)

## How high the top of a building's mesh is over a point of the map (-99: there is none of it there).
static func _top_at(mi: MeshInstance3D, p: Vector3) -> float:
	var key := [mi.get_instance_id(), snappedf(p.x, 0.01), snappedf(p.z, 0.01)]
	if _tops.has(key):
		return _tops[key]
	var q := mi.global_transform.affine_inverse() * p
	var top := -99.0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		for k in range(0, ix.size() - 2, 3):
			var a := v[ix[k]]
			var b := v[ix[k + 1]]
			var c := v[ix[k + 2]]
			if maxf(a.y, maxf(b.y, c.y)) <= top or minf(a.x, minf(b.x, c.x)) > q.x or maxf(a.x, maxf(b.x, c.x)) < q.x or minf(a.z, minf(b.z, c.z)) > q.z or maxf(a.z, maxf(b.z, c.z)) < q.z:
				continue
			var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
			if absf(den) < 0.0000001:
				continue
			var l1 := ((b.z - c.z) * (q.x - c.x) + (c.x - b.x) * (q.z - c.z)) / den
			var l2 := ((c.z - a.z) * (q.x - c.x) + (a.x - c.x) * (q.z - c.z)) / den
			if l1 < 0.0 or l2 < 0.0 or l1 + l2 > 1.0:
				continue
			top = maxf(top, l1 * a.y + l2 * b.y + (1.0 - l1 - l2) * c.y)
	var out := (mi.global_transform * Vector3(q.x, top, q.z)).y if top > -90.0 else -99.0
	_tops[key] = out
	return out

## So many moments of the animals alone: the people stand as they stood (the animals only look at them).
static func _run(life: SmallLife, n: int, band: SmallLife.Band = null, town := true) -> void:
	for k in n:
		life._process(DT)
		if band != null and k % 6 == 0:
			_where(life, band, town)
		if band != null and k % 2 == 0:
			_aloft(life, band)

const BIRDS := ["tekukur", "bangau", "pipit", "pucung", "layang", "kelawar", "enggang"]
static var _air := {}   # kind -> [so many looks, the least over the heads and roofs below, the most it leaned]

## In the air: above the heads and the roofs, but for the climb and the landing; and never over on its side.
static func _aloft(life: SmallLife, band: SmallLife.Band) -> void:
	if not band.id in BIRDS:
		return
	var a: Array = _air.get_or_add(band.id, [0, 99.0, 0.0])
	for c in band.all:
		if c.pose < 0 or not c.pose in band.def["fly"] or c.state == "flit" or c.state == "hop" or (c.state == "skim" and c.t >= c.wait):
			continue
		a[2] = maxf(a[2], absf(rad_to_deg(asin(clampf(c.tilt, -1.0, 1.0)))))
		if not band.id in ["kelawar", "enggang"]:
			var to := c.to if c.state != "skim" else c.pos
			if _flat(c.from).distance_to(_flat(c.pos)) < 0.9 or _flat(to).distance_to(_flat(c.pos)) < 0.9:
				continue
		if c.pos.x < 0.0 or c.pos.z < 0.0 or c.pos.x > Terrain.N or c.pos.z > Terrain.N:
			continue
		a[0] += 1
		a[1] = minf(a[1], c.pos.y - life.below(c.pos))

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## Is every animal of a band where it may be? Not in a wall, not on a roof it cannot reach, not in a building's
## work spots, not inside people, not on water it cannot be on.
static func _where(life: SmallLife, band: SmallLife.Band, town: bool) -> void:
	var id := band.id
	var g: Game = life.game
	for c in band.all:
		if c.pose < 0:
			continue
		var p := Vector2(c.pos.x, c.pos.z)
		var t := Vector2i(floori(p.x), floori(p.y))
		var wd := Terrain.water_dist(p.x, p.y)
		var on: Game.Bld = g.occ.get(t) if g != null else null
		var flying := c.state in AIR or band.state == "up" or id in ["kelawar", "enggang", "pepatung", "raja_udang", "ikan", "kelip"]
		if c.pos.y < -0.2 or (not flying and (p.x < 0.0 or p.y < 0.0 or p.x > Terrain.N or p.y > Terrain.N)):   # (a bird may come in over the forest from beyond the map's edge)
			_fail("%s is off the land at %s" % [id, c.pos])
			continue
		if id in ["kelawar", "enggang"] and c.pos.y < 2.2:
			_fail("%s flies as low as %.2f: among the roofs" % [id, c.pos.y])
		if flying:
			continue
		var who := life.person_near(p, 0.09)
		if who != null:
			_fail("%s stands inside somebody at %s (%s)" % [id, p, c.state])
		if id in ROOF:
			if on == null or on.mesh == null or c.pos.y < 0.6:
				_fail("%s sits at %s, which is no roof" % [id, c.pos])
			elif c.state == "sit" and absf(_top_at(on.mesh, c.pos) - c.pos.y) > 0.05:   # on the very top there: not inside it, not in the air over it
				_fail("%s sits at %s, and the top of %s is at %.2f there" % [id, c.pos, on.id, _top_at(on.mesh, c.pos)])
			continue
		if id in ["bangau", "pipit"]:
			if on == null or on.id != "sawah":
				_fail("%s is at %s, not in a paddy field (%s)" % [id, c.pos, c.state])
			elif id == "bangau":
				for e: Array in g.agents._spots(on):
					if g.agents._world(on, float(e[0]), float(e[1])).distance_to(p) < 0.12 and band.what != "plough":
						_fail("an egret stands in a farmer's place at %s" % p)
				for kb: Node in life.get_tree().get_nodes_in_group("kerbau"):
					if life._buffalo(kb) != null and (kb as Kerbau).where().distance_to(p) < 0.2:
						_fail("an egret stands in the buffalo at %s" % p)
			continue
		if id == "tupai":
			var e: Array = band.spots[c.n]
			if Vector2(e[0].x, e[0].z).distance_to(p) > float(e[1]) + 0.08:
				_fail("the squirrel is off its trunk at %s" % c.pos)
			continue
		if id in ["itik", "memerang", "pucung"] and wd < 0.0:
			if life.terrain.bridge.has(t) or (on != null):
				_fail("%s swims under something built at %s" % [id, p])
			continue
		if id == "belacak":
			if wd > 0.22 or wd < -0.6:
				_fail("a mudskipper is far from the water's edge at %s (%.2f)" % [p, wd])
			continue
		# on the ground
		if wd < -0.08 and not id in ["biawak", "penyu"]:
			_fail("%s is in the water at %s (%s)" % [id, p, c.state])
		if on != null and on.id != "jalan":
			_fail("%s is on the ground of %s at %s (%s)" % [id, on.id, p, c.state])
		if g != null and g.grid.is_point_solid(t) and not life.terrain.tile(t.x, t.y) in [Terrain.JUNGLE, Terrain.WATER]:   # (a tile of the bank counts as water for those who walk: it is no wall)
			_fail("%s is in a wall at %s" % [id, p])
		if g != null and town and c.state in ["sit", "stand", "sun"]:
			for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var b: Game.Bld = g.occ.get(t + d)
				if b == null or b.id == "jalan":
					continue
				for e: Array in g.agents._spots(b):
					if g.agents._world(b, float(e[0]), float(e[1])).distance_to(p) < 0.12:
						_fail("%s rests in a work spot of %s at %s" % [id, b.id, p])

static func _things(did: Dictionary) -> int:
	return did.keys().filter(func(what: String) -> bool: return not what in ["leave", "moved", "back"]).size()

## One kind out alone and watched: where it is, what it does when left alone, what it does when somebody comes.
## Returns what it was seen to do.
static func _try(m: Node, life: SmallLife, id: String, town: bool) -> Dictionary:
	var band: SmallLife.Band = life.bands[id]
	var sky: DaySky = life.sky
	sky.t = float(WHEN.get(id, 0.25))
	sky.night = 1.0 if sky.t > 0.56 else 0.0
	life.hold = PackedStringArray([id])
	life._cast_t = 0.0
	no_ghost(life)
	life._scan_people()
	life._scan_t = 1e9
	band.did.clear()
	var came := false
	for k in 4500:
		life._process(DT)
		if not life._places(band).is_empty() and band.state != "up":
			came = true
			break
	if not came:
		_fail("%s never came out (%s)" % [id, band.state])
		return {}
	_run(life, 1200, band, town)
	var seen := false
	var react: Array = REACT[id]
	var herd: Array = m.get_tree().get_nodes_in_group("kerbau") if id == "bangau" else []
	for kb: Node in herd:   # (behind the plough the egrets mind nobody: they are looked at in a field at rest)
		kb.remove_from_group("kerbau")
	life._kerbau_t = -9.0
	for go in 8:   # somebody comes walking close, again if it was not at home
		if react.is_empty() or seen:
			break
		var at := middle(life, band)
		if at == Vector3.INF or life._places(band).is_empty():
			_run(life, 300, band, town)
			continue
		if go > 0:   # (beside one of them, where they stand far apart)
			at = life._places(band)[go % life._places(band).size()]
		ghost(life, _beside(life, band, at))
		if id == "kera":
			(life._cells.values()[0][0] as Agents.Unit).age = 0   # a child
		band.t = 99.0
		for c in band.all:
			c.t = maxf(c.t, 9.0) if id in ["raja_udang", "pucung"] else c.t
		for k in 240:
			life._process(DT)
			if k % 6 == 0:
				_where(life, band, town)
			for r: String in react:
				if band.did.has(r):
					seen = true
			if seen:
				break
		no_ghost(life)
		life._scan_people()
		life._scan_t = 1e9
		_due(life)   # (the town's people are back, wherever the animals have gone meanwhile)
		_run(life, 240, band, town)
	for kb: Node in herd:
		kb.add_to_group("kerbau")
	life._kerbau_t = -9.0
	_run(life, 3600, band, town)
	var alone := {}
	for what: String in band.did:
		if not what in react or id == "pipit":
			alone[what] = true
	if id == "layang":   # ...and by day they are off over the water
		sky.t = 0.25
		sky.night = 0.0
		_run(life, 900, band, town)
		if not band.did.has("skim") and not (life.bands["ikan"] as SmallLife.Band).spots.is_empty():
			_fail("the swallows did not go hunting over the water by day: %s" % band.did)
	var things := _things(alone)
	for more in 3:   # (what they do next is thrown every ten seconds or so: whoever did one thing only is watched for longer)
		if things >= 2 or id == "layang":
			break
		_run(life, 3600, band, town)
		for what: String in band.did:
			if not what in react or id == "pipit":
				alone[what] = true
		things = _things(alone)
	if things < 2:
		_fail("%s was seen to do only %s when left alone" % [id, alone])
	if not react.is_empty() and not seen:
		_fail("%s did not mind somebody coming close: %s" % [id, band.did])
	if _air.has(id):
		var a: Array = _air[id]
		print("SMALL %-10s in the air: %d looks, the lowest %.2f over the heads and roofs below, leaning %.0f degrees at most" % [id, a[0], a[1], a[2]])
		if (a[0] > 0 and a[1] < -0.25) or a[2] > 41.0:
			_fail("%s flies among heads and roofs (%.2f) or on its side (%.0f degrees)" % [id, a[1], a[2]])
	print("SMALL %-10s %d out, alone: %s; with somebody near: %s" % [id, life._places(band).size(), ",".join(alone.keys()), ",".join(react.filter(func(r: String) -> bool: return band.did.has(r)))])
	# home again
	life.hold = PackedStringArray(["-"])
	life._cast_t = 0.0
	for k in 1500:
		life._process(DT)
		if not band.out():
			break
	if band.out():
		_fail("%s did not go home when its hour was over (%s)" % [id, band.state])
	return band.did

## One of a band that is out and on its feet (not in the air, not in its hole); for the crabs: one that stands.
static func _afoot(life: SmallLife, band: SmallLife.Band) -> SmallLife.Critter:
	if band.state in ["up", "away"]:
		return null
	for c in band.all:
		if c.pose >= 0 and not c.state in SmallLife.ALOFT and (band.id != "ketam" or c.state == "stand"):
			return c
	return null

## Somebody is put right on one of them while it stands: as a scene sets people down, or as one who comes faster
## than it gives way. After its next step it is not inside them, nor in the steps after that, and it is nowhere it
## may not be (the same rules as everywhere, asked at every step). Each kind that goes on the ground, the bank, the
## mud or the water of the town; twice each: right on it, and a finger's breadth beside its middle.
static func _trodden(life: SmallLife) -> void:
	var told := PackedStringArray()
	for id: String in SmallLife.GROUND:
		var band: SmallLife.Band = life.bands[id]
		if band.spots.is_empty() or (SmallLife.KINDS[id].has("sites") and not Terrain.site_id in (SmallLife.KINDS[id]["sites"] as Array)):
			continue
		life.sky.t = float(WHEN.get(id, 0.25))
		life.sky.night = 1.0 if life.sky.t > 0.56 else 0.0
		life.hold = PackedStringArray([id])
		life._cast_t = 0.0
		var was := band.pushed
		for off: Vector2 in [Vector2.ZERO, Vector2(0.05, 0.03)]:
			no_ghost(life)
			life._scan_people()
			life._scan_t = 1e9
			_due(life)
			var one: SmallLife.Critter = null
			for k in 6000:
				life._process(DT)
				one = _afoot(life, band)
				if one != null and k >= 90:
					break
			if one == null:
				_fail("stepped on: no %s stood still for it (%s)" % [id, band.state])
				break
			var at := Vector2(one.pos.x, one.pos.z) + off
			ghost(life, at)
			band.lag = 0.0   # (as when they are in the picture: a step is a sixtieth of a second, no more)
			band.seen = true
			life._seen_t = 1e9
			life._process(DT)
			for c in band.all:
				if c.pose >= 0 and not c.state in SmallLife.ALOFT and not band.state in ["up", "away"] and Vector2(c.pos.x, c.pos.z).distance_to(at) < 0.09:
					_fail("stepped on: %s is still inside somebody after its step, %.3f from their middle (%s)" % [id, Vector2(c.pos.x, c.pos.z).distance_to(at), c.state])
			for k in 240:
				_where(life, band, true)
				life._process(DT)
			life._seen_t = 0.0
		told.append("%s %d" % [id, band.pushed - was])
	no_ghost(life)
	life._scan_people()
	life._scan_t = 1e9
	life.hold = PackedStringArray(["-"])
	life._cast_t = 0.0
	_run(life, 600)
	print("SMALLLIFE stepped on: somebody set down right on one of each kind, twice; moved out from under them in the same step: ", ", ".join(told))

## The buildings that have a buffalo (the paddy fields, the Livestock Pen) are pulled down while the animals are
## out, the egrets on a field among them, and the animals take their steps in the very frame, when the buffalo is
## still there and its building is not. Nobody may ask what has gone (a script error is in the log, and the check
## fails by it), the egrets leave the field that is no more, and the others go on about their day.
static func _razed(m: Node, life: SmallLife) -> void:
	var g: Game = m.game
	var band: SmallLife.Band = life.bands["bangau"]
	life.sky.t = 0.25
	life.sky.night = 0.0
	no_ghost(life)
	life._scan_people()
	life.hold = PackedStringArray(["bangau", "tekukur", "ibu_ayam", "pepatung"])
	life._cast_t = 0.0
	life._kerbau_t = -9.0
	var on_field := false
	for k in 6000:
		life._process(DT)
		if band.state == "sit" and band.at >= 0 and band.at < band.spots.size() and not life._places(band).is_empty():
			on_field = true
			break
	var herd := m.get_tree().get_nodes_in_group("kerbau").size()
	var fields: Array = []
	for b in g.blds:
		if b.id in ["sawah", "kandang"]:
			fields.append(b)
	if not on_field or herd == 0 or fields.is_empty():
		_fail("pulled down: no egrets on a field (%s), %d buffaloes, %d fields and pens to try it with" % [band.state, herd, fields.size()])
		return
	var own: Game.Bld = band.spots[band.at][0]
	fields.erase(own)
	fields.append(own)   # (their own field last: until then they stand beside buffaloes whose fields go)
	for b: Game.Bld in fields:
		var sat := band.state == "sit"
		g.demolish(b)
		for k in 16:   # in the same frame: the node is on its way out, the buffalo not yet gone (sixteen steps: a kind
			life._process(DT)   # that nobody looks at takes one in twelve)
		if b == own and sat and band.state == "sit":
			_fail("pulled down: the egrets go on standing where their field was")
		await _wait(m, 2)   # (now it has gone for good)
		for k in 40:
			life._process(DT)
	for b in g.blds:
		if b.id in ["sawah", "kandang"]:
			_fail("pulled down: %s still stands" % b.id)
	if not m.get_tree().get_nodes_in_group("kerbau").is_empty():
		_fail("pulled down: %d buffaloes are still there" % m.get_tree().get_nodes_in_group("kerbau").size())
	if not band.spots.is_empty():
		_fail("pulled down: the egrets still know of %d fields" % band.spots.size())
	for p in life._places(band):
		if band.state == "sit":
			_fail("pulled down: an egret stands at %s, where no field is" % p)
	# and the day goes on: the usual choice of the hour, each out doing its things
	life.hold = PackedStringArray()
	life._cast_t = 0.0
	for id: String in life.bands:
		(life.bands[id] as SmallLife.Band).did.clear()
	_run(life, 2400)
	var busy := PackedStringArray()
	for id: String in life.cast():
		if not (life.bands[id] as SmallLife.Band).did.is_empty():
			busy.append(id)
	print("SMALLLIFE pulled down: %d fields and pens with %d buffaloes while the egrets stood on a field; after it %s are out, %s seen at their things" % [
		fields.size(), herd, life.cast(), busy])
	if life.cast().size() < 4 or busy.size() < 2:
		_fail("pulled down: the animals do not go on about their day (%s out, %s doing something)" % [life.cast(), busy])

## Do the places of every kind fit the land they are on?
static func _fits(life: SmallLife, name: String) -> void:
	var t := life.terrain
	for id: String in life.bands:
		var band: SmallLife.Band = life.bands[id]
		for k in band.spots.size():
			var e: Variant = band.spots[k]
			var p := life._spot_mid(band, k)
			var wd := Terrain.water_dist(p.x, p.z)
			var sea := Terrain.sea_w(p.x, p.z, wd)
			var ok := true
			match id:
				"ikan", "itik", "memerang": ok = wd < -0.2 and sea < 0.3
				"raja_udang": ok = wd < 0.0 and wd > -0.4 and sea < 0.3
				"kelip": ok = wd > 0.1 and Terrain.has_river()
				"kera", "pelanduk": ok = Terrain.forest(p.x, p.z) < 0.0 and Terrain.forest(e[1].x, e[1].z) > 0.0 and wd > 0.12
				"tupai": ok = t.has_trunk(e[3].x, e[3].y)
				"biawak": ok = wd > 0.12 and wd < 0.6 and Terrain.water_dist(e[1].x, e[1].z) < 0.0 and sea < 0.4
				"pucung": ok = wd < 0.0 and wd > -0.25 and sea < 0.6
				"ketam": ok = Terrain.sea_beach() and t.tile(floori(p.x), floori(p.z)) == Terrain.SAND and wd > 0.2
				"belacak": ok = wd > 0.0 and wd < 0.15 and Terrain.water_dist(e[1].x, e[1].z) < 0.0
				"penyu": ok = Terrain.site_id == 8 and wd < 0.0 and sea > 0.5 and t.tile(floori(e[1].x), floori(e[1].z)) == Terrain.SAND
			if id == "memerang" and ok:
				ok = Terrain.has_river() and Terrain.river_dist(p.x, p.z) < 0.0
			if not ok:
				_fail("%s: a place of %s at %.1f,%.1f does not fit the land (water %.2f, sea %.2f)" % [name, id, p.x, p.z, wd, sea])
	if not (life.bands["penyu"] as SmallLife.Band).spots.is_empty() and Terrain.site_id != 8:
		_fail("%s: turtles away from Redang" % name)

## Who is out at each hour, in fair weather and in rain: [[dawn], [day], [dusk], [night], [day, raining]].
static func _casts(life: SmallLife, name: String) -> Array:
	var sky: DaySky = life.sky
	var out: Array = []
	life.hold = PackedStringArray()
	for id: String in life.bands:
		(life.bands[id] as SmallLife.Band).want = false
		life._rare[id] = true   # (the nights on which the rare ones come)
	for e: Array in [[0.02, false], [0.25, false], [0.5, false], [0.75, false], [0.25, true]]:
		sky.t = float(e[0])
		sky.raining = bool(e[1])
		life._hour_was = life.hour()
		for id: String in life.bands:
			(life.bands[id] as SmallLife.Band).want = false
		life._cast()
		var c := life.cast()
		out.append(c)
		var most := SmallLife.MOST_LOW if life.low else SmallLife.MOST
		if c.size() > most or (c.size() < 4 and not bool(e[1])):
			_fail("%s: %d kinds out at %s%s: %s" % [name, c.size(), life.hour(), " in the rain" if bool(e[1]) else "", c])
		for id: String in c:
			var def: Dictionary = SmallLife.KINDS[id]
			if float(def["hours"][SmallLife.HOURS.find(life.hour())]) <= 0.0:
				_fail("%s: %s is out at %s, which is not its hour" % [name, id, life.hour()])
			if def.has("sites") and not Terrain.site_id in (def["sites"] as Array):
				_fail("%s: %s is out, away from its own places" % [name, id])
	sky.raining = false
	return out

## --check=smalllife: the small animals. In the big town: each kind out alone is where it may be (not in a wall,
## on a roof it cannot reach, in a work spot or inside somebody), does its things and minds somebody coming close;
## the hour and the rain change who is out, four to six kinds at a time; the Saver setting halves them; a tap names
## them; it costs little; the kampung's luck is not touched. Then on each of the twelve places: the places of every
## kind fit the land, and the kinds that the town has not are tried there.
static func check(m: Node) -> void:
	_bad = 0
	var life: SmallLife = m.small
	if life == null or m.game.run != null:
		print("bad: no small life in the kampung")
		return
	await _wait(m, 90)
	var sky: DaySky = m.sky
	var g: Game = m.game
	var luck0 := Luck._n
	# (--only=bangau+itik: these kinds alone, --only=places: the twelve places alone - to look into one thing; the
	# check is passed by the whole of it only)
	var only := PackedStringArray(m.arg("only").split("+", false))
	# what it costs while the town goes about its day: its own time in a frame (the camera on the animals, so that
	# none of them is let off with longer steps)
	# (three stretches of 240 frames, and the quietest of them is judged: what the animals themselves cost is in every
	# stretch alike, while a frame in which the machine went off to another program is in one and not in the next)
	life.profile = true
	life.prof.clear()
	life.worst.clear()
	life.cost_us = 0
	life.frames = 0
	var each: Array[int] = []
	var told := PackedStringArray()
	for go in 3:
		var one: Array[int] = []
		for k in 240:
			if k % 40 == 0 and not life.cast().is_empty():
				var band: SmallLife.Band = life.bands[life.cast()[(k / 40) % life.cast().size()]]
				m.rig.zoom = 6.0
				look(m, middle(life, band))
			await m.get_tree().process_frame
			one.append(life.cost_last)
		one.sort()
		told.append("%d/%d/%d" % [one[one.size() / 2], one[one.size() * 9 / 10], one[-1]])
		if each.is_empty() or one[one.size() * 9 / 10] < each[each.size() * 9 / 10]:
			each = one
	life.profile = false
	var cost := float(each[each.size() / 2])   # the usual frame: the middle one
	var mean := float(life.cost_us) / maxf(life.frames, 1)
	var parts := PackedStringArray()
	for id: String in life.prof:
		parts.append("%s %d" % [id, int(life.prof[id]) / maxi(life.frames, 1)])
	print("SMALLLIFE cost by kind, us a frame: ", ", ".join(parts))
	parts.clear()
	for id: String in life.worst:
		parts.append("%s %d" % [id, int(life.worst[id])])
	print("SMALLLIFE the longest each part took in one frame, us: ", ", ".join(parts))
	var shown := 0
	for id: String in life.bands:
		for mi in (life.bands[id] as SmallLife.Band).mms:
			shown += 1 if (life.bands[id] as SmallLife.Band).out() else 0
	print("SMALLLIFE cost %.0f us in the usual frame, nine in ten under %d, the worst %d (three stretches of 240 frames, usual/nine in ten/worst: %s; the mean of all %.0f), %s out (%d swarms drawn), %d people" % [
		cost, each[each.size() * 9 / 10], each[-1], "  ".join(told), mean, life.cast(), shown, g.agents.folk.size()])
	if cost > 800.0:
		_fail("the small animals take %.0f us of the usual frame" % cost)
	if each[each.size() * 9 / 10] > 2400:
		_fail("one frame in ten the small animals take more than %d us" % each[each.size() * 9 / 10])
	if life.cast().size() < 4 or life.cast().size() > SmallLife.MOST:
		_fail("%d kinds out in the town by day: %s" % [life.cast().size(), life.cast()])
	# from here on the animals are moved by hand, the town standing still
	m.get_tree().paused = true
	life.set_process(false)
	var t0 := sky.t
	var night0 := sky.night
	var rain0 := sky.raining
	sky.raining = false
	for b in g.blds:   # (the rice of every field stands ripe: the munias come for nothing else)
		if b.id == "sawah":
			b.prog = 0.88
	life._survey_built()
	_fits(life, "the town")
	var tried := {}
	for id: String in life.bands:
		if (life.bands[id] as SmallLife.Band).spots.is_empty() or (SmallLife.KINDS[id].has("sites") and not Terrain.site_id in (SmallLife.KINDS[id]["sites"] as Array)):
			continue
		if only.is_empty() or id in only:
			tried[id] = _try(m, life, id, true)
	# somebody set down right on one of them
	if only.is_empty() or "trodden" in only:
		_trodden(life)
	# a feast's great scene: nobody small stays in it
	var kera: SmallLife.Band = life.bands["ibu_ayam"]
	if not kera.spots.is_empty():
		sky.t = 0.25
		life.hold = PackedStringArray(["ibu_ayam"])
		life._cast_t = 0.0
		for k in 1200:
			life._process(DT)
			if not life._places(kera).is_empty():
				break
		var at := middle(life, kera)
		life._scan_t = 1e9   # (the scene is set by hand here: no look at the people, which would take it away again)
		life.keep_out = [[Vector2(at.x, at.z), 3.0]]
		_run(life, 600)
		for p in life._places(kera):
			if Vector2(p.x, p.z).distance_to(Vector2(at.x, at.z)) < 0.8:
				_fail("the hen stays in the middle of a feast's scene")
		life.keep_out = []
	# the hour and the weather
	var casts := _casts(life, "the town")
	print("SMALLLIFE the town: dawn %s day %s dusk %s night %s; day in the rain %s" % casts)
	if casts[1] == casts[3] or casts[1] == casts[4]:
		_fail("the same kinds are out by day, by night and in the rain: %s" % [casts])
	# the Saver setting: half as many of each, fewer kinds at once
	Prefs.low = true
	life._process(DT)
	for id: String in life.bands:
		var n := int(SmallLife.KINDS[id]["count"])
		if (life.bands[id] as SmallLife.Band).all.size() != (n + 1) / 2:
			_fail("Saver: %d of %s, of %d" % [(life.bands[id] as SmallLife.Band).all.size(), id, n])
	life._survey()
	life._survey_built()
	var low := _casts(life, "the town in Saver")
	print("SMALLLIFE Saver: half of each; day %s night %s" % [low[1], low[3]])
	Prefs.low = false
	life._process(DT)
	life._survey()
	# a tap: the name in three languages, and the fact the first time only
	SmallLife.told.clear()
	for lang in 3:
		var was := L.lang
		L.lang = lang
		life.show_tag("raja_udang", Vector3(20, 0, 20))
		var txt := ""
		for l: Node in life._tag.find_children("*", "Label", true, false):
			txt += (l as Label).text + " | "
		for nm: String in SmallLife.name_of("raja_udang"):
			if not txt.contains(nm):
				_fail("the tag of the kingfisher does not say %s: %s" % [nm, txt])
		if txt.contains(str(SmallLife.fact_of("raja_udang")[lang])) != (lang == 0):
			_fail("the fact about the kingfisher is shown %s: %s" % ["again" if lang > 0 else "not at all", txt])
		if lang == 0:
			print("SMALLLIFE tag: ", txt)
		L.lang = was
	for id: String in SmallLife.KINDS:
		for part: String in ["n", "d"]:
			var texts: Array = SmallLife.KINDS[id][part]
			if texts.size() != 3 or str(texts[0]) == "" or str(texts[1]) == "" or str(texts[2]) == "":
				_fail("%s wants its %s in three languages" % [id, part])
	# for the camera and the ear
	sky.t = 0.25
	life.hold = PackedStringArray()
	life._cast_t = 0.0
	_run(life, 1500)
	var sights := SmallLife.sights()
	var ear := SmallLife.who_is_where()
	if sights.is_empty() or not sights[0].has("at") or not sights[0].has("kind") or not sights[0].has("worth"):
		_fail("nothing small to show to the camera: %s" % [sights])
	if ear.is_empty() or not ear[0].has("sound"):
		_fail("nobody for the ear")
	print("SMALLLIFE sights %d (first: %s %s), who is where: %d places" % [sights.size(), sights[0]["kind"] if not sights.is_empty() else "", sights[0]["what"] if not sights.is_empty() else "", ear.size()])
	# the same luck: not a die of the kampung's was thrown, nor one of the engine's
	seed(4242)
	_run(life, 900)
	var a := randi()
	seed(4242)
	var b2 := randi()
	if Luck._n != luck0 or a != b2:
		_fail("the small animals threw the kampung's dice (%d of them)" % (Luck._n - luck0))
	# the fields and the pen pulled down under them
	if only.is_empty() or "razed" in only:
		await _razed(m, life)
	# the twelve places
	var home := Terrain.site_id
	for n in Terrain.SITES.size():
		if not only.is_empty() and not "places" in only:
			break
		Terrain.use_site(n)
		var name := str(Terrain.site()["id"])
		var land := Terrain.new()
		m.add_child(land)
		if not land.whole:
			await land.built
		var there := SmallLife.new()
		there.process_mode = Node.PROCESS_MODE_DISABLED
		m.add_child(there)
		there.setup(land, null, null, sky, null)
		there._survey()
		_fits(there, name)
		var c := _casts(there, name)
		var lives := PackedStringArray()
		for id: String in there.bands:
			if not (there.bands[id] as SmallLife.Band).spots.is_empty() and (not SmallLife.KINDS[id].has("sites") or n in (SmallLife.KINDS[id]["sites"] as Array)):
				lives.append(id)
				if not tried.has(id) and only.is_empty():
					tried[id] = _try(m, there, id, false)
		print("SMALLLIFE %-13s %2d kinds: %s" % [name, lives.size(), ",".join(lives)])
		print("          day %s dusk %s night %s" % [c[1], c[2], c[3]])
		for id: String in ["enggang", "ketam", "memerang", "kelip", "penyu"]:
			var want := (n in [1, 4, 5, 6]) if id == "enggang" else (Terrain.sea_beach() if id == "ketam" else ((n == 8) if id == "penyu" else Terrain.has_river()))
			if (id in lives) != want and (want == false or id != "ketam"):
				_fail("%s: %s %s" % [name, id, "is missing" if want else "should not be here"])
		there.free()
		land.free()
	Terrain.use_site(home)
	SmallLife.live = life
	for id: String in SmallLife.KINDS:
		if not tried.has(id) and only.is_empty():
			_fail("%s was never tried: it has no place in the town nor on any of the twelve places" % id)
	sky.t = t0
	sky.night = night0
	sky.raining = rain0
	life.hold = PackedStringArray()
	life.set_process(true)
	m.get_tree().paused = false
	for key: String in _said:
		if int(_said[key]) > 2:
			print("  (%d times: %s)" % [_said[key], key])
	if not only.is_empty():
		print("SMALLLIFE part %s: %d things wrong" % [only, _bad])
	elif _bad == 0:
		print("SMALLLIFE all well")
	else:
		print("SMALLLIFE: %d things wrong" % _bad)
