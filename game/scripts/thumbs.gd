class_name Thumbs
extends Node
## Little pictures of the 3D things (buildings at every level, ships, people, resource icons), so that the interface
## matches the world.
##
## Nothing but the resource icons is drawn at start-up. Every other picture is made the first time somebody asks
## for it: `get_tex("rumah2")` answers at once with a texture that shows a plain tile, and the real picture appears
## in that same texture a few frames later (the model is built in the background, a few milliseconds per frame,
## rendered once into a small page and kept). Any building id in D.B works, at any level it has.
##
##   get_tex(key)      "padi" (resource icon), "rumah2" (building + level), "rumah" (level 1), "junk1" / "dhow1" (ships),
##                     "pop", "troops", "hero_<id>"; null for anything else
##   get_now(key)      the same, made before the pictures already waiting
##   is_ready(key)     the real picture is in
##   flush()           build everything that is waiting now (screenshots; blocks)
##   pending()         pictures still to be made

const CELL := 256            # pixels of a building picture or portrait
const ICON_CELL := 128       # pixels of a resource icon
const BUDGET_MS := 5.0       # model building per frame while pictures are waiting
const BATCH := 8             # pictures rendered together
const BATCH_WAIT_MS := 160.0 # ...or whatever is ready after this long, so the first ones do not wait for the last
const BUILDING_FILL := 0.9   # share of its cell a building fills
const ICON_FILL := 0.84
const PEOPLE_FILL := 0.9     # villagers and warriors
const HERO_FILL := 0.95      # hero portraits (raise or lower to taste)
const ICONS := ["padi", "ikan", "daging", "kayu", "rempah", "timah", "emas", "cili", "makanan", "tuak", "keris", "ubat", "seri", "hit", "air", "tarah", "arang", "serat", "kain", "kain_celup", "bijih", "baju_kulit", "baju_laut", "kain_halus"]
const SHIPS := ["junk", "dhow"]

var tex := {}                # key -> AtlasTexture (its atlas is the placeholder until the picture is ready)
var _ready_keys := {}
var _queue: Array[String] = []    # keys waiting for their model
var _staged: Array = []           # [key, node, scale, offset] built, waiting for a page
var _staged_big := true
var _staged_at := 0.0
var _pages: Array = []            # pages being rendered: {vp, items, cell, cols, frames, wait}
var _tries := {}                  # key -> how often its picture came back empty (some phones: a page read too early, or not drawn)
var failed := 0                   # pictures given up on after MAX_TRIES (shown in Settings, for bug reports)
const MAX_TRIES := 2
# Pictures made when the app is built (`-- --bake=thumbs`, see bake() below): the phone then only loads them. Drawing a page
# of pictures while the game runs is the least dependable thing on phone graphics drivers: on the owner's phone most pages
# came back empty and every attempt blacked the whole screen out for a frame or two. What is not in the bake (or all of
# it, when the game runs from source without one) is still drawn the old way.
const BAKED_DIR := "res://baked/"
const BAKED_COLS := 4             # small pages (1024 px, 5.6 MB in graphics memory each), so only what is looked at is loaded
var _baked := {}                  # canonical key -> [page, column, row, cell]
var _baked_pages := {}            # page -> Texture2D, loaded the first time one of its pictures is asked for
var _blank: ImageTexture
var _headless := false

func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"   # nothing is drawn without a screen (automated checks)
	_load_baked()
	if not _headless:
		RenderingServer.frame_post_draw.connect(_after_frame)

# ---------- what the interface calls ----------

## Start-up: only the resource icons, which the top bar shows at once.
func build() -> void:
	var timing := "--timing" in OS.get_cmdline_user_args()
	if timing:
		print("TIMING thumbs start ", Time.get_ticks_msec())
	for key: String in ICONS:
		get_tex(key)
	if _headless:
		return
	flush()   # sent off now, ready two drawn frames later; nothing waits for them
	if timing:
		print("TIMING thumbs end ", Time.get_ticks_msec())

func get_tex(key: String) -> Texture2D:
	if tex.has(key):
		return tex[key]
	if not _known(key):
		return null
	var at := AtlasTexture.new()
	tex[key] = at
	var hit: Array = _baked.get(_canon(key), [])
	if not hit.is_empty():
		var page := _baked_page(int(hit[0]))
		if page != null:
			var cell := int(hit[3])
			at.atlas = page
			at.region = Rect2(int(hit[1]) * cell, int(hit[2]) * cell, cell, cell)
			_ready_keys[key] = true
			return at
	at.atlas = _placeholder()
	if not _headless:
		_queue.append(key)
	return at

## The same, and its picture is made before the ones already waiting (the panel the player has just opened).
func get_now(key: String) -> Texture2D:
	var t := get_tex(key)
	var at := _queue.find(key)
	if at > 0:
		_queue.remove_at(at)
		_queue.insert(0, key)
	return t

## How many pictures came with the app (shown in Settings, for bug reports).
func baked_count() -> int:
	return _baked.size()

func is_ready(key: String) -> bool:
	return _ready_keys.has(key)

func pending() -> int:
	var n := _queue.size() + _staged.size()
	for pg: Dictionary in _pages:
		n += (pg["items"] as Array).size()
	return n

func flush() -> void:
	while not _queue.is_empty():
		_stage_next()
	_send_page()

# ---------- pictures made at build time ----------

## One name for the same picture: "rumah" and "rumah1" are one, a decoration's "pagar" is its first look "pagar~0".
func _canon(key: String) -> String:
	if key in ICONS or key == "pop" or key == "troops" or key.begins_with("who:") or key.begins_with("hero_"):
		return key
	var parts := _split(key)
	if parts.is_empty():
		return key
	if parts.size() > 2:
		return "%s~%d" % [parts[0], parts[2]]
	if D.B.has(parts[0]) and D.is_decor(parts[0]):
		return "%s~0" % parts[0]
	return "%s%d" % [parts[0], parts[1]]

func _load_baked() -> void:
	if "--live" in OS.get_cmdline_user_args() or not FileAccess.file_exists(BAKED_DIR + "thumbs.json"):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(BAKED_DIR + "thumbs.json"))
	if d is Dictionary:
		_baked = (d as Dictionary).get("keys", {})

func _baked_page(n: int) -> Texture2D:
	if not _baked_pages.has(n):
		var path := "%sthumbs_%d.res" % [BAKED_DIR, n]
		_baked_pages[n] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _baked_pages[n]

## Every picture the interface can ask for.
func all_keys() -> Array:
	# In the order they are looked at together, because a page is loaded whole: the build menu tab by tab (first
	# levels), then the decorations group by group, then the higher levels, then people.
	var out: Array = ICONS.duplicate()
	var ids: Array = []
	for id: String in D.B:
		if not D.is_decor(id):
			ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool: return str(D.B[a].get("cat", "")) < str(D.B[b].get("cat", "")))
	for id: String in ids:
		out.append(id + "1")
	var looks: Array = []
	for id: String in D.B:
		if D.is_decor(id):
			looks.append(id)
	looks.sort_custom(func(a: String, b: String) -> bool: return str(ModelsDecor.CATALOGUE[a].get("group", "")) < str(ModelsDecor.CATALOGUE[b].get("group", "")))
	for id: String in looks:
		for k in int(ModelsDecor.CATALOGUE[id]["variants"]):
			out.append("%s~%d" % [id, k])
	for lvl in range(2, 9):
		for id: String in ids:
			if lvl <= D.max_lvl(id):
				out.append("%s%d" % [id, lvl])
	for id: String in SHIPS:
		out.append(id + "1")
	out.append("pop")
	out.append("troops")
	for id: String in D.HEROES:
		out.append("hero_" + id)
	for c: String in D.COMM_INFO:
		for sex: String in ["m", "f"]:
			var kind: String = D.COMM_INFO[c][sex]
			for variant in VillageDress.count(kind):
				for age in 3:
					if variant < VillageDress.count(kind, age):
						out.append("who:%s:%d:%d" % [kind, variant, age])
	# the women who fish, hunt and wash tin, and the outfit sets that have a figure: grown and old, each with the
	# three faces of their people
	for c: String in D.COMM_INFO:
		var woman: String = D.COMM_INFO[c]["f"]
		for trade: String in Outfits.WORK:
			for age in [1, 2]:
				for tone in 3:
					out.append(Chars.face_key(trade, tone, age, "", woman))
		for fem: bool in [false, true]:
			for set_: String in Outfits.of(c, fem):
				if Outfits.built(set_):
					for age in [1, 2]:
						for tone in 3:
							out.append(Chars.face_key(D.COMM_INFO[c]["f" if fem else "m"], tone, age, set_))
	return out

## `-- --bake=thumbs` (needs a screen: run under xvfb): draws every picture once and writes them into game/baked/ as
## pages of BAKED_COLS x BAKED_COLS pictures plus thumbs.json, which says where each one is. The build does this before
## exporting. Returns false when a picture came out empty.
func bake() -> bool:
	_baked = {}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKED_DIR))
	var groups := [[], []]   # icons, big pictures
	for key: String in all_keys():
		(groups[1 if _is_big(key) else 0] as Array).append(key)
	var index := {}
	var page := 0
	var ok := true
	for gi in 2:
		var keys: Array = groups[gi]
		var cell := CELL if gi == 1 else ICON_CELL
		var at := 0
		while at < keys.size():
			var chunk: Array = keys.slice(at, at + BAKED_COLS * BAKED_COLS)
			at += chunk.size()
			var items: Array = []
			for key: String in chunk:
				items.append(_make(key))
			var rows := int(ceil(float(items.size()) / BAKED_COLS))
			var vp := _viewport(Vector2i(BAKED_COLS * cell, rows * cell), BAKED_COLS, rows, items)
			for k in 4:
				await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			vp.queue_free()
			for k in chunk.size():
				@warning_ignore("integer_division")
				var row := k / BAKED_COLS
				if _cell_empty(img, (k % BAKED_COLS) * cell, row * cell, cell):
					push_error("bake: the picture of %s came out empty" % chunk[k])
					ok = false
				index[chunk[k]] = [page, k % BAKED_COLS, row, cell]
			img.convert(Image.FORMAT_RGBA8)
			img.generate_mipmaps()
			var t := PortableCompressedTexture2D.new()
			t.keep_compressed_buffer = true   # outside the editor the packed data is otherwise dropped and nothing is saved
			t.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.9)
			var err := ResourceSaver.save(t, "%sthumbs_%d.res" % [BAKED_DIR, page])
			if err != OK:
				push_error("bake: could not write page %d (%d)" % [page, err])
				ok = false
			print("BAKE page %d: %d pictures of %d px" % [page, chunk.size(), cell])
			page += 1
	var f := FileAccess.open(BAKED_DIR + "thumbs.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": 1, "keys": index}))
	f.close()
	print("BAKE %d pictures on %d pages, ok=%s" % [index.size(), page, ok])
	return ok

# ---------- which keys there are ----------

## "rumah2" -> ["rumah", 2]; a bare id means level 1. Empty when the key is not a building or a ship.
## "pagar~2" is a building in its third variant (the placing bar's choice of looks).
func _split(key: String) -> Array:
	if "~" in key:
		var vid := key.get_slice("~", 0)
		return [vid, 1, int(key.get_slice("~", 1))] if D.B.has(vid) else []
	var n := key.length()
	var k := n
	while k > 0 and key.unicode_at(k - 1) >= 48 and key.unicode_at(k - 1) <= 57:
		k -= 1
	var id := key.substr(0, k)
	var lvl := int(key.substr(k)) if k < n else 1
	if D.B.has(id):
		return [id, clampi(lvl, 1, D.max_lvl(id))]
	if id in SHIPS:
		return [id, 1]
	return []

func _known(key: String) -> bool:
	if key in ICONS or key == "pop" or key == "troops":
		return true
	if key.begins_with("who:"):   # one villager: who:<kind>:<variant>:<age>
		return true
	if key.begins_with("hero_"):
		return D.HEROES.has(key.substr(5))
	return not _split(key).is_empty()

func _is_big(key: String) -> bool:
	return not (key in ICONS)

# ---------- building the models, a little per frame ----------

func _process(_dt: float) -> void:
	if _headless or (_queue.is_empty() and _staged.is_empty()):
		return
	var t0 := Time.get_ticks_usec()
	while not _queue.is_empty() and _staged.size() < BATCH:
		if not _staged.is_empty() and _is_big(_queue[0]) != _staged_big:
			break   # icons and buildings go on pages of their own
		_stage_next()
		if (Time.get_ticks_usec() - t0) * 0.001 > BUDGET_MS:
			break
	if _staged.is_empty():
		return
	var mixed := not _queue.is_empty() and _is_big(_queue[0]) != _staged_big
	if _queue.is_empty() or mixed or _staged.size() >= BATCH or Time.get_ticks_msec() - _staged_at > BATCH_WAIT_MS:
		_send_page()

func _stage_next() -> void:
	var key: String = _queue.pop_front()
	if _staged.is_empty():
		_staged_big = _is_big(key)
		_staged_at = Time.get_ticks_msec()
	elif _is_big(key) != _staged_big:
		_send_page()
		_staged_big = _is_big(key)
		_staged_at = Time.get_ticks_msec()
	_staged.append(_make(key))

func _make(key: String) -> Array:
	if key in ICONS:
		var im := MeshInstance3D.new()
		im.mesh = _icon_mesh(key)
		return _fit(key, im, ICON_FILL, 0.1)
	if key.begins_with("who:"):   # (+ the outfit set worn and whose face it is: Chars.face_key)
		var p := key.split(":")
		var w := Chars.make(p[1], int(p[2]), int(p[3]), p[4] if p.size() > 4 else "", p[5] if p.size() > 5 else "")
		Chars.set_mood(w, "happy")
		Chars.set_person(w, -1)   # (a portrait is of the person: the walking stick of the old is not in it, whoever has one)
		for q in range(10, -1, -1):
			Chars.pose_lod(w, "idle", 0.35 - q / 30.0, 0)
		return _fit_node(key, w, HERO_FILL)
	if key == "pop" or key == "troops" or key.begins_with("hero_"):
		var kind := "petani"
		var fill := PEOPLE_FILL
		if key == "troops":
			kind = "pendekar"
		elif key != "pop":
			kind = D.HEROES[key.substr(5)]["kind"]
			fill = HERO_FILL
		var c := Chars.make(kind, 0)
		Chars.set_seed(c, 0)
		if key != "troops":
			Chars.set_mood(c, "happy")
		for q in range(10, -1, -1):   # a third of a second of standing, so that cloth and gaze have settled
			Chars.pose_lod(c, "idle", 0.35 - q / 30.0, 0)
		return _fit_node(key, c, fill)
	var parts := _split(key)
	var mi := MeshInstance3D.new()
	mi.mesh = Models.mesh(parts[0], parts[1], parts[2] if parts.size() > 2 else 0)
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:   # a building that has no model yet: a plain block
		var box := BoxMesh.new()
		box.size = Vector3(0.8, 0.6, 0.8)
		mi.mesh = box
		mi.position.y = 0.3
	if parts[0] == "kedai_tuak":   # tavern: the house under its board
		var sg := TavernSign.make(parts[1])
		mi.add_child(sg)
		var pts := PackedVector3Array()
		for q: Vector2 in [Vector2(-1.05, 0.6), Vector2(1.05, 0.6)]:
			pts.append(sg.transform * Vector3(q.x, q.y, 0))
		return _fit(key, mi, BUILDING_FILL, 1.2, pts)
	return _fit(key, mi, BUILDING_FILL)

## Scale and centre a model so that it exactly fills its cell as the camera sees it.
func _fit(key: String, mi: MeshInstance3D, fill: float, min_span := 1.2, more := PackedVector3Array()) -> Array:
	var basis := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for c in _mesh_points(mi.mesh) + more:
		var q := Vector2(c.dot(basis.x), c.dot(basis.y))
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) * 0.5
	var s := fill / maxf(maxf(hi.x - lo.x, hi.y - lo.y), min_span)
	return [key, mi, s, -(basis.x * mid.x + basis.y * mid.y)]

## The shape of a mesh as the points that matter for its outline: a sample of its real vertices (a model's box
## is much larger than what the camera sees of it, which made pictures small); its box corners if it has none.
static func _mesh_points(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for sidx in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sidx)
		if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var step := maxi(1, vs.size() / 1500)
		for vi in range(0, vs.size(), step):
			out.append(vs[vi])
	if out.is_empty():
		var bb := mesh.get_aabb()
		for k in 8:
			out.append(bb.position + bb.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1))
	return out

static func _skeleton_of(mi: MeshInstance3D) -> Skeleton3D:
	if mi.skin == null:
		return null
	var p := mi.get_parent()
	while p != null:
		if p is Skeleton3D:
			return p
		p = p.get_parent()
	return null

static func _bone_global(sk: Skeleton3D, bone: int, memo: Dictionary) -> Transform3D:
	if memo.has(bone):
		return memo[bone]
	var t := sk.get_bone_pose(bone)
	var par := sk.get_bone_parent(bone)
	if par >= 0:
		t = _bone_global(sk, par, memo) * t
	memo[bone] = t
	return t

## Every point that matters for the outline of a figure, in the space of `xf`: the corners of each plain mesh, and
## for a skinned mesh its own vertices moved by the bones as posed (the mesh's box is the resting figure, and
## its custom box is "room for every pose", so neither says where the figure is now).
static func _points(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
		var mi := n as MeshInstance3D
		var sk := _skeleton_of(mi)
		if sk != null:
			# skinned vertices live in the skeleton's space, not the mesh instance's
			var skx := xf
			var up: Node = mi
			while up != sk:
				skx = skx * (up as Node3D).transform.affine_inverse()
				up = up.get_parent()
			var memo := {}
			var mats: Array[Transform3D] = []
			for k in mi.skin.get_bind_count():
				var bone := mi.skin.get_bind_bone(k)
				if bone < 0:
					bone = sk.find_bone(mi.skin.get_bind_name(k))
				if bone < 0:
					bone = k
				mats.append(_bone_global(sk, bone, memo) * mi.skin.get_bind_pose(k))
			for sidx in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(sidx)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bones = arr[Mesh.ARRAY_BONES]
				var weights = arr[Mesh.ARRAY_WEIGHTS]
				if bones == null or weights == null or vs.is_empty():
					continue
				var per: int = bones.size() / vs.size()
				for vi in vs.size():   # every vertex: of a square cap or a feather, every other one misses the corner that sticks out
					var best := 0
					for q in range(1, per):
						if weights[vi * per + q] > weights[vi * per + best]:
							best = q
					var bi: int = bones[vi * per + best]
					if bi < mats.size():
						out.append(skx * (mats[bi] * vs[vi]))
		else:
			for c in _mesh_points(mi.mesh):
				out.append(xf * c)
	for ch in n.get_children():
		if ch is Node3D:
			_points(ch, xf * (ch as Node3D).transform, out)

## Like _fit, for a posed figure: turned to face the camera and filling its cell.
func _fit_node(key: String, node: Node3D, fill: float) -> Array:
	node.rotation.y = PI * 0.25
	var cam := Basis.looking_at(-CamRig.DIR.normalized(), Vector3.UP)
	var pts := PackedVector3Array()
	_points(node, Transform3D(Basis(Vector3.UP, node.rotation.y), Vector3.ZERO), pts)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for p in pts:
		var q := Vector2(p.dot(cam.x), p.dot(cam.y))
		lo = lo.min(q)
		hi = hi.max(q)
	if pts.is_empty():
		lo = Vector2(-0.3, 0.0)
		hi = Vector2(0.3, 0.6)
	var mid := (lo + hi) * 0.5
	var s := fill / maxf(maxf(hi.x - lo.x, hi.y - lo.y), 0.1)
	return [key, node, s, -(cam.x * mid.x + cam.y * mid.y)]

# ---------- rendering a page of pictures ----------

func _placeholder() -> ImageTexture:
	if _blank == null:
		var n := 32
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var c := Vector2(n - 1, n - 1) * 0.5
		for y in n:
			for x in n:
				var d := Vector2(x, y) - c
				var q := Vector2(maxf(absf(d.x) - 5.0, 0.0), maxf(absf(d.y) - 5.0, 0.0)).length()   # rounded square
				if q < 6.5:
					img.set_pixel(x, y, Color(0.42, 0.3, 0.2, 0.16 * clampf(6.5 - q, 0.0, 1.0)))
		_blank = ImageTexture.create_from_image(img)
	return _blank

func _send_page() -> void:
	if _staged.is_empty():
		return
	var items := _staged
	_staged = []
	var cell := CELL if _staged_big else ICON_CELL
	var cols := int(ceil(sqrt(float(items.size()))))
	var rows := int(ceil(float(items.size()) / cols))
	var vp := _viewport(Vector2i(cols * cell, rows * cell), cols, rows, items)
	var again := 0   # a page with pictures that failed before is given longer before it is read
	for it: Array in items:
		again = maxi(again, int(_tries.get(it[0], 0)))
	_pages.append({"vp": vp, "items": items, "cell": cell, "cols": cols, "frames": 0, "wait": 2 + again * 3})

func _viewport(px: Vector2i, cols: int, rows: int, items: Array) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = px
	vp.transparent_bg = true
	vp.own_world_3d = true
	# no multisampling: the pictures are drawn at 256 px and shown much smaller through their mipmaps, which smooths
	# the edges just as well, and multisampled off-screen pages are the least dependable thing on phone drivers
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(rows)
	cam.near = 1.0
	cam.far = 200.0
	vp.add_child(cam)
	cam.position = CamRig.DIR.normalized() * 60.0
	cam.look_at(Vector3.ZERO, Vector3.UP)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.75
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-70.0), 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.95, 0.85)
	vp.add_child(sun)
	var right := cam.global_transform.basis.x
	var up := cam.global_transform.basis.y
	for k in items.size():
		var it: Array = items[k]
		var col := k % cols
		var row := k / cols
		var holder := Node3D.new()
		vp.add_child(holder)
		holder.position = right * (col + 0.5 - cols * 0.5) + up * (rows * 0.5 - row - 0.5)
		var node: Node3D = it[1]
		holder.add_child(node)
		var s: float = it[2]
		node.scale = Vector3(s, s, s)
		node.position = (it[3] as Vector3) * s
	return vp

## After each drawn frame: a page that has been on screen for two frames is read back and its pictures handed out.
func _after_frame() -> void:
	if _pages.is_empty():
		return
	for pg: Dictionary in _pages.duplicate():
		pg["frames"] = int(pg["frames"]) + 1
		if int(pg["frames"]) < int(pg["wait"]):
			continue
		_pages.erase(pg)
		var vp: SubViewport = pg["vp"]
		var img := vp.get_texture().get_image()
		vp.queue_free()
		var cell := int(pg["cell"])
		var cols: int = pg["cols"]
		var items: Array = pg["items"]
		var got := img != null and not img.is_empty()
		var sheet: ImageTexture = null
		var empty := []
		if got:   # which pictures really have something in them (looked at before the mipmaps are made)
			for k in items.size():
				if _cell_empty(img, (k % cols) * cell, (k / cols) * cell, cell):
					empty.append(k)
			if empty.size() < items.size():
				img.generate_mipmaps()
				sheet = ImageTexture.create_from_image(img)
		for k in items.size():
			var key: String = items[k][0]
			if sheet == null or k in empty:   # nothing came back: draw it again, a few times, each time waiting longer
				_tries[key] = int(_tries.get(key, 0)) + 1
				if int(_tries[key]) < MAX_TRIES:
					_queue.append(key)
				else:
					failed += 1
				continue
			var at: AtlasTexture = tex[key]
			at.atlas = sheet
			at.region = Rect2((k % cols) * cell, (k / cols) * cell, cell, cell)
			_ready_keys[key] = true

## True when a picture's square of the page is completely see-through (a coarse grid of samples is enough).
func _cell_empty(img: Image, x0: int, y0: int, cell: int) -> bool:
	@warning_ignore("integer_division")
	var step := maxi(cell / 24, 1)
	for y in range(y0 + step / 2, mini(y0 + cell, img.get_height()), step):
		for x in range(x0 + step / 2, mini(x0 + cell, img.get_width()), step):
			if img.get_pixel(x, y).a > 0.03:
				return false
	return true

# ---------- the little 3D icons ----------

func _icon_mesh(key: String) -> Mesh:
	var b := MB.new()
	match key:
		"padi":
			# a tied sheaf: bold and golden, so that it still reads at 20 px
			b.cyl(0.11, 0.2, 0.42, 0, 0.0, 0, Color(0.86, 0.66, 0.2), MB.THATCH, 9)
			b.cyl(0.15, 0.11, 0.2, 0, 0.42, 0, Color(0.9, 0.72, 0.24), MB.THATCH, 9)
			b.cyl(0.135, 0.135, 0.07, 0, 0.36, 0, Color(0.7, 0.2, 0.14), MB.ROPE, 9)
			for i in 10:
				b.frond(0.46, 0.15, 0.75, 0, 0.56, 0, TAU * i / 10.0 + 0.2, 0.75, Color(0.93, 0.74, 0.2), Color(1.0, 0.9, 0.42))
			for i in 5:
				b.frond(0.34, 0.13, 0.4, 0, 0.6, 0, TAU * i / 5.0, 1.25, Color(0.96, 0.8, 0.26), Color(1.0, 0.93, 0.5))
		"ikan":
			var fine := b.mark()
			b.sph(0.3, 0, 0.35, 0, Color(0.55, 0.72, 0.85), MB.SCALE, Vector3(1.45, 0.72, 0.42), 12, 7)
			b.sph(0.22, 0.05, 0.3, 0, Color(0.92, 0.95, 0.97), MB.SCALE, Vector3(1.4, 0.55, 0.44), 10, 5)
			b.pattern(fine, 1.0, true)
			b.box(0.2, 0.34, 0.03, -0.5, 0.18, 0, Color(0.4, 0.58, 0.75), MB.SCALE, Vector3(0, 0, 0.0))
			b.box(0.2, 0.12, 0.03, -0.05, 0.54, 0, Color(0.4, 0.58, 0.75))
			b.sph(0.04, 0.3, 0.4, 0.11, Color(0.08, 0.08, 0.1), MB.COL, Vector3.ONE, 6, 4)
		"daging":
			b.sph(0.27, 0.08, 0.42, 0, Color(0.72, 0.36, 0.2), MB.PEEL, Vector3(1.25, 0.95, 0.85), 10, 6)
			b.cyl(0.05, 0.05, 0.42, -0.42, 0.18, 0, Color(0.96, 0.94, 0.88), MB.COL, 7, Vector3(0, 0, -0.9))
			b.sph(0.085, -0.46, 0.2, 0, Color(0.96, 0.94, 0.88), MB.COL, Vector3.ONE, 7, 5)
		"kayu":
			for k in 3:
				b.cyl(0.14, 0.14, 0.8, -0.4, 0.14, -0.15 + k * 0.29 - 0.14, Color(0.6, 0.45, 0.3), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
				Props.end_grain(b, Vector3(0.411, 0.14, -0.29 + k * 0.29), Vector3.RIGHT, 0.11, Color(0.85, 0.72, 0.5), 0.4)
			for k in 2:
				b.cyl(0.14, 0.14, 0.8, -0.4, 0.39, -0.145 + k * 0.29, Color(0.55, 0.4, 0.26), MB.WOOD, 9, Vector3(0, 0, -PI * 0.5))
		"tarah":
			# hewn beams stacked crosswise: square and pale beside the round brown logs
			var pale := Color(0.95, 0.8, 0.52)
			for k in 3:
				b.box(0.86, 0.2, 0.2, 0.0, 0.0, -0.27 + k * 0.27, pale.darkened(0.05 * k), MB.WOOD)
				b.box(0.012, 0.15, 0.15, 0.435, 0.025, -0.27 + k * 0.27, Color(0.8, 0.6, 0.36), MB.WOOD)
			for k in 2:
				b.box(0.2, 0.2, 0.78, -0.2 + k * 0.4, 0.205, 0.0, pale.lightened(0.06 * k), MB.WOOD)
				b.box(0.15, 0.15, 0.012, -0.2 + k * 0.4, 0.23, 0.395, Color(0.8, 0.6, 0.36), MB.WOOD)
			b.box(0.86, 0.2, 0.2, 0.0, 0.41, 0.0, pale, MB.WOOD)
			b.box(0.012, 0.15, 0.15, 0.435, 0.435, 0.0, Color(0.8, 0.6, 0.36), MB.WOOD)
		"arang":
			# a basket heaped with charcoal, a few pieces fallen before it
			var coal := Color(0.13, 0.12, 0.14)
			b.cyl(0.38, 0.27, 0.3, 0, 0, 0, Color(0.66, 0.5, 0.3), MB.WEAVE, 12)
			b.torus(0.38, 0.035, 0, 0.3, 0, Color(0.48, 0.34, 0.2), MB.ROPE, 12, 4)
			b.sph(0.35, 0, 0.3, 0, coal, MB.EARTH, Vector3(1, 0.5, 1), 10, 5)
			for k in 9:
				var a := k * 2.4
				var q := 0.08 + 0.2 * float(k % 3) / 2.0
				b.box(0.15, 0.12, 0.13, cos(a) * q, 0.36 + 0.1 * (1.0 - float(k % 3) / 2.0), sin(a) * q, coal.lightened(0.05 + 0.05 * (k % 3)), MB.WOOD, Vector3(0.3 * k, a, 0.25))
			b.cyl(0.055, 0.06, 0.34, -0.12, 0.5, 0.0, coal.lightened(0.12), MB.WOOD, 6, Vector3(0.5, 0.6, 1.1))
			b.box(0.14, 0.1, 0.12, 0.36, 0.0, 0.36, coal.lightened(0.08), MB.WOOD, Vector3(0, 0.6, 0))
			b.box(0.1, 0.08, 0.1, 0.16, 0.0, 0.46, coal.lightened(0.14), MB.WOOD, Vector3(0, 0.2, 0))
		"kain_halus":
			ModelsStall.icon(b)
		"serat", "kain", "kain_celup":
			ModelsCloth.icon(b, key)
		"bijih":
			# a washing tray (dulang) heaped with brown tin ore, bright grains glinting in it: no basket, that is charcoal
			var ore := Color(0.36, 0.25, 0.2)
			b.lathe(PackedVector2Array([Vector2(0.02, 0.1), Vector2(0.3, 0.14), Vector2(0.52, 0.3), Vector2(0.5, 0.34), Vector2(0.44, 0.3), Vector2(0.2, 0.2)]), 0, 0, 0, Color(0.74, 0.52, 0.3), MB.WOOD, 16)
			b.sph(0.36, 0, 0.27, 0, ore, MB.EARTH, Vector3(1, 0.52, 1), 10, 5)
			for k in 10:
				var a := k * 2.4
				var q := 0.07 + 0.19 * float(k % 3) / 2.0
				b.sph(0.075, cos(a) * q, 0.37 + 0.08 * (1.0 - float(k % 3) / 2.0), sin(a) * q, ore.lightened(0.07 * (k % 3)), MB.CRAG, Vector3(1.1, 0.8, 1.0), 6, 4, 0.3, k)
			for k in 5:
				var a := 0.6 + k * 1.3
				b.sph(0.045, cos(a) * 0.17, 0.45, sin(a) * 0.17, Color(0.93, 0.95, 1.0), MB.GOLD, Vector3.ONE, 5, 4)
		"rempah":
			b.cyl(0.36, 0.26, 0.26, 0, 0, 0, Color(0.72, 0.58, 0.36), MB.WEAVE, 12)
			b.sph(0.33, 0, 0.26, 0, Color(0.16, 0.12, 0.1), MB.CLAY, Vector3(1, 0.35, 1), 10, 5)
			for k in 3:
				b.cyl(0.0, 0.07, 0.4, -0.12 + k * 0.12, 0.3, 0.05, Color(0.85, 0.15, 0.1), MB.PEEL, 7, Vector3(0.9, k * 0.8, 0.3))
		"timah":
			# a stack of tin ingots, the top one cast as a tortoise in the old "animal money" manner
			var tin := Color(0.66, 0.7, 0.76)
			for k in 3:
				b.box(0.34, 0.11, 0.2, -0.34 + k * 0.36 - 0.02, 0.0, -0.1, tin.darkened(0.06 * k), MB.GOLD)
			for k in 2:
				b.box(0.34, 0.11, 0.2, -0.17 + k * 0.36 - 0.02, 0.115, -0.1, tin.lightened(0.05), MB.GOLD)
			b.sph(0.17, 0.0, 0.3, 0.0, tin.lightened(0.12), MB.GOLD, Vector3(1.15, 0.6, 0.9), 10, 6)
			b.sph(0.06, 0.2, 0.3, 0.0, tin.lightened(0.12), MB.GOLD, Vector3.ONE, 7, 5)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.sph(0.045, sx * 0.11, 0.25, sz * 0.12, tin, MB.GOLD, Vector3.ONE, 6, 4)
		"emas":
			for k in 4:
				b.cyl(0.3, 0.3, 0.085, (k % 2) * 0.05, k * 0.1, 0, Color(0.98, 0.8, 0.25), MB.GOLD, 16)
			b.cyl(0.3, 0.3, 0.085, 0.42, 0, 0.25, Color(0.98, 0.8, 0.25), MB.GOLD, 16)
		"seri":
			for k in 5:
				var a := TAU * k / 5.0
				b.sph(0.22, cos(a) * 0.24, 0.3, sin(a) * 0.24, Color(0.9, 0.16, 0.2), MB.PEEL, Vector3(1, 0.35, 0.8), 8, 5)
			b.cyl(0.03, 0.05, 0.36, 0, 0.3, 0, Color(0.98, 0.85, 0.3), MB.PEEL, 6)
			b.sph(0.07, 0, 0.68, 0, Color(1.0, 0.9, 0.3), MB.PEEL, Vector3.ONE, 6, 4)
			b.frond(0.5, 0.3, 0.3, 0, 0.1, 0, 0.6, 0.3, Color(0.25, 0.55, 0.25), Color(0.4, 0.7, 0.3), true)
		"hit":
			b.box(0.1, 0.7, 0.1, 0, 0, 0, Color(0.9, 0.9, 0.95), MB.GOLD, Vector3(0, 0, 0.6))
		"cili":
			# three red chillies, stalks together, tips curling up
			var right := Vector3(1, 0, -1).normalized()
			var front := Vector3(1, 0, 1).normalized()
			for k in 3:
				var c := front * (k - 1) * 0.17 + Vector3(0, 0.1 + (0.02 if k == 1 else 0.0), 0)
				var fan := right.rotated(Vector3.UP, (k - 1) * -0.3)
				var red := Color(0.86, 0.13, 0.1).lightened(0.06 * k)
				b.tube(PackedVector3Array([c - fan * 0.36, c - fan * 0.12 + Vector3(0, 0.035, 0), c + fan * 0.16 + Vector3(0, 0.02, 0), c + fan * 0.36 + Vector3(0, 0.1, 0), c + fan * 0.45 + Vector3(0, 0.2, 0)]), 0.085, red, MB.GLAZE, 7, 0.012)
				b.tube(PackedVector3Array([c - fan * 0.34, c - fan * 0.43 + Vector3(0, 0.03, 0), c - fan * 0.5 + Vector3(0, 0.1, 0)]), 0.05, Color(0.3, 0.55, 0.2), MB.PEEL, 6, 0.018)
		"makanan":
			# a meal on a banana leaf: rice, sambal, half an egg, cucumber, fried anchovies
			b.sph(0.5, 0, 0.0, 0, Color(0.25, 0.55, 0.24), MB.PEEL, Vector3(1.0, 0.07, 0.78), 14, 4)
			b.box(0.96, 0.012, 0.03, 0, 0.034, 0, Color(0.5, 0.72, 0.36))
			b.sph(0.25, -0.05, 0.03, -0.05, Color(0.98, 0.97, 0.92), MB.EARTH, Vector3(1.0, 0.8, 1.0), 12, 6)
			b.sph(0.12, 0.3, 0.035, 0.12, Color(0.75, 0.14, 0.08), MB.GLAZE, Vector3(1.0, 0.5, 1.0), 9, 5)
			b.sph(0.115, 0.14, 0.035, 0.27, Color(0.99, 0.98, 0.95), MB.COL, Vector3(1.0, 0.5, 1.25), 9, 5)
			b.sph(0.062, 0.14, 0.075, 0.27, Color(0.98, 0.76, 0.18), MB.COL, Vector3(1.0, 0.5, 1.0), 8, 4)
			for k in 3:
				b.cyl(0.075, 0.075, 0.022, -0.36 + k * 0.07, 0.035 + k * 0.012, 0.2 - k * 0.07, Color(0.72, 0.87, 0.55), MB.PEEL, 10, Vector3(0.25, 0, 0.3))
			for k in 4:
				b.box(0.13, 0.02, 0.03, 0.3 + (k % 2) * 0.05, 0.04 + k * 0.012, -0.2 + k * 0.035, Color(0.72, 0.52, 0.3), MB.PEEL, Vector3(0, k * 0.9, 0))
		"air":   # tavern: one bright drop over a full bowl
			b.lathe(PackedVector2Array([Vector2(0.14, 0), Vector2(0.32, 0.08), Vector2(0.4, 0.2), Vector2(0.36, 0.2)]), 0, 0, 0, Color(0.8, 0.45, 0.28), MB.CLAY, 18)
			b.cyl(0.37, 0.37, 0.02, 0, 0.17, 0, Color(0.3, 0.7, 0.95), MB.GLAZE, 18)
			b.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.13, 0.03), Vector2(0.215, 0.13), Vector2(0.2, 0.26), Vector2(0.11, 0.42), Vector2(0.04, 0.56), Vector2(0.0, 0.64)]), 0, 0.2, 0, Color(0.16, 0.55, 0.95), MB.GLAZE, 18)
		"tuak":
			# a jar of rice wine with its cloth cover, and a bamboo cup
			var clay := Color(0.55, 0.33, 0.2)
			b.lathe(PackedVector2Array([Vector2(0.16, 0), Vector2(0.3, 0.14), Vector2(0.33, 0.34), Vector2(0.24, 0.52), Vector2(0.15, 0.6), Vector2(0.17, 0.67)]), -0.12, 0, -0.12, clay, MB.GLAZE, 14)
			b.sph(0.19, -0.12, 0.66, -0.12, Color(0.95, 0.9, 0.78), MB.COTTON, Vector3(1.0, 0.5, 1.0), 10, 5)
			b.torus(0.165, 0.02, -0.12, 0.645, -0.12, Color(0.75, 0.2, 0.15), MB.ROPE, 12, 5)
			b.cyl(0.115, 0.105, 0.3, 0.3, 0, 0.3, Color(0.72, 0.74, 0.36), MB.BAMBOO, 10)
			b.cyl(0.118, 0.118, 0.03, 0.3, 0.1, 0.3, Color(0.52, 0.56, 0.24), MB.BAMBOO, 10)
			b.cyl(0.09, 0.09, 0.012, 0.3, 0.292, 0.3, Color(0.96, 0.95, 0.88), MB.COL, 10)
		"baju_kulit", "baju_laut":   # the hide cuirass, or the coat of plates, turned to the eye
			b.base = Transform3D(Basis(Vector3.UP, PI * 0.25 + 0.18).scaled(Vector3.ONE * (4.7 if key == "baju_kulit" else 3.7)), Vector3(0, 0.0, 0))
			if key == "baju_kulit":
				ModelsArmour.cuirass(b)
				b.base = b.base * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.2), Vector3(0.085, 0.052, 0.12))   # (its round shield before it)
				ModelsArmour.shield(b, 0.068)
			else:
				b.base.origin.y = -0.32
				ModelsArmour.wear(b, 2, 0.0, 0.8)
				b.sph(0.07, 0.0, 0.27, 0.0, ModelsArmour.COATCLOTH.darkened(0.3), MB.COTTON, Vector3(1.0, 0.5, 0.78), 10, 4)
		"keris":
			# the wavy dagger, drawn and held point up, flat towards the camera
			b.at(0, 0, 0, PI * 0.25)
			var blade := PackedVector2Array()
			var n := 14
			for k in n + 1:   # one edge up
				var t := float(k) / n
				blade.append(Vector2(-0.12 * (1.0 - t * 0.9) + sin(t * TAU * 1.6) * 0.06 * (1.0 - t * 0.6), t * 0.74))
			for k in range(n, -1, -1):   # the other edge back down
				var t := float(k) / n
				blade.append(Vector2(0.12 * (1.0 - t * 0.9) + sin(t * TAU * 1.6) * 0.06 * (1.0 - t * 0.6), t * 0.74))
			var tilt := Vector3(0, 0, -0.5)
			var up := Vector3(sin(0.5), cos(0.5), 0)
			var at := up * 0.3
			b.extrude(blade, 0.035, at.x, at.y, 0, Color(0.8, 0.83, 0.88), MB.GOLD, tilt)
			b.box(0.36, 0.07, 0.08, at.x, at.y - 0.02, 0, Color(0.95, 0.76, 0.26), MB.GOLD, tilt)   # guard
			b.tube(PackedVector3Array([at, up * 0.17, up * 0.07 + Vector3(-0.05, 0, 0), up * 0.0 + Vector3(-0.15, 0.0, 0)]), 0.06, Color(0.5, 0.29, 0.14), MB.WOOD, 8, 0.075)   # hilt, bent like a pistol grip
			b.reset()
		"ubat":
			# a medicine jar with herbs
			var glaze := Color(0.35, 0.6, 0.62)
			b.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.3, 0.12), Vector2(0.3, 0.36), Vector2(0.2, 0.47), Vector2(0.16, 0.52), Vector2(0.19, 0.57)]), -0.08, 0, -0.08, glaze, MB.GLAZE, 14)
			b.cyl(0.14, 0.17, 0.09, -0.08, 0.55, -0.08, Color(0.7, 0.5, 0.3), MB.WOOD, 10)
			for k in 5:
				b.frond(0.36, 0.13, 0.25, 0.33, 0.02, 0.28, 0.5 + k * 1.2, 0.75, Color(0.22, 0.52, 0.22), Color(0.45, 0.72, 0.3), true)
			b.sph(0.05, 0.33, 0.04, 0.28, Color(0.85, 0.3, 0.45), MB.COL, Vector3.ONE, 6, 4)
	return b.build()

## Renders the picture used for the app icon (run with `-- --icon=/path/out.png`; tools/make_icons.py finishes it).
func render_icon(path: String) -> void:
	var holder := Node3D.new()
	var b := MB.new()
	b.cyl(2.5, 2.2, 0.5, 0, -0.5, 0, MB.C("6f9a45"), MB.COL, 40)
	b.cyl(2.2, 1.6, 0.7, 0, -1.2, 0, MB.C("8a6844"), MB.COL, 40)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	b.at(-1.55, 0, 0.5, 0.4, 0.8)
	Props.coconut_palm(b, rng, 3.3)
	b.at(1.5, 0, -1.2, 2.0, 0.62)
	Props.coconut_palm(b, rng, 3.0)
	b.at(2.0, 0, 0.1, 0, 1.1)
	Props.bush(b, rng, MB.C("e0483c"))
	b.at(-0.9, 0, 1.75, 0, 1.0)
	Props.bush(b, rng, MB.C("f2d24a"))
	b.at(0.3, 0, 1.45, 0, 1.3)
	Props.pelita(b, 0, 0)
	b.reset()
	holder.add_child(b.instance(true))
	var house := MeshInstance3D.new()
	house.mesh = Models.mesh("rumah", 2, 1)
	house.scale = Vector3.ONE * 1.25
	house.position = Vector3(-1.25, 0, -1.45)
	holder.add_child(house)
	var hero := Chars.make("pendekar", 0)
	Chars.pose(hero, "silat", 0.3)
	hero.scale *= 2.3
	hero.position = Vector3(1.0, 0, 0.75)
	hero.rotation.y = 0.9
	holder.add_child(hero)
	RenderingServer.global_shader_parameter_set("night_glow", 0.55)
	var vp := _viewport(Vector2i(1024, 1024), 1, 1, [["app", holder, 0.168, Vector3(0, -1.15, 0)]])
	for k in 4:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
	vp.queue_free()
