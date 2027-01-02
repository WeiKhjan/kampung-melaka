extends SceneTree
## What the goods, tools, props and decorations are made of: every one has a surface kind (docs/SURFACES.md) on nearly all of it.
##   godot --headless --path game --script ../tools/test_things.gd -- --fresh --seed=1      (--list: the share of plain paint of every thing)

const PAINTED := 0.12          # the share of a thing's surface that may be plain paint (MB.COL)
const STAYS := {               # these rightly keep more of it
	"feast oil_lamp_hand": 0.2,   # the oil in the lamp
	# the green heart of a crown, seen only between its leaves (Props, with the trees)
	"decor pokok": 0.4, "decor pokok_hujan": 0.3, "decor bunga": 0.22, "decor pasu": 0.24, "decor bangku": 0.2, "decor gate": 0.2,
}
# what people hold that is of no stuff: food and flour, water and smoke, paper, petals, green shoots, incense, a fly, crumbs in the air
const NO_STUFF := ["padi", "padi_cut", "rice_bowl", "fly", "leaf_rice", "dough", "dough_disc", "roti_fold", "stream", "seedling", "sprout1", "sprout2", "sprout3",
	"sprout4", "sprout5", "sprout6", "sheaf", "chilli", "chilli_bush", "bits_grain", "bits_rice", "bits_chaff", "bits_chips", "bits_dust", "bits_dirt", "bits_coal",
	"bits_earth", "ripple", "leaves", "packet", "page", "compress", "dacing_full", "joss", "chime", "sprig", "plate", "powder_bowl", "paper_stack", "paper", "powder",
	"petal_basket", "offer_tray", "kolam_0", "kolam_0a", "kolam_0b", "kolam_0c", "kolam_1", "kolam_2", "kolam_3", "leaf_shade", "posy", "crab", "tipsy_cheeks",
	"smoke_puff", "grill_bowl", "grill_clamp", "leaf_fish", "leaf_bare", "leaf_plated", "cs_tepak", "cs_water", "cs_dish", "incense", "tasbih", "chart", "tray",
	"comb_leaf0", "comb_leaf1", "comb_leaf2", "dye_swirl"]   # (a green leaf, its fibre combed out as far as it has been drawn; froth on the dye)
# held things built by the files of the figures (chars.gd, court_figs.gd, models_sport.gd), not gone through yet
const LENT_HELD := ["spear", "rod", "rod_cast", "fan", "lamp", "sabre", "load_wood", "load_meat", "load_ore", "sash_0_g", "sash_1_g", "sash_2_g", "ry_payung"]
# these must have one
const BURNS := ["feast fire_pit", "feast oil_lamp_hand", "held camp_fire", "held hand_torch", "held dusk_lamp", "held stove_fire", "decor rumah_api"]
const PLAY := ["ladang", "semaian", "tukar", "wayang", "ikan_bakar", "akademi", "wakaf", "rumah_pelawat"]
const SHRINES := ["datuk_kong", "beduk", "kuil_kecil", "sininggazanak", "pandong"]      # (looked at by test_buildings.gd)
const YARD := ["basket", "empty", "sack", "jar", "crate", "barrel", "tempayan", "pelita", "serkap", "lesung", "sheaf", "cloth_bolts", "plant_pot",
	"birdcage", "stone_lantern", "firewood", "cart", "spice", "clothesline", "banner", "drying_rack", "sampan"]
const STOCK := {"balak": "kayu", "bangsal": "tarah", "pemburu": "venison", "jeti": "ikan", "gudang": "padi"}

var failures := 0
var n := 0
var most := 0.0
var which := ""
var list := false
var fires := {}                # what burns with a real flame (Flames), of the things looked at

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	list = "--list" in OS.get_cmdline_user_args()
	MB.init_materials()
	for lk: String in Cargo.GOODS + Cargo.LOOKS.keys():
		for w in 4:
			_look("goods", lk, Cargo.mesh(lk, w, 1), Cargo.WAYS[w])
	for id: String in STOCK:
		_look("stock", id, SiteStock.mesh(id, STOCK[id], 4))
	for id: String in YARD:
		var b := MB.new()
		Sheet._thing(b, id)
		_look("yard", id, b.build())
	for id: String in ModelsDecor.CATALOGUE:
		if not id in SHRINES:
			for v in int(ModelsDecor.CATALOGUE[id]["variants"]):
				_look("decor", id, Models.mesh(id, 1, v), str(v))
			Models._cache.clear()   # (they would all stay in memory)
	for id: String in PLAY:
		for lv in range(1, D.max_lvl(id) + 1):
			_look("play", id, Models.mesh(id, lv, 0), str(lv))
		Models._cache.clear()
	for f: Dictionary in (ModelsFest as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("feast", str(f["name"]), ModelsFest.mesh(f["name"]))
	for f: Dictionary in (ModelsRaya as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("feast", str(f["name"]), ModelsRaya.mesh(f["name"]))
	for f: Dictionary in (ModelsTemple as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("feast", str(f["name"]), ModelsTemple.mesh(f["name"]))
	for f in ["raya", "cny", "deepavali", "thaipusam", "kaamatan", "gawai"]:
		_look("feast", "decor " + f, ModelsFest.decor_mesh(f, 2.0, 2.0))
	for k: Dictionary in Finds.KINDS:
		if not (k["art"] as Array).is_empty() and str(k["art"][0]) != "fish":
			_look("find", str(k["id"]), FindArt._mesh(k), str(k["art"][0]))
	Anim.ready()
	for id: String in Anim.ITEMS:
		if not id in NO_STUFF and not id in LENT_HELD:
			_look("held", id, Anim.item(id))
	# moving goods (Moving): the baskets on the back with what goes in them, the sledge, its yoke and traces, what lies on it, the load two
	# carry on a pole, the sampan with goods in its bows, the logs at a landing and the raft
	for r: String in Moving.RIDES:
		var lk := Cargo.look(r, "")
		if Moving.rides(r, "back"):
			for w: int in Cargo.BACK_WAY.values():
				_look("moving", lk, Cargo.mesh(lk, w, 1), Cargo.WAYS[w])
		if Moving.rides(r, "sling"):
			_look("moving", lk, ModelsMoving.sling(lk, 1), "sling")
		for nn: int in [2, 6]:
			_look("moving", lk, ModelsMoving.sledge_load(lk, nn), "on the sledge, %d" % nn)
		_look("moving", lk, ModelsMoving.sampan(lk), "in the sampan")
	_look("moving", "sledge", ModelsMoving.sledge())
	_look("moving", "yoke", ModelsMoving.yoke())
	_look("moving", "trace", ModelsMoving.trace())
	for k: int in [1, 2, 3]:
		_look("moving", "fire_cart", ModelsMoving.fire_cart(k), str(k))
	_look("moving", "cart_wheel", ModelsMoving.cart_wheel())
	_look("moving", "shaft", ModelsMoving.shaft())
	for k: int in [3, 8]:
		_look("moving", "landing_logs", ModelsMoving.landing_logs(k), str(k))
		_look("moving", "raft", ModelsMoving.raft(k), str(k))
	# the longboat of the Borneo rivers, the lighters at the Harbour, and all that is handed over in them
	_look("boats", "longboat", ModelsBoats.longboat())
	_look("boats", "oar", ModelsBoats.oar())
	for v in 2:
		_look("boats", "lighter", ModelsBoats.lighter(v), str(v))
	_look("boats", "bamboo raft", ModelsBoats.bamboo_raft())
	var wares := {"basket": true, "jar": true, "jar:1": true}
	for l: Array in Lighters.WARES.values():
		for id: String in l:
			wares[id] = true
	for r: String in D.PRICE:
		wares[r] = true
	for id: String in wares:
		_look("boats", id, ModelsBoats.piece(id), "in hands")
	print("%d things looked at; the most plain paint: %s, %.1f %%" % [n, which, most * 100.0])
	for id: String in BURNS:
		if not fires.has(id):
			print("bad: %s has no flame" % id)
			failures += 1
	print("%d kinds of them burn with a living flame, none with one built as a thing" % fires.size())
	if list:
		print("burning: ", ", ".join(fires.keys()))
	print("Things checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

func _look(part: String, id: String, m: Mesh, more := "") -> void:
	var share := _painted(m)
	var limit: float = STAYS.get(part + " " + id, PAINTED)
	n += 1
	_burns(part, id, m, more)
	if list:
		print("%5.1f %s %s %s" % [share * 100.0, part, id, more])
	if limit == PAINTED and share > most:
		most = share
		which = "%s %s %s" % [part, id, more]
	if share > limit:
		print("bad: %s %s %s: %.0f %% of it is plain paint (MB.COL)" % [part, id, more, share * 100.0])
		failures += 1

## No flame is a cone or a lump any more: they are all drawn by shaders/blaze.gdshader.
func _burns(part: String, id: String, m: Mesh, more: String) -> void:
	for i in m.get_surface_count():
		if Flames.is_fire(m.surface_get_material(i)):
			fires[part + " " + id] = true
	var solid := Flames.solid_tongues(m)
	if not solid.is_empty():
		print("bad: %s %s %s: a flame built as a thing, %d of them, the first at %s" % [part, id, more, solid.size(), solid[0]])
		failures += 1

func _painted(m: Mesh) -> float:
	var all := 0.0
	var plain := 0.0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p := v[idx[t]]
			var area := (v[idx[t + 1]] - p).cross(v[idx[t + 2]] - p).length()
			all += area
			if int(kind[idx[t]].x) == int(MB.COL):
				plain += area
	return plain / maxf(all, 0.0001)
