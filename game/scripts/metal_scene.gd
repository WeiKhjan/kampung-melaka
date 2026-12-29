class_name MetalScene
extends RefCounted
## What moves at the buildings of the metal chain as the work goes on (their routines take the same steps:
## Life.STAGES, Life.WORK, Life.BETTER).
##
##   Smelting House   blow   the blocks of the last pour lie grey in their moulds and are knocked out one by one
##                    pour   the moulds fill one after another with tin that glows; a warm light stands over the
##                           casting floor for as long, to be seen across the kampung
##   Keris Smithy     while it burns charcoal the twin bellows stand in its yard with a small hearth and a basket
##                    of charcoal, and a helper works them (Life.BETTER); with logs alone it is as it always was
##   Tin Mine         nothing of its own here: its pile and its porters show ore while it sends ore (SiteStock, Cargo)
##
## The pieces hang on the building's own node, so they move, turn and go with it: a handful of small meshes, each
## made once and shared. On Saver there is no light over the pour. Nothing of this is in a Cabaran run (Game._step).
##
## The fire in the furnace's mouth is not here: it is in the blower's own hands (AnimsMetal.blow_bellows), so it
## brightens exactly on the stroke.

const NAME := "MetalScene"
const AT := {"relau": true, "tukang": true, "lombong": true}
const S_POUR := 0.55          # the batch is blown up to here, then poured (Life.STAGES says the same)
const KNOCKED := 0.5          # by this point of the batch the last pour's blocks are all out of their moulds

static var _halo: QuadMesh

## Is this workshop on its better way in a way that is SEEN: the smithy burning charcoal, the mine sending ore?
static func other(g: Game, b: Game.Bld) -> bool:
	return b.id != "relau" and g.ways.better(b)

## How many moulds hold tin that still glows at this point of the batch.
static func hot_at(p: float) -> int:
	if p < S_POUR:
		return 0
	return clampi(ceili(ModelsMetal.MOULDS * (p - S_POUR) / (0.95 - S_POUR) + 0.001), 1, ModelsMetal.MOULDS)

## How many hold a block that has set, of the pour before (`cast`: has there been one?).
static func cold_at(p: float, cast: bool) -> int:
	if not cast or p >= S_POUR:
		return 0
	return clampi(ceili(ModelsMetal.MOULDS * (1.0 - p / KNOCKED)), 0, ModelsMetal.MOULDS)

## Is tin being poured just now?
static func pouring(b: Game.Bld) -> bool:
	return b.id == "relau" and b.prog >= S_POUR and b.eff > 0.0 and b.idle_reason == ""

static func parts(b: Game.Bld) -> Dictionary:
	if b.node.has_meta(NAME):
		return b.node.get_meta(NAME)
	var d := {"state": -1}
	var root := Node3D.new()
	root.name = NAME
	b.node.add_child(root)
	d["root"] = root
	if b.id == "relau":
		for kind: String in ["hot", "cold"]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Models.mesh("relau_" + kind)
			mm.instance_count = ModelsMetal.MOULDS
			for k in ModelsMetal.MOULDS:
				# hot: filled from the pourer's left; cold: knocked out from the far end first, so that the last lie nearest the board
				mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, ModelsMetal.mould_at(k if kind == "hot" else ModelsMetal.MOULDS - 1 - k)))
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			d[kind] = mm
		if not Prefs.low:
			var halo := MeshInstance3D.new()
			halo.mesh = _light()
			halo.position = (ModelsMetal.BASIN + ModelsMetal.mould_at(1)) * 0.5 + Vector3(0, 0.2, 0)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo.visible = false
			root.add_child(halo)
			d["halo"] = halo
			d["glow"] = 0.0
	elif b.id == "tukang":
		var rig := MeshInstance3D.new()
		rig.mesh = Models.mesh("tukang_puputan")
		rig.position = ModelsMetal.SMITH_SEAT
		rig.rotation.y = deg_to_rad(ModelsMetal.SMITH_F)
		root.add_child(rig)
		var coal := MeshInstance3D.new()
		coal.mesh = Models.mesh("tukang_arang")
		coal.position = ModelsMetal.SMITH_COAL
		root.add_child(coal)
		root.visible = false
	b.node.set_meta(NAME, d)
	return d

## A soft warm light, always turned to the eye: one quad for every Smelting House.
static func _light() -> QuadMesh:
	if _halo == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1.0, 0.74, 0.34, 0.55))
		gr.set_color(1, Color(1.0, 0.5, 0.15, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = gr
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hm.albedo_texture = tex
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hm.billboard_keep_scale = true
		_halo = QuadMesh.new()
		_halo.material = hm
	return _halo

## Once every step of the game, for every building of the metal chain (Game._step; never in a Cabaran run).
static func update(g: Game, b: Game.Bld, dt: float) -> void:
	if b.id == "lombong" or b.node == null or not is_instance_valid(b.node):
		return
	var d := parts(b)
	if b.id == "tukang":
		var on := other(g, b)
		if int(d["state"]) != int(on):
			d["state"] = int(on)
			(d["root"] as Node3D).visible = on
		return
	var p := b.prog
	var hot := hot_at(p)
	var cold := cold_at(p, g.firsts.seen.has("relau"))
	if int(d["state"]) != hot * 16 + cold:
		if hot > int(d["state"]) / 16 and int(d["state"]) >= 0 and b.eff > 0.0:
			g.sound.emit("ember_hiss", b.center())
		d["state"] = hot * 16 + cold
		(d["hot"] as MultiMesh).visible_instance_count = hot
		(d["cold"] as MultiMesh).visible_instance_count = cold
	if d.has("halo"):
		var glow: float = move_toward(d["glow"], 1.0 if pouring(b) else 0.0, dt * 1.5)
		if glow != d["glow"]:
			d["glow"] = glow
			var halo: MeshInstance3D = d["halo"]
			halo.visible = glow > 0.02
			halo.scale = Vector3.ONE * (0.9 + 0.9 * glow) * (1.0 + 0.25 * b.lvl)
