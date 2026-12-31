class_name SportUI
extends RefCounted
## The little that the interface shows of Sports Day: the three teams' points under the calendar's chip while the
## contests are on; a question to whoever walks as a villager - take part, or just watch; and, for one who takes part,
## one big button: tapped in time it lends the runner, the rope or the ring a little strength, and at the target
## ground one press looses the arrow as the mark swings over the middle. Nothing is lost by not pressing: the villager
## then plays as well as anybody else, and "x" hands the game back to them altogether.

var s: Sports
var root: Control
var score: PanelContainer
var ask: PanelContainer
var play: PanelContainer
var _aim: Control
var _sig := ""
var _for: SportDay.Contest = null    # the contest the question or the button on the screen is about
var _skip := {}                      # contests the player has handed back
var _swing := 0.0

func _init(sp: Sports) -> void:
	s = sp

func _ui() -> UI:
	return s.main.ui if s.main != null else null

## The contest that is on (null: none).
func now() -> SportDay.Contest:
	if s.g.fest == null:
		return null
	for a in s.g.fest.acts:
		if a is SportDay.Contest:
			return a
	return null

func _walked() -> Agents.Unit:
	if s.main == null:
		s.main = s.g.get_parent()
	var w: Walk = s.main.walk
	return w.who if w != null and w.mode == "walk" and w.who != null and w.who.role == "villager" and not w.who.gone and w.who.ill <= 0.0 else null

## Is the player being asked about this contest just now? (It waits a few seconds for the answer.)
func asking(c: SportDay.Contest) -> bool:
	return c != null and c.phase == 0 and c.joined == null and not s.asked.has(c.kind) and _walked() != null and _has_team(c, s.team_of(_walked()))

func _has_team(c: SportDay.Contest, team: int) -> bool:
	for p: Festival.Part in c.ath:
		if int(p.get_meta("team")) == team:
			return true
	return false

## After the contest the player walks on as the one they were.
func give_back(u: Agents.Unit) -> void:
	var w: Walk = s.main.walk if s.main != null else null
	(func() -> void:
		if w != null and w.who == u and w.mode == "follow" and w.can_walk(u):
			w.walk()).call_deferred()

func _free(c: Variant) -> void:   # (not a Control: when the phone was turned, the whole interface has already gone, and this with it)
	if is_instance_valid(c):
		(c as Control).queue_free()

func tick(dt: float) -> void:
	var ui := _ui()
	if ui == null or not is_instance_valid(ui.hud):
		return
	var c := now()
	var on: bool = ui.title == null and s.main.playing and not ui.hidden
	var bout: SportGames.Bout = c.bout if c != null else null
	var feast: bool = on and s.day == s.g.day and str(s.g.fest.today.get("id", "")) == "sukan"
	var want := ""
	if on and c != null and asking(c):
		want = "ask"
	elif on and bout != null and c.phase == 1 and bout.mine != null and not _skip.has(c.kind) and bout.want != "":
		want = bout.want
	var sig := "%s|%s|%s|%d|%s|%s|%s" % [want, c.kind if c != null else "", str(s.pts), L.lang, feast, bout.note if bout != null else "", is_instance_valid(root)]
	if sig != _sig:
		_sig = sig
		_free(root)
		root = null
		score = null
		ask = null
		play = null
		_aim = null
		_for = c
		if not feast and want == "":
			return
		root = Control.new()
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		ui.hud.add_child(root)
		ui.hud.move_child(root, ui.sheet.get_index())   # under the panels
		if feast and not s.res.is_empty() or c != null:
			_score(ui, c, bout)
		if want == "ask":
			_ask(ui, c)
		elif want != "":
			_play(ui, c, want)
	if root == null or not is_instance_valid(root):
		return
	var vp := root.get_viewport_rect().size
	if score != null:
		score.reset_size()
		var q = ui.fui.box if ui.fui != null and is_instance_valid(ui.fui.box) and ui.fui.box.visible else ui.quest_box
		score.position = Vector2(q.position.x, q.position.y + q.size.y + 6.0)
	for p: PanelContainer in [ask, play]:
		if p != null:
			p.reset_size()
			p.position = Vector2((vp.x - p.size.x) * 0.5, vp.y - p.size.y - (168.0 if vp.x < vp.y else 96.0))
	if _aim != null and bout != null:
		_swing += dt / maxf(Engine.time_scale, 0.01)
		_aim.set_meta("x", 0.5 + 0.5 * sin(_swing * 3.4))
		_aim.queue_redraw()

func _score(ui: UI, c: SportDay.Contest, bout: SportGames.Bout) -> void:
	score = PanelContainer.new()
	score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.92), UI.R_BTN, UI.TEAK, 2, 6))
	root.add_child(score)
	var h := ui.hbox(6)
	score.add_child(h)
	if c != null:
		h.add_child(ui.lbl(L.t("sp_" + c.kind), 16, UI.MAROON))
	for k in 3:
		var dot := ColorRect.new()
		dot.color = ModelsSport.TEAMS[k]
		dot.custom_minimum_size = Vector2(13, 13)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
		h.add_child(ui.lbl(str(int(s.pts[k])), 16, UI.INK))
	if bout != null and bout.note != "":
		h.add_child(ui.lbl("· " + bout.note, 16, UI.TEAK))

func _panel(ui: UI) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.96), UI.R_PANEL, UI.TEAK, 3, 10))
	root.add_child(p)
	var v := ui.vbox(8)
	p.add_child(v)
	return v

func _ask(ui: UI, c: SportDay.Contest) -> void:
	var v := _panel(ui)
	ask = v.get_parent()
	var l := ui.lbl(L.t("sp_ask", [L.t("sp_" + c.kind), L.t("sp_team_%d" % s.team_of(_walked()))]), 17, UI.INK, true)
	l.custom_minimum_size = Vector2(minf(300.0, root.get_viewport_rect().size.x - 60.0), 0)
	v.add_child(l)
	var h := ui.hbox(8)
	v.add_child(h)
	var kind := c.kind
	var yes_cb := func() -> void:
		s.asked[kind] = true
		s.join = kind
		_sig = ""
	var no_cb := func() -> void:
		s.asked[kind] = true
		_sig = ""
	var yes := ui.btn(L.t("sp_join"), yes_cb, 2, 18)
	var no := ui.btn(L.t("sp_watch"), no_cb, 1, 18)
	for b: Button in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)

func _play(ui: UI, c: SportDay.Contest, want: String) -> void:
	var v := _panel(ui)
	play = v.get_parent()
	var kind := c.kind
	var h := ui.hbox(8)
	v.add_child(h)
	if want == "aim":
		_aim = Control.new()
		_aim.custom_minimum_size = Vector2(170, UI.TOUCH)
		_aim.set_meta("x", 0.5)
		var bar := _aim
		_aim.draw.connect(func() -> void:
			var sz := bar.size
			bar.draw_rect(Rect2(0, sz.y * 0.3, sz.x, sz.y * 0.4), Color(UI.TEAK, 0.35))
			bar.draw_rect(Rect2(sz.x * 0.4, sz.y * 0.3, sz.x * 0.2, sz.y * 0.4), Color(ModelsSport.TEAMS[1], 0.9))
			bar.draw_rect(Rect2(sz.x * 0.47, sz.y * 0.3, sz.x * 0.06, sz.y * 0.4), ModelsSport.TEAMS[0])
			var x: float = float(bar.get_meta("x")) * sz.x
			bar.draw_rect(Rect2(x - 2.5, sz.y * 0.1, 5.0, sz.y * 0.8), UI.INK))
		h.add_child(_aim)
		var loose := func() -> void:
			if c.bout != null and _aim != null and is_instance_valid(_aim):
				c.bout.aim = clampf(1.0 - absf(float(_aim.get_meta("x")) - 0.5) * 2.0, 0.0, 1.0)
		h.add_child(ui.btn(L.t("sp_loose"), loose, 2, 20))
	else:
		var tap_cb := func() -> void:
			if c.bout != null:
				c.bout.push = minf(1.0, c.bout.push + 0.24)
		var tap := ui.btn(L.t("sp_tap"), tap_cb, 2, 22)
		tap.custom_minimum_size = Vector2(150, 58)
		h.add_child(tap)
	var x_cb := func() -> void:
		_skip[kind] = true
		_sig = ""
	h.add_child(ui.ibtn("close", x_cb, 1))
