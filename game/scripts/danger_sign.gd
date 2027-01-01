class_name DangerSign
extends RefCounted
## Sitting back while a roof burns or the water stands high somewhere else: a small quiet sign beside the few buttons, with the
## picture of what it is and the name of the place. One tap on it and the programme goes there. It is not shown while the picture
## that is up is of that very place (the line of words tells it then), and it is gone when the danger is.

const NEAR := 4.0          # tiles: the picture that is up shows the place
const QUIET := 0.8         # how much it stands out

var ui
var btn: Button
var key := ""              # what it shows: "fire 12", "flood"
var _t := 0.0

func _init(u) -> void:
	ui = u
	btn = ui.ibtn("fire", go, 1, " ")
	btn.modulate.a = QUIET
	btn.visible = false
	ui.root.add_child(btn)

## [what, picture, word, where]: the nearest danger to what is being shown, or [].
func danger() -> Array:
	var hz = ui.g.haz
	var at: Vector3 = ui.rig.target
	var best: Array = []
	var bd := 1e9
	for f in hz.fires:
		if not ui.g.blds.has(f.b):
			continue
		var d := at.distance_to(f.b.center())
		if d < bd:
			bd = d
			best = ["fire %d" % f.b.uid, "fire", L.t("b_" + f.b.id), f.b.center()]
	if best.is_empty() and hz.evac != null and not hz.evac.boats.is_empty():
		best = ["flood", "rain", L.t("st_flood"), hz.evac.where()]
	return best

func tick(dt: float) -> void:
	if not ui.hidden or ui.title != null:
		btn.visible = false
		return
	_t -= dt
	if _t > 0.0 and btn.visible:
		return
	_t = 0.4
	var d := danger()
	var show: Programme = ui.main.moments.show
	var there: bool = not d.is_empty() and show.on and show.now != null and show.now.kind != "wide" and show._p.distance_to(d[3]) < NEAR
	btn.visible = ui.watch_box.visible and not d.is_empty() and not there
	if not btn.visible:
		return
	if d[0] != key or btn.text != d[2]:
		key = d[0]
		btn.text = d[2]
		btn.tooltip_text = L.t("tv_fire", [d[2]]) if d[1] == "fire" else L.t("tv_evac")
		ui.set_glyph(btn, d[1])
	btn.reset_size()
	btn.position = ui.watch_box.position + Vector2(-btn.size.x - 6.0, (ui.watch_box.size.y - btn.size.y) * 0.5)

func has(at: Vector2) -> bool:
	return btn.visible and btn.get_global_rect().grow(6.0).has_point(at)

## There, at once; whatever was up makes room.
func go() -> void:
	var d := danger()
	if d.is_empty():
		return
	var where := func() -> Vector3:
		var n := danger()
		return n[3] if not n.is_empty() and n[0] == d[0] else Vector3.INF
	btn.visible = false
	if ui.main.moments.show.on:
		ui.main.moments.show.look(where)
	else:
		ui.main.moments.eye.go(where, Moments.DRAMA_ZOOM)
