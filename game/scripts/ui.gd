class_name UI
extends CanvasLayer
## Everything on screen that is not the 3D world. Built in code so it reflows for portrait and landscape.
##
## The interface is icon-first: a small picture with a number or two short words, and the explanation one tap away.
## What other code may use:
##   icon(key, px)                 a picture for any key: resource id, building + level, "hero_<id>", or a Glyphs name
##   chip(row)                     one {"icon", "text", "tone", "tip"} row as a chip (see below); chips(rows) for a row of them
##   show_card(title, body, extra) a small popup card (descriptions, later the culture cards)
##   bubble(text, at)              a one-sentence tip beside a control that goes away by itself
##   toast(text, kind)             a short message at the top, at once (0 note, 1 warning, 2 good news); see also Notes
##   place_extra                   an empty box in the placement bar (the rotate button stands in it)
##
## Rows. The game may provide `info_rows(b)`, `status_row(b)` and `town_rows()`; each row is a Dictionary
##   {"icon": resource id or glyph name, "text": short text, "tone": "" | "good" | "warn" | "bad", "tip": lang.gd key}
## (optional "tip_args": Array for a tip with %d in it). Until the game has them, the same rows are made here from
## the figures the old panel showed (_fallback_rows, _fallback_status, _fallback_town).

const INK := Color("3b2416")
const PAPER := Color("f7ead0")
const PAPER2 := Color("ecd9b0")
const TEAK := Color("6b4226")
const MAROON := Color("8c2b22")
const GOLD := Color("e6b33c")
const JADE := Color("2f7d5f")
const RED := Color("c63a2b")
const CREAM := Color("fff3d6")
const AMBER := Color("a8700c")
# one set of sizes for everything
const TOUCH := 44.0          # smallest thing meant to be pressed
const R_PANEL := 16          # corner radius of panels...
const R_BTN := 12            # ...buttons and cards...
const R_CHIP := 10           # ...and chips
const GAP := 8
const F_S := 15              # small print
const F_M := 18              # chips, body text
const F_L := 22              # titles
const TONE_FG := {"": Color("3b2416"), "good": Color("1f6b4f"), "warn": Color("8a5a06"), "bad": Color("b02a1c")}
const TONE_BG := {"": Color("ecd9b0"), "good": Color("d3ebd6"), "warn": Color("fbe5a8"), "bad": Color("f7cdc1")}
const CAT_ICON := {"basic": "basic", "food": "food", "trade": "trade", "guard": "shield", "faith": "faith", "town": "town", "decor": "decor"}
const HERO_ICON := {"timah": "padi", "jaafar": "daging", "awang": "hit", "meilan": "emas", "nakhoda": "trade", "laksamana": "heart", "jaga": "fire"}

var g: Game
var src: Object              # who is asked for rows: the game, or sample rows (--ui=contract:...)
var rig: CamRig
var thumbs: Thumbs
var main: Node

var root: Control
var hud: Control                 # everything the hide button hides
var top: PanelContainer          # the strip at the top left: place, day and the main figures
var pill2: PanelContainer        # portrait: the figures on a row of their own
var chip_box: HBoxContainer
var btn_box: HBoxContainer
var dial: Control
var place_name: Label
var era_lbl: Label
var chips := {}
var chip_pan := {}
var idle_box: PanelContainer
var happy_icon: TextureRect
var quest_box: PanelContainer
var quest_open := false
var _quest_key := ""
var bar: HBoxContainer
var trade_btn: Button
var sheet: PanelContainer
var head_box: HBoxContainer
var sheet_body: VBoxContainer
var sheet_scroll: ScrollContainer      # holds sheet_body: what is taller than the screen slides, title and cross stay
var sheet_more: Control                # drawn over it: a fade and a slim bar where there is more to see
var sheet_kind := ""
var updaters: Array[Callable] = []
var sel: Game.Bld
var sel_lvl := 0
var sel_work := false        # it was being built or raised when the panel was opened  # site
var build_cat := "basic"
var toasts: Control              # the message at the top is drawn in here...
var notes = Later.of("notes").new(self)     # ...one at a time
var notch := Vector2.ZERO        # (the review: a phone with a camera hole, room kept above and below)
var floats: Control
var overlay: Control
var alert_frame: Panel
var title: Control
var place_bar: PanelContainer
var place_lbl: Label
var place_hint: Label
var place_pic: TextureRect
var place_ok: Button                   # "Build here" / "Move here", with the price under it
var place_no: Button                   # "Cancel" ("Done" once something has been put down)
var place_go: Label                    # the words on place_ok
var place_price: HBoxContainer
var lay                        # what is marked or laid by a finger (trees, roads, fences), and its bar
var place_extra: HBoxContainer
var place_line: HBoxContainer          # picture, name, line, turn
var place_row: HBoxContainer           # the two choices (the same row on a wide screen)
var place_opts: ScrollContainer        # the row of looks to choose from, above the placement bar's own row
var turn_btn: Button
var about                    # what a building is for, before it is built
var food_tab: Control                  # for the first-minutes hints: the tab of the paddy field, a panel's worker row
var crew_row: Control
var tutor
var news                    # a newer version of the game
var code_note                 # once: would the player like a code for this kampung?
var turn_note                 # an upright phone: it shows more when it is turned
var home_note                 # a phone's browser: the game can go on the home screen
var order_box: PanelContainer          # the orders chip, at the right under the buttons
var _order_key := ""
var me_box: PanelContainer             # the player's own villager, below it
var compass                            # (no kind: Later, rule 2) a thumb slid on it turns the view, one tap turns it back
var kui                       # the kampung's story: its chip below those, and its pages
var _me_key := ""
var build_grp := "border"
var last_look := {}                    # decoration -> the look chosen last, kept while the game runs
var placing := {}
var ghost: Node3D
var ghost_pivot: Node3D
var ghost_mesh: MeshInstance3D
var ghost_tile: MeshInstance3D
var ghost_edge: MeshInstance3D
var sight_ring: MeshInstance3D     # where a Visitors' Lodge may stand, shown while one is being placed
var pop_layer: Control
var pop_panel: PanelContainer
var pop_kind := ""
var _pop_upd: Array[Callable] = []
var bubble_layer: Control
var _bubble: PanelContainer
var _bubble_at := Rect2()
var _bubble_t := 0.0
var eye_btn: Button                # while sitting back: back to playing
var sit_btn: Button                # on the main screen: sit back and watch
var watch_box: HBoxContainer   # what is left when the interface is hidden: photograph, sitting back, and the eye that brings it back
var book               # the kampung's book, life pages, name, welcome back, photograph
var book_btn: Button
var hidden := false
var _dirty := true
var _floaters: Array = []
var _kp_armed := ""   # the kampung whose Delete was pressed once ("now": the one being played)
var font: Font
var _alert := false
var fui   # the calendar's chip, sheets and marks  # fest
var rui    # the short runs: their cards, clock and medals
var _vp := Vector2.ZERO
var _wide := true
var _top_bottom := 60.0
var _inset_b := 0.0
var _side := Vector2.ZERO       # what a camera hole takes at the left and at the right when the phone is held sideways
var _tick := 0.0
var _reveal_n := 0
var _made_k := ""            # the goods last tapped in the stores, and which of their makers the camera went to
var _made_n := 0
var _mark_warned := false   # the advice about woodcutters is given once a session

# ---------- small builders ----------

func sbox(bg: Color, radius := 14, border := Color(0, 0, 0, 0), bw := 0, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s

func lbl(text: String, size := 22, col := INK, wrap := false) -> Label:
	var l: Label = SoftLabel.new() if wrap and L.soften else Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## A label that is cut with "…" rather than pushing its neighbours away; never wider than `maxw`.
func lbl_clip(text: String, size: int, col: Color, maxw: float) -> Label:
	var l := lbl(text, size, col)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(minf(text_w(text, size) + 2.0, maxw), 0)
	return l

## A text that is to be read whole in this width: in one line, or in two of smaller letters (as large as they can be), and no wider than it has to be.
func lbl_two(text: String, size: int, col: Color, maxw: float) -> Label:
	var w := ceilf(text_w(text, size)) + 2.0
	if w <= maxw:
		return lbl(text, size, col)
	var px := mini(size, 16)
	while px > 11 and _rows(text, px, maxw) > 2:
		px -= 1
	var n := _rows(text, px, maxw)
	var a := maxw * 0.4
	w = maxw
	for k in 7:   # (so narrow that the two lines come out alike)
		var mid := (a + w) * 0.5
		if _rows(text, px, mid) <= n:
			w = mid
		else:
			a = mid
	var l := lbl(text, px, col, true)
	l.add_theme_constant_override("line_spacing", -3)
	l.custom_minimum_size = Vector2(ceilf(w), 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _rows(text: String, px: int, w: float) -> int:
	for word in text.split(" ", false):   # (a word is never cut in two)
		if word.unicode_at(0) < 0x2e80 and text_w(word, px) > w:
			return 99
	var tp := TextParagraph.new()
	tp.width = w
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	tp.add_string(text, font if font != null else ThemeDB.fallback_font, px)
	return tp.get_line_count()

## A holder that tells a mouse at rest what a tap would say. (The lines are folded only then: on a phone it costs nothing.)
class Told extends PanelContainer:
	var ui: UI
	var tip := ""
	func _get_tooltip(_at: Vector2) -> String:
		return ui.folded(tip) if tip != "" else tooltip_text

## In lines short enough to be read at a glance.
func folded(text: String, w := 340.0) -> String:
	var out: PackedStringArray = []
	for part in text.split("\n"):
		var tp := TextParagraph.new()
		tp.width = w
		tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		tp.add_string(part, font if font != null else ThemeDB.fallback_font, 18)
		for k in tp.get_line_count():
			var r := tp.get_line_range(k)
			out.append(part.substr(r.x, r.y - r.x).strip_edges())
	return "\n".join(out)

func text_w(text: String, size: int) -> float:
	var f: Font = font if font != null else ThemeDB.fallback_font
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func btn(text: String, cb: Callable, kind := 0, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var base: Color = [MAROON, TEAK, JADE, RED][kind]
	b.add_theme_stylebox_override("normal", sbox(base, R_BTN, base.darkened(0.35), 2, 8))
	b.add_theme_stylebox_override("hover", sbox(base.lightened(0.08), R_BTN, base.darkened(0.35), 2, 8))
	b.add_theme_stylebox_override("pressed", sbox(base.darkened(0.18), R_BTN, base.darkened(0.45), 2, 8))
	b.add_theme_stylebox_override("disabled", sbox(Color(0.55, 0.5, 0.45), R_BTN, Color(0.4, 0.36, 0.32), 2, 8))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREAM)
	b.add_theme_color_override("font_disabled_color", Color(0.85, 0.82, 0.78))
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))
	b.custom_minimum_size = Vector2(TOUCH, TOUCH + 4.0)
	b.pressed.connect(func() -> void:
		main.sfx.play("tap")
		cb.call())
	return b

## A button that is a picture, with one word beside it (or under it with `stack`) when given.
func ibtn(glyph: String, cb: Callable, kind := 1, word := "", px := 26, stack := false) -> Button:
	var b := btn(word, cb, kind, 19 if not stack else 16)
	b.icon = Glyphs.tex(glyph, px, CREAM)
	b.add_theme_constant_override("icon_max_width", px)
	b.add_theme_constant_override("h_separation", 6)
	if word == "":
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif stack:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(TOUCH + 28.0, TOUCH + 18.0)
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, TOUCH)
	if word == "" and NAME_OF.has(glyph):
		b.tooltip_text = L.t(NAME_OF[glyph])
	return b

## What a button without a word is called when a mouse rests on it. (A tap does what the button does: on a phone nothing is added.)
const NAME_OF := {"close": "close", "back": "back", "left": "tip_prev", "right": "tip_next", "rotate": "tip_turn", "camera": "tip_photo", "pause": "tip_pause",
	"speed1": "tip_pace", "eye": "sit_back", "menu": "settings", "minus": "tip_fewer", "plus": "tip_more", "star": "card_pin", "book": "me_life", "hero": "me_page",
	"info": "tip_about", "demolish": "demolish"}

func set_glyph(b: Button, glyph: String, px := 26) -> void:
	b.icon = Glyphs.tex(glyph, px, CREAM)

## The picture for a key: a resource id or anything else Thumbs can draw (building + level, ship, "hero_<id>", "pop",
## "troops"), otherwise the glyph of that name. `dark` gives glyphs a cream outline, for dark backgrounds.
func tex_of(key: String, px := 30, dark := false) -> Texture2D:
	if key.begins_with("f_"): return FestUI.tex(key, px, CREAM if dark else Glyphs.INK)  # fest
	if key.begins_with("fd_"): return FindArt.tex(key, px, CREAM if dark else Glyphs.INK)  # what is caught and found (Finds)
	var t: Texture2D = thumbs.get_tex(key) if thumbs != null else null
	if t == null:
		t = Glyphs.tex(key, px, CREAM if dark else Glyphs.INK)
	return t

func icon(key: String, px := 30, dark := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex_of(key, px, dark)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## A building's picture in a frame; `now` puts it at the head of the queue of pictures still to be drawn.
func pic(key: String, px: int, now := false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.55), 2, 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if now:
		thumbs.get_now(key)
	frame.add_child(icon(key, px))
	return frame

func hbox(sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

func flow(hsep := 6, vsep := 6) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", hsep)
	f.add_theme_constant_override("v_separation", vsep)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func num(v: float) -> String:
	var n := int(floor(v))
	if n >= 1000000:
		return "%.1fM" % (floorf(n / 100000.0) / 10.0)   # (never more than there is)
	if n >= 100000:
		return "%dk" % int(n / 1000.0)
	if n >= 10000:
		return "%.1fk" % (floorf(n / 100.0) / 10.0)
	return str(n)

## Makes any control answer a tap (not a swipe). With `scrolls` the press is also passed on, so that a list of
## such controls can still be dragged.
func tappable(c: Control, cb: Callable, scrolls := false) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_PASS if scrolls else Control.MOUSE_FILTER_STOP
	c.set_meta("tap", true)
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_slid = false
				c.set_meta("at", ev.global_position)
				c.self_modulate = Color(0.85, 0.85, 0.85)
			else:
				c.self_modulate = Color.WHITE
				if not _slid and c.has_meta("at") and (ev.global_position as Vector2).distance_to(c.get_meta("at")) < 16.0:
					c.remove_meta("at")
					main.sfx.play("tap")
					cb.call())

## Calls `upd` with every refresh as long as `on` is on the screen. For whatever may stand elsewhere than on a sheet (a card, the bar while
## something is placed): those close without the list being emptied, and it would go on with what is no longer there.
func follow(on: Node, upd: Callable) -> void:
	updaters.append(upd)
	on.tree_exiting.connect(func() -> void: updaters.erase(upd))

## A row of resource amounts; turns red where the player is short.
func cost_row(cost: Dictionary, check := true, size := 19, dark := false, pic_px := 0) -> HBoxContainer:
	var h := hbox(6)
	for k: String in cost:
		var c := hbox(1)
		c.add_child(icon(k, pic_px if pic_px > 0 else size + 7))
		var fg := CREAM if dark else INK
		var short := Color("ffb09c") if dark else RED
		var l := lbl(str(int(cost[k])), size, fg)
		c.add_child(l)
		h.add_child(c)
		if check:
			var need := float(cost[k])
			follow(l, func() -> void:
				if is_instance_valid(l):
					l.add_theme_color_override("font_color", fg if float(g.res.get(k, 0.0)) >= need else short))
	return h

# ---------- chips: the one way a fact is shown ----------

static func row(icon_key: String, text: String, tone := "", tip := "", tip_args: Array = []) -> Dictionary:
	var r := {"icon": icon_key, "text": text, "tone": tone, "tip": tip}
	if not tip_args.is_empty():
		r["tip_args"] = tip_args
	return r

## The sentence behind a row: its "tip" is a lang.gd key; nothing when the key is empty or unknown.
func tip_text(r: Dictionary) -> String:
	var k := str(r.get("tip", ""))
	if k == "":
		return ""
	if L.T.has(k):
		var args = r.get("tip_args", [])
		return L.t(k, args if args is Array else [])
	return k if k.contains(" ") else ""   # already a sentence

## One row as a chip: picture + short text, coloured by tone. Tapping it shows its tip.
## `plain` leaves out the background (inside buttons and cards); `dark` is for dark surfaces.
func chip(r: Dictionary, size := F_M, plain := false, dark := false) -> PanelContainer:
	var tone := str(r.get("tone", ""))
	if not TONE_FG.has(tone):
		tone = ""
	var p := PanelContainer.new()
	var sb := sbox(Color(0, 0, 0, 0) if plain else TONE_BG[tone], R_CHIP, Color(TONE_FG[tone], 0.0 if plain else 0.28), 0 if plain else 1, 0)
	sb.content_margin_left = 0.0 if plain else 7.0
	sb.content_margin_right = 0.0 if plain else 9.0
	sb.content_margin_top = 0.0 if plain else 4.0
	sb.content_margin_bottom = 0.0 if plain else 4.0
	p.add_theme_stylebox_override("panel", sb)
	var h := hbox(4)
	p.add_child(h)
	var ik := str(r.get("icon", ""))
	if ik != "":
		h.add_child(icon(ik, size + 9, dark))
	var txt := str(r.get("text", ""))
	if txt != "":
		var fg: Color = TONE_FG[tone]
		if dark:
			fg = {"": CREAM, "good": Color("a8e6c1"), "warn": Color("ffd97a"), "bad": Color("ffb09c")}[tone]
		h.add_child(lbl(txt, size, fg))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if plain:
		return p
	# the chip is drawn 36 high inside a clear holder 44 high, so that it is easy to hit without looking heavy
	p.custom_minimum_size = Vector2(0, 36)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hold := Told.new()
	hold.ui = self
	hold.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hold.custom_minimum_size = Vector2(0, TOUCH)
	hold.add_child(p)
	var tip := tip_text(r)
	if tip != "":
		hold.tip = tip
		tappable(hold, func() -> void: bubble(tip, p), true)
		hold.gui_input.connect(func(_ev: InputEvent) -> void: p.self_modulate = hold.self_modulate)
	else:
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hold

## A wrapping row of chips that follows the game: `getter` returns the rows, and the chips are made again only
## when they change.
func chips_live(getter: Callable, size := F_M, list: Array = updaters) -> HFlowContainer:
	var fl := flow(6, 0)
	var last := [""]
	var upd := func() -> void:
		if not is_instance_valid(fl):
			return
		var rows: Array = getter.call()
		var sig := str(rows)
		if sig == last[0]:
			return
		last[0] = sig
		for c in fl.get_children():
			fl.remove_child(c)
			c.queue_free()
		for r in rows:
			if r is Dictionary and not (r as Dictionary).is_empty():
				fl.add_child(chip(r, size))
		fl.visible = fl.get_child_count() > 0
	list.append(upd)
	upd.call()
	return fl

## A share written as "72%" or "3/4" -> 0..1; -1 when the text is something else.
static func frac_of(text: String) -> float:
	var t := text.strip_edges()
	if t.ends_with("%") and t.trim_suffix("%").strip_edges().is_valid_float():
		return clampf(float(t.trim_suffix("%")) / 100.0, 0.0, 1.0)
	var parts := t.split("/")
	if parts.size() == 2 and parts[0].strip_edges().is_valid_float() and parts[1].strip_edges().is_valid_float() and float(parts[1]) > 0.0:
		return clampf(float(parts[0]) / float(parts[1]), 0.0, 1.0)
	return -1.0

## One row as a line with a bar: picture, bar, figure (the town panel). Tapping it shows its tip.
func bar_row(r: Dictionary) -> PanelContainer:
	var tone := str(r.get("tone", ""))
	if not TONE_FG.has(tone):
		tone = ""
	var p := Told.new()
	p.ui = self
	p.add_theme_stylebox_override("panel", sbox(Color(0, 0, 0, 0), R_CHIP, Color(0, 0, 0, 0), 0, 2))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, TOUCH)
	var h := hbox(6)
	p.add_child(h)
	h.add_child(icon(str(r.get("icon", "")), 28))
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.value = frac_of(str(r.get("text", "")))
	pb.custom_minimum_size = Vector2(70, 14)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.add_theme_stylebox_override("background", sbox(Color(TEAK, 0.22), 7, Color(0, 0, 0, 0), 0, 0))
	var fillc: Color = {"": GOLD.darkened(0.08), "good": JADE.lightened(0.1), "warn": Color("e0a020"), "bad": RED}[tone]
	pb.add_theme_stylebox_override("fill", sbox(fillc, 7, Color(0, 0, 0, 0), 0, 0))
	h.add_child(pb)
	var l := lbl(str(r.get("text", "")), F_M, TONE_FG[tone])
	l.custom_minimum_size = Vector2(52, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)
	var tip := tip_text(r)
	if tip != "":
		p.tip = tip
		tappable(p, func() -> void: bubble(tip, p), true)
	else:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## Rows for a town-style panel: the ones that are a share ("72%", "3/4") become lines with a bar, in two
## columns when there is room; the rest follow as chips.
func rows_view(rows: Array, width: float) -> VBoxContainer:
	var v := vbox(6)
	var grid := GridContainer.new()
	grid.columns = 2 if width >= 400.0 else 1
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fl := flow(6, 0)
	for r in rows:
		if not (r is Dictionary) or (r as Dictionary).is_empty():
			continue
		if frac_of(str(r.get("text", ""))) >= 0.0:
			grid.add_child(bar_row(r))
		else:
			fl.add_child(chip(r))
	if grid.get_child_count() > 0:
		v.add_child(grid)
	else:
		grid.free()
	if fl.get_child_count() > 0:
		v.add_child(fl)
	else:
		fl.free()
	return v

## A small dark bubble with one sentence, beside `at`; it goes away by itself.
func bubble(text: String, at: Control) -> void:
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = null
	if text == "" or bubble_layer == null or at == null or not is_instance_valid(at):
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(INK, 0.95), R_CHIP, GOLD, 1, 9))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := minf(minf(text_w(text, 17) + 24.0, 330.0), _vp.x - 16.0)
	p.custom_minimum_size = Vector2(w, 0)
	var l := lbl(text, 17, CREAM, true)
	p.add_child(l)
	bubble_layer.add_child(p)
	p.modulate.a = 0.0
	_bubble = p
	_bubble_at = at.get_global_rect()
	_bubble_t = 0.0

func _place_bubble(dt: float) -> void:
	if _bubble == null or not is_instance_valid(_bubble):
		_bubble = null
		return
	_bubble_t += dt
	var life := 2.2 + (_bubble.get_child(0) as Label).text.length() * 0.035
	if _bubble_t > life:
		_bubble.queue_free()
		_bubble = null
		return
	_bubble.reset_size()
	_bubble.size.x = _bubble.custom_minimum_size.x
	var sz := _bubble.size
	var x := clampf(_bubble_at.get_center().x - sz.x * 0.5, 8.0, _vp.x - sz.x - 8.0)
	var y := _bubble_at.position.y - sz.y - 6.0
	if y < 8.0:
		y = _bubble_at.end.y + 6.0
	_bubble.position = Vector2(x, y)
	_bubble.modulate.a = clampf(minf(_bubble_t * 8.0 - 0.3, (life - _bubble_t) * 4.0), 0.0, 1.0)

# ---------- construction ----------

func setup(game: Game, cam: CamRig, th: Thumbs, m: Node) -> void:
	g = game
	src = game
	rig = cam
	thumbs = th
	main = m
	layer = 5
	if ResourceLoader.exists("res://assets/fonts/ui.ttf"):
		font = load("res://assets/fonts/ui.ttf")
	g.changed.connect(func() -> void: _dirty = true)
	g.toast.connect(notes.news)
	g.spot.connect(notes.news.bind(true))
	g.passed.connect(_on_passed)
	g.floater.connect(_on_floater)
	g.ship_changed.connect(func() -> void:
		_dirty = true
		if sheet_kind == "trade":
			open_trade())
	g.alert.connect(func(on: bool) -> void:
		_alert = on
		if on and hidden:
			set_hidden(false)   # trouble: the player needs the interface back
		main.sfx.play("alarm" if on else "win"))
	g.sound.connect(func(n: String, at: Vector3) -> void:
		# only what happens on screen is heard
		if title == null and Rect2(Vector2.ZERO, _vp).has_point(rig.screen_of(at)):
			main.sfx.play(n))
	g.celebrate.connect(func() -> void:
		main.sfx.play("win")
		_popup(L.t("era5"), L.t("win")))
	g.run_over.connect(func() -> void:
		_dirty = true
		rui.show_result())
	_timing = "--timing" in OS.get_cmdline_user_args()
	rebuild()
	if _timing:
		print("TIMING ui built ", Time.get_ticks_msec())

## Game speed: 0 paused, 1 to 3 times. The whole world (clock, villagers, animation) follows Engine.time_scale;
## the automatic player and screenshots set their own speed and are left alone.
var speed := 1
var _last_speed := 1
var pause_btn: Button
var speed_btn: Button

func set_speed(n: int) -> void:
	speed = clampi(n, 0, 3)
	if speed > 0:
		_last_speed = speed
	if main == null or main.get("_bot") != true:
		Engine.time_scale = minf(speed * pace, maxf(speed, 8.0))
	if pause_btn:
		set_glyph(pause_btn, "play" if speed == 0 else "pause")
	if speed_btn:
		set_glyph(speed_btn, "moon" if pace > 1.5 and speed > 0 else "speed%d" % _last_speed)
		speed_btn.modulate = Color(1, 1, 1, 0.55) if speed == 0 else Color.WHITE

## The night going by faster while everyone sleeps (Moments): on top of the speed the player has chosen, up to 8 times.
var pace := 1.0

## Two dark bars slide in above and below, as in a film, for `secs` seconds (a fire, a flood, the relief after).
## They lie behind the controls, which stay usable; one touch of the map sends them away.
var _bars: Array[ColorRect] = []
var _bars_tw: Tween
func letterbox(secs: float) -> void:
	if _bars.is_empty():
		for k in 2:
			var r := ColorRect.new()
			r.color = Color(0.03, 0.02, 0.02, 0.92)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.set_anchors_preset(Control.PRESET_TOP_WIDE if k == 0 else Control.PRESET_BOTTOM_WIDE)
			r.grow_vertical = Control.GROW_DIRECTION_END if k == 0 else Control.GROW_DIRECTION_BEGIN
			r.custom_minimum_size = Vector2(0, 0)
			add_child(r)
			move_child(r, 0)
			_bars.append(r)
	if _bars_tw != null and _bars_tw.is_valid():
		_bars_tw.kill()
	var h := _vp.y * 0.085
	_bars_tw = create_tween().set_ignore_time_scale(true)
	_bars_tw.tween_method(_bars_h, _bars[0].size.y, h, 0.6).set_trans(Tween.TRANS_SINE)
	_bars_tw.tween_interval(maxf(secs, 1.0))
	_bars_tw.tween_method(_bars_h, h, 0.0, 0.8).set_trans(Tween.TRANS_SINE)

func _bars_h(h: float) -> void:
	for k in _bars.size():
		var r := _bars[k]
		r.visible = h > 0.5
		r.size = Vector2(_vp.x, h)
		r.position = Vector2(0, 0 if k == 0 else _vp.y - h)

func letterbox_off() -> void:
	if _bars_tw != null and _bars_tw.is_valid():
		_bars_tw.kill()
	if not _bars.is_empty() and _bars[0].visible:
		_bars_tw = create_tween().set_ignore_time_scale(true)
		_bars_tw.tween_method(_bars_h, _bars[0].size.y, 0.0, 0.3)

func set_pace(p: float) -> void:
	pace = p
	set_speed(speed)

## The camera goes to a place the player has asked to see (a note that was tapped). `where` says where that is from now on,
## for a scene or somebody the view should stay with (EventCam).
func go_see(p: Vector3, z := 6.5, where := Callable()) -> void:
	if p == Vector3.INF:
		return
	if main.walk.mode == "walk":   # (and back again to whoever is walked)
		if main.walk.look_out(where if where.is_valid() else func() -> Vector3: return p, z) and sheet.visible:
			close_sheet()
		return
	if main.walk.mode != "":
		main.walk.close()
	if sheet.visible:
		close_sheet()
	main.moments.eye.go(where if where.is_valid() else func() -> Vector3: return p, z)

# ----- sitting back: the interface hidden, the camera drifting from one villager to the next (Moments) -----

var tour_btn: Button
var tour_cap: Label
var danger: DangerSign      # a fire or a flood elsewhere, while the interface is hidden

const FAINT := 0.5          # the few buttons left while sitting back keep out of the picture

func tour_changed() -> void:
	var on_: bool = main.moments.touring
	_stay_look()
	tour_cap.visible = on_
	tour_cap.text = ""

## Sitting back, from the eye on the main screen: the interface goes and the programme begins (Moments, Programme).
## `soft`: it has come by itself after a while without a touch, and the interface fades away instead.
var _sit_tw: Tween
func sit_back(soft := false) -> void:
	if hidden or title != null or main.moments == null:
		return
	sit_up()
	if not soft:
		set_hidden(true)
		main.moments.start_tour()
		return
	_sit_tw = create_tween().set_ignore_time_scale(true)
	_sit_tw.tween_property(hud, "modulate:a", 0.0, Moments.SIT_FADE)
	_sit_tw.tween_callback(func() -> void:
		_sit_tw = null
		hud.modulate.a = 1.0
		set_hidden(true)
		main.moments.start_tour(true))

## "Stay here": the picture that is up is held, until the button is pressed again.
func _stay_here() -> void:
	var p: Programme = main.moments.show
	if not p.on:
		return
	p.hold(not p.held)
	_stay_look()

func _stay_look() -> void:
	var held: bool = main.moments != null and main.moments.show.held
	set_glyph(tour_btn, "play" if held else "pause")
	tour_btn.modulate.a = 0.95 if held else FAINT

func _back_to_play() -> void:
	if main.moments != null and main.moments.touring:
		main.moments.give_back()
	else:
		set_hidden(false)

## Is the interface fading for that just now?
func sitting_down() -> bool:
	return _sit_tw != null and _sit_tw.is_valid()

## It is not to be after all: the interface is there again as it was.
func sit_up() -> void:
	if sitting_down():
		_sit_tw.kill()
	_sit_tw = null
	if hud != null and is_instance_valid(hud):
		hud.modulate.a = 1.0

## Is this place of the screen on one of the few buttons left while sitting back?
func on_watch(at: Vector2) -> bool:
	return (watch_box.visible and watch_box.get_global_rect().grow(6.0).has_point(at)) or (danger != null and danger.has(at))

func tour_caption(text: String) -> void:
	if tour_cap.text != text:
		tour_cap.text = text
		var px := tour_fit(text, _vp.x)
		tour_cap.add_theme_font_size_override("font_size", int(px) if px > 0.0 else 16)

## The size of letters at which a line takes one row of a screen so wide, as the interface measures it (an upright
## phone: 720). 0: at none that could still be read.
func tour_fit(text: String, wide: float) -> float:
	var f := tour_cap.get_theme_font("font")
	for px: int in range(24, 15, -1):
		if f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= wide - 28.0:
			return px
	return 0.0

## The soft dip through the dark between two pictures that lie far apart (Programme): 0 clear .. 1 dark.
var tour_shade: ColorRect
var tour_band: TextureRect
func tour_dip(dark: float) -> void:
	if tour_shade == null or not is_instance_valid(tour_shade):
		return
	tour_shade.visible = dark > 0.001
	tour_shade.color.a = dark
	tour_cap.modulate.a = 1.0 - dark

func rebuild() -> void:
	sit_up()
	if root:
		root.queue_free()
	updaters.clear()
	_pop_upd.clear()
	chips.clear()
	chip_pan.clear()
	sheet_kind = ""
	pop_kind = ""
	pop_panel = null
	_bubble = null
	_quest_key = ""
	title = null
	picking = false
	cab_picking = false
	listing = false
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	if font:
		th.default_font = font
	th.default_font_size = 20
	_mouse_things(th)
	root.theme = th
	add_child(root)
	var vs := root.get_viewport_rect().size
	_wide = is_wide(vs)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_overlay)
	hud.add_child(overlay)
	floats = Control.new()
	floats.set_anchors_preset(Control.PRESET_FULL_RECT)
	floats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(floats)
	_floaters.clear()

	alert_frame = Panel.new()
	alert_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	alert_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert_frame.add_theme_stylebox_override("panel", sbox(Color(0, 0, 0, 0), 0, Color(0.9, 0.15, 0.1, 0.8), 10, 0))
	alert_frame.visible = false
	root.add_child(alert_frame)

	_build_top()

	# quest chip
	quest_box = PanelContainer.new()
	hud.add_child(quest_box)
	tappable(quest_box, func() -> void:
		if quest_tool():   # it asks for land to be cleared: straight to the tool
			main.sfx.play("tap")
			start_place("tebang")
			return
		quest_open = not quest_open
		_dirty = true)

	# toasts
	toasts = Control.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(toasts)
	notes.make()

	# bottom bar: the three things the player does
	bar = hbox(10)
	hud.add_child(bar)
	var slim := vs.x < 560.0   # four buttons side by side on a narrow phone
	for e: Array in [["build", open_build, 0], ["hero", open_heroes, 1], ["book", func() -> void: book.open(), 1], ["trade", open_trade, 1]]:
		var b := ibtn(e[0], e[1], e[2], L.t({"hero": "heroes"}.get(e[0], e[0])), 26 if slim else 30)
		b.add_theme_font_size_override("font_size", 18 if slim else 21)
		b.custom_minimum_size = Vector2(96 if slim else 118, 56)
		bar.add_child(b)
		if e[0] == "trade":
			trade_btn = b
		elif e[0] == "book":
			book_btn = b

	# sheet: one panel at a time (build menu, a building, heroes, trade, settings, the village)
	sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", sbox(PAPER, R_PANEL, TEAK, 3, 12))
	sheet.visible = false
	hud.add_child(sheet)
	var sv := vbox(GAP)
	sheet.add_child(sv)
	var head := hbox(GAP)
	sv.add_child(head)
	head_box = hbox(GAP)
	head_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_box)
	var x := ibtn("close", close_sheet, 1)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(x)
	sheet_scroll = ScrollContainer.new()
	sheet_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # (sheet_more shows it, without taking room)
	sheet_scroll.scroll_deadzone = 12
	sheet_scroll.scroll_started.connect(func() -> void: _slid = true)
	sv.add_child(sheet_scroll)
	sheet_body = vbox(GAP)
	sheet_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_scroll.add_child(sheet_body)
	sheet_more = Control.new()
	sheet_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_more.draw.connect(_draw_more)
	sheet.add_child(sheet_more)

	# placement bar: picture, name and hint, turn; then the two choices in words. On an upright phone in two rows
	place_bar = PanelContainer.new()
	place_bar.add_theme_stylebox_override("panel", sbox(PAPER, R_PANEL, TEAK, 3, 8))
	place_bar.visible = false
	hud.add_child(place_bar)
	var pb := vbox(6)
	place_bar.add_child(pb)
	place_opts = ScrollContainer.new()
	place_opts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place_opts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	place_opts.scroll_deadzone = 12
	place_opts.visible = false
	pb.add_child(place_opts)
	var ph := hbox(GAP)
	pb.add_child(ph)
	place_pic = icon("none", 52)
	ph.add_child(place_pic)
	var pv := vbox(0)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_child(pv)
	place_lbl = lbl("", 20 if _wide else 23, MAROON)
	pv.add_child(place_lbl)
	place_hint = lbl("", 18 if _wide else 24, INK, true)
	pv.add_child(place_hint)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place_extra = hbox(GAP)
	ph.add_child(place_extra)
	turn_btn = ibtn("rotate", turn_ghost, 1, "", 30)
	turn_btn.custom_minimum_size = Vector2(60, 58) if _wide else Vector2(84, 68)
	place_extra.add_child(turn_btn)
	place_line = ph
	var pr := ph
	if not _wide:
		pr = hbox(GAP)
		pb.add_child(pr)
	place_no = btn(L.t("cancel"), cancel_place, 1, 20 if _wide else 25)
	place_no.custom_minimum_size = Vector2(96, 58) if _wide else Vector2(150, 82)
	pr.add_child(place_no)
	place_ok = btn("", confirm_place, 2, 22)
	place_ok.size_flags_horizontal = Control.SIZE_FILL if _wide else Control.SIZE_EXPAND_FILL
	pr.add_child(place_ok)
	var gv := vbox(0)
	gv.set_anchors_preset(Control.PRESET_FULL_RECT)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_ok.add_child(gv)
	place_go = lbl("", 21 if _wide else 29, CREAM)
	place_go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(place_go)
	place_price = hbox(6)
	place_price.alignment = BoxContainer.ALIGNMENT_CENTER
	place_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.add_child(place_price)
	about = BuildCard.new(self)
	about.hang(pb, ph)
	place_row = pr
	lay = Later.of("laying").new(self)
	lay.make(pb)

	# popovers (the stores), closed by a tap anywhere else
	pop_layer = Control.new()
	pop_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pop_layer.visible = false
	pop_layer.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			close_pop())
	hud.add_child(pop_layer)

	bubble_layer = Control.new()
	bubble_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bubble_layer)

	# what is left on screen when the interface is hidden
	tour_shade = ColorRect.new()   # (under the few buttons, over everything else)
	tour_shade.color = Color(0.05, 0.035, 0.07, 0.0)
	tour_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tour_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	tour_shade.visible = false
	root.add_child(tour_shade)
	watch_box = hbox(6)   # faint: a photograph, "stay here" (the picture that is up is held until it is pressed again), back to playing
	watch_box.visible = false
	root.add_child(watch_box)
	var snap := ibtn("camera", func() -> void: book.photo(), 1)
	snap.modulate.a = FAINT
	watch_box.add_child(snap)
	tour_btn = ibtn("pause", _stay_here, 1)
	tour_btn.modulate.a = FAINT
	watch_box.add_child(tour_btn)
	eye_btn = ibtn("close", _back_to_play, 1)
	eye_btn.modulate.a = FAINT
	watch_box.add_child(eye_btn)
	danger = DangerSign.new(self)
	tour_cap = lbl("", 24, CREAM)
	tour_cap.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	tour_cap.add_theme_constant_override("outline_size", 5)
	tour_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tour_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tour_cap.visible = false
	root.add_child(tour_cap)
	var gr := Gradient.new()   # a soft dusk under the line of words, so that it reads on bright grass as on dark water
	gr.set_color(0, Color(0.1, 0.05, 0.03, 0.0))
	gr.set_color(1, Color(0.1, 0.05, 0.03, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 4
	gt.height = 64
	gt.fill_to = Vector2(0, 1)
	tour_band = TextureRect.new()
	tour_band.texture = gt
	tour_band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tour_band.stretch_mode = TextureRect.STRETCH_SCALE
	tour_band.show_behind_parent = true
	tour_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tour_cap.add_child(tour_band)
	hud.visible = not hidden
	fui = FestUI.new(self)  # fest
	rui = RunUI.new(self)
	book = BookUI.new(self)
	book.btn = book_btn
	order_box = PanelContainer.new()
	order_box.visible = false
	hud.add_child(order_box)
	hud.move_child(order_box, quest_box.get_index())
	order_box.tooltip_text = L.t("orders")
	tappable(order_box, open_orders)
	_order_key = ""
	me_box = PanelContainer.new()
	me_box.visible = false
	hud.add_child(me_box)
	hud.move_child(me_box, quest_box.get_index())
	tappable(me_box, func() -> void:
		main.sfx.play("tap")
		if g.bonds.my_unit() != null:
			book.open_me()
		else:
			main.walk.as_me())
	me_box.tooltip_text = L.t("walk_as")
	_me_key = ""
	kui = KisahUI.new(self)
	pui = RepaveUI.new(self)
	compass = Compass.new(self)   # (over the map and its chips, under the pages and the title)
	root.add_child(compass)
	root.move_child(compass, hud.get_index() + 1)
	var guide_was = tutor
	tutor = Later.of("tutor").new(self, tutor != null and tutor.on)
	if guide_was != null:
		tutor.take_over(guide_was)
	news = UpdateNote.new(self)
	code_note = CodeNote.new(self)
	turn_note = TurnNote.new(self)
	home_note = HomeNote.new(self)

	_vp = Vector2.ZERO
	_dirty = true
	_layout()

## What a mouse meets: the name of an icon, on a ground of its own, and the bar at the side of a list, whose handle is darker
## than its track.
func _mouse_things(th: Theme) -> void:
	var sb := sbox(PAPER, R_CHIP, TEAK, 2, 4)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	th.set_stylebox("panel", "TooltipPanel", sb)
	th.set_color("font_color", "TooltipLabel", INK)
	th.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	th.set_constant("outline_size", "TooltipLabel", 0)
	th.set_font_size("font_size", "TooltipLabel", 18)
	for kind: String in ["VScrollBar", "HScrollBar"]:   # (8 wide, as it always was: the lists are measured for that)
		th.set_stylebox("scroll", kind, sbox(Color(TEAK, BAR_TRACK), 3, Color(0, 0, 0, 0), 0, 0))
		th.set_stylebox("scroll_focus", kind, sbox(Color(TEAK, BAR_TRACK), 3, Color(0, 0, 0, 0), 0, 0))
		th.set_stylebox("grabber", kind, sbox(Color(TEAK, BAR_HANDLE), 3, Color(0, 0, 0, 0), 0, 4))
		th.set_stylebox("grabber_highlight", kind, sbox(TEAK, 3, Color(0, 0, 0, 0), 0, 4))
		th.set_stylebox("grabber_pressed", kind, sbox(TEAK, 3, Color(0, 0, 0, 0), 0, 4))

const BAR_TRACK := 0.16
const BAR_HANDLE := 0.85

func _vsep() -> Control:
	var c := ColorRect.new()
	c.color = Color(TEAK, 0.3)
	c.custom_minimum_size = Vector2(2, 30)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## A figure in the top bar: picture + number, tappable. Returns its label.
func _top_chip(key: String, icon_key: String, minw: float, cb: Callable) -> Label:
	var p := PanelContainer.new()
	var sb := sbox(Color(0, 0, 0, 0), R_CHIP, Color(0, 0, 0, 0), 0, 0)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(0, TOUCH)
	var h := hbox(4)
	p.add_child(h)
	var ic := icon(icon_key, 30)
	h.add_child(ic)
	var l := lbl("", 21)
	l.custom_minimum_size = Vector2(minw, 0)
	h.add_child(l)
	tappable(p, func() -> void: cb.call(p))
	p.tooltip_text = L.t({"food": "tip_food"}.get(key, key))
	chip_box.add_child(p)
	chips[key] = l
	chip_pan[key] = p
	if key == "happy":
		happy_icon = ic
	return l

func _build_top() -> void:
	var style := sbox(Color(PAPER, 0.94), R_PANEL, TEAK, 2, 4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", style)
	hud.add_child(top)
	var trow := hbox(GAP)
	top.add_child(trow)
	dial = Control.new()
	dial.custom_minimum_size = Vector2(40, 40)
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_dial)
	trow.add_child(dial)
	var tv := vbox(-3)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.add_child(tv)
	place_name = lbl("", 16, MAROON)
	tv.add_child(place_name)
	era_lbl = lbl("", 14, TEAK)
	tv.add_child(era_lbl)
	chip_box = hbox(2)
	pill2 = null
	if _wide:
		trow.add_child(_vsep())
		trow.add_child(chip_box)
	else:
		pill2 = PanelContainer.new()
		pill2.add_theme_stylebox_override("panel", style)
		hud.add_child(pill2)
		pill2.add_child(chip_box)
	# people (with the idle ones as a badge), happiness when the game has it, food, gold, then all the stores
	_top_chip("pop", "people", 46, func(_p: Control) -> void: open_town())
	idle_box = PanelContainer.new()
	idle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idle_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var isb := sbox(JADE, 9, Color(0, 0, 0, 0), 0, 1)
	isb.content_margin_left = 4.0
	isb.content_margin_right = 7.0
	idle_box.add_theme_stylebox_override("panel", isb)
	var ih := hbox(1)
	idle_box.add_child(ih)
	ih.add_child(icon("idle", 20, true))
	var il := lbl("", 16, CREAM)
	ih.add_child(il)
	chips["idle"] = il
	(chip_pan["pop"] as Control).get_child(0).add_child(idle_box)
	_top_chip("happy", "smile", 30, func(_p: Control) -> void: open_town())
	_top_chip("food", "food", 40, func(p: Control) -> void: bubble(L.t("tip_food"), p))
	_top_chip("emas", "emas", 52, func(p: Control) -> void: bubble("%s — %s" % [L.t("emas"), L.t("tip_emas")], p))
	_top_chip("stores", "box", 0, func(_p: Control) -> void: open_stores())
	(chips["stores"] as Label).visible = false
	(chip_pan["stores"] as Control).get_child(0).add_child(icon("down", 16))
	# pause, speed, hide, menu
	btn_box = hbox(6)
	hud.add_child(btn_box)
	pause_btn = ibtn("pause", func() -> void: set_speed(0 if speed > 0 else maxi(1, _last_speed)), 1)
	btn_box.add_child(pause_btn)
	speed_btn = ibtn("speed1", func() -> void: set_speed(maxi(1, _last_speed) % 3 + 1), 1)
	btn_box.add_child(speed_btn)
	set_speed(speed)
	sit_btn = ibtn("eye", func() -> void: sit_back(), 1)   # sitting back. No word on it: every bit of width here is room a note has (Notes._room)
	btn_box.add_child(sit_btn)
	btn_box.add_child(ibtn("menu", open_settings, 1))

## The little clock: the sun crosses by day, the moon by night.
func _draw_dial() -> void:
	if g == null or g.sky == null:
		return
	var c := Vector2(20, 20)
	var r := 18.0
	var t: float = g.sky.t
	var night: float = g.sky.night
	dial.draw_circle(c, r, Color("9ad2ee").lerp(Color("f0a868"), clampf(1.0 - absf(night - 0.4) * 2.5, 0.0, 1.0) * 0.8).lerp(Color("232f58"), smoothstep(0.45, 1.0, night)), true, -1.0, true)
	var by_day := t < 0.5
	var a := PI * (1.0 - (t if by_day else t - 0.5) / 0.5)
	var p := c + Vector2(cos(a) * 11.0, 5.0 - sin(a) * 13.0)
	if by_day:
		dial.draw_circle(p, 5.2, Color("ffd24a"), true, -1.0, true)
		dial.draw_arc(p, 5.2, 0, TAU, 20, Color("e39a1c"), 1.2, true)
	else:
		dial.draw_circle(p, 4.8, Color("f6ecc0"), true, -1.0, true)
		dial.draw_circle(p + Vector2(2.4, -1.4), 4.0, Color("232f58"), true, -1.0, true)
	var land := PackedVector2Array()
	var a0 := asin(8.0 / r)
	for k in 13:
		var an := lerpf(a0, PI - a0, k / 12.0)
		land.append(c + Vector2(cos(an), sin(an)) * r)
	dial.draw_colored_polygon(land, Color("5c9a48").lerp(Color("1d3a2c"), night))
	if g.sky.raining:
		for k in 3:
			dial.draw_line(c + Vector2(-7 + k * 7, -9), c + Vector2(-9 + k * 7, -3), Color("d4ecff"), 1.6, true)
	dial.draw_arc(c, r, 0, TAU, 40, TEAK, 2.4, true)

func _insets(s: Vector2) -> Vector2:
	# keep clear of notches and rounded corners
	if notch != Vector2.ZERO:
		return notch
	var it := 0.0
	var ib := 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.y > 0 and safe.size.y > 0:
			var k := s.y / float(win.y)
			it = maxf(0.0, safe.position.y * k)
			ib = maxf(0.0, (win.y - safe.end.y) * k)
	elif OS.has_feature("web"):   # (on the whole screen: opened from a phone's home screen)
		return Vector2(HomeNote.edge[0], HomeNote.edge[2]) * s.y
	return Vector2(it, ib)

## The same at the left and at the right: a phone held sideways has its camera hole (and as much again) there.
var notch_side := Vector2.ZERO   # checks: as if there were one
func _sides(s: Vector2) -> Vector2:
	if notch_side != Vector2.ZERO:
		return notch_side
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.x > win.y and safe.size.x > 0:
			var k := s.x / float(win.x)
			return Vector2(maxf(0.0, safe.position.x * k), maxf(0.0, (win.x - safe.end.x) * k))
	elif OS.has_feature("web"):
		return Vector2(HomeNote.edge[3], HomeNote.edge[1]) * s.x
	return Vector2.ZERO

## Is this screen laid out as a wide one? One that is nearly square (a folding phone turned on its side) has no room beside
## things: it is laid out like an upright one.
static func is_wide(s: Vector2) -> bool:
	return s.x > s.y * 1.2

func _layout() -> void:
	var s := root.get_viewport_rect().size
	if _vp != Vector2.ZERO and is_wide(s) != _wide:
		_reflow()
		return
	_vp = s
	var ins := _insets(s)
	_inset_b = ins.y
	_side = _sides(s)
	var m := 8.0
	var left := m + _side.x
	var right := s.x - m - _side.y
	top.reset_size()
	top.position = Vector2(left, m + ins.x)
	btn_box.reset_size()
	btn_box.position = Vector2(right - btn_box.size.x, m + ins.x + maxf(0.0, (top.size.y - btn_box.size.y) * 0.5))
	var ty := top.position.y + top.size.y
	if pill2 != null:
		pill2.reset_size()
		pill2.position = Vector2(left, ty + 4.0)
		ty = pill2.position.y + pill2.size.y
	_top_bottom = ty
	quest_box.reset_size()
	quest_box.size.x = quest_box.custom_minimum_size.x
	quest_box.position = Vector2(left, ty + 6.0)
	if fui != null: fui.layout()  # fest
	_order_chip()
	_me_chip()
	kui.layout()
	notes.layout()
	bar.reset_size()
	bar.position = Vector2((s.x - bar.size.x) * 0.5, s.y - bar.size.y - m - ins.y)
	_place_sheet()
	_clear_edge()
	if place_bar.visible:
		place_bar.reset_size()
		place_bar.position = Vector2((s.x - place_bar.size.x) * 0.5, s.y - place_bar.size.y - m - ins.y)
	_place_pop()
	pui.layout()
	watch_box.reset_size()
	watch_box.position = Vector2(right - watch_box.size.x, m + ins.x)
	tour_cap.size = Vector2(s.x, 36)
	tour_cap.position = Vector2(0, s.y - 60.0 - ins.y)
	tour_band.position = Vector2(0, -64.0)
	tour_band.size = Vector2(s.x, 124.0 + ins.y)
	if title:
		title.size = s
		if picking and (s.x > s.y) != _pick_wide:
			_draw_sites()
		elif cab_picking and (s.x > s.y) != _pick_wide:
			rui.show_picker(_pick_back)

## What lies at the edge of the screen (the quest, the day's feast, the orders) lies under an open sheet, and one that
## is half covered by it is not seen at all: a cut word above a panel is only unrest.
func _clear_edge() -> void:
	var at := sheet.get_global_rect() if sheet.visible else Rect2()
	for c: Control in [quest_box, order_box, me_box, kui.chip, fui.box if fui != null else null]:
		if c != null:
			var off := at.has_area() and c.visible and at.intersects(c.get_global_rect())
			c.modulate.a = 0.0 if off else 1.0
			c.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if off else Control.MOUSE_BEHAVIOR_INHERITED   # (what is not seen is not pressed)

## Does one of the chips, bars or notes of the game lie over this part of the picture? (What is said and shown over people's
## heads keeps out from under them.)
func under_chips(r: Rect2) -> bool:
	return standing().any(func(c: Rect2) -> bool: return c.intersects(r))

## All that stands on the screen and would hide what people say: the chips, bars and notes, and those of whoever is walked.
func standing() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if compass != null and compass.visible:
		out.append(compass.get_global_rect())
	var w: Walk = main.walk
	for c: Control in [w.card, w.err_box, w.find_box, w.meet.box] + (w.acts.get_children() if w.acts.visible else []):
		if c != null and c.is_visible_in_tree():
			out.append(c.get_global_rect())
	for c: Node in hud.get_children():
		var over: Array = [c] if c is PanelContainer or c == bar or c == btn_box else c.get_children()   # (the notes, the day's scores)
		for p: Node in over:
			if (p is PanelContainer or p is HBoxContainer) and (p as Control).is_visible_in_tree():
				out.append((p as Control).get_global_rect())
	return out

## A building's panel, the village and the menus sit at the side in landscape and at the bottom in portrait;
## the build menu is a strip along the bottom.
func _sheet_w() -> float:
	var full := _vp.x - 16.0 - 2.0 * maxf(_side.x, _side.y)
	if sheet_kind == "contract":
		return full
	if sheet_kind == "build":
		return minf(full, 1060.0)
	if sheet_kind == "book" and _wide:   # one width for all its pages, or the tabs would move under the finger: pictures side by side; with an album an open book, a picture on either side
		return minf(full, 820.0 if not g.album.pics.is_empty() else 660.0)
	return minf(full, 440.0 if _wide else 720.0)

func _sheet_max_h() -> float:
	return _vp.y - _top_bottom - 14.0 - _inset_b

func _place_sheet() -> void:
	if not sheet.visible:
		return
	var w := _sheet_w()
	sheet.custom_minimum_size = Vector2(w, 0)
	_fit_sheet()
	sheet.reset_size()
	sheet.size.x = w
	w = sheet.size.x   # (a wide row can make it a little wider: then it grows inwards, not over the edge)
	var side := _wide and sheet_kind != "build" and sheet_kind != "contract"
	var x := _vp.x - w - 8.0 - _side.y if side else (_vp.x - w) * 0.5
	sheet.position = Vector2(x, maxf(_top_bottom + 6.0, _vp.y - sheet.size.y - 8.0 - _inset_b))

var _slid := false            # the finger that is down has moved a list: letting go is not a tap
var _open_key := ""           # what the sheet shows, and how far it and a list of its own were scrolled:
var _open_at := Vector2i.ZERO   # a sheet that is made again after a press stays where it was
var _keep_at := Vector2i.ZERO
var _keep_n := 0
var _keep_sel: Game.Bld
var _more_sig := Vector4.ZERO

## The list a sheet scrolls by itself (heroes, the book...), if it has one.
func _own_list() -> ScrollContainer:
	for c in sheet_body.get_children():
		if c is ScrollContainer and (c as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and not c.is_queued_for_deletion():
			return c
	return null

## Never taller than the room there is. A sheet with a list of its own gets a shorter list; any other scrolls whole.
func _fit_sheet() -> void:
	var room := _sheet_max_h() - sheet.get_theme_stylebox("panel").get_minimum_size().y - (head_box.get_parent() as Control).get_combined_minimum_size().y - GAP
	var need := sheet_body.get_combined_minimum_size().y
	var own := _own_list()
	if own != null:
		var h := own.custom_minimum_size.y
		if not own.has_meta("cut") or h != float(own.get_meta("cut")):
			own.set_meta("ask", h)   # the height the sheet itself has just given it
		var ask: float = own.get_meta("ask")
		var cut := clampf(floorf(room - (need - h)), minf(ask, 120.0), ask)
		own.set_meta("cut", cut)
		if cut != h:
			own.custom_minimum_size.y = cut
			need += cut - h
	sheet_scroll.custom_minimum_size.y = minf(need, floorf(room))
	if _keep_n > 0:   # made again: back to where it was, as soon as there is something to scroll
		_keep_n -= 1
		if sel == _keep_sel:
			_scroll_to(sheet_scroll, _keep_at.x)
			if own != null:
				_scroll_to(own, _keep_at.y)
		elif _keep_n > 0:
			_keep_n = 0
			sheet_scroll.scroll_vertical = 0
	else:
		_open_at = Vector2i(sheet_scroll.scroll_vertical, own.scroll_vertical if own != null else 0)
	var sig := Vector4(sheet_scroll.scroll_vertical, need, sheet_scroll.size.y, sheet_scroll.position.y)
	if sig != _more_sig:
		_more_sig = sig
		sheet_more.queue_redraw()

func _scroll_to(sc: ScrollContainer, y: int) -> void:
	var sb := sc.get_v_scroll_bar()
	sb.max_value = maxf(sb.max_value, y + sb.page)   # (not measured yet in the frame it is made; the container sets it right)
	sc.scroll_vertical = y

## Where the sheet goes on above or below: it fades into the paper there, and a slim bar beside it says how far.
func _draw_more() -> void:
	var at := (sheet_scroll.get_parent() as Control).position + sheet_scroll.position - sheet_more.position
	_draw_fade(sheet_more, at, sheet_scroll.size, sheet_body.get_combined_minimum_size().y, float(sheet_scroll.scroll_vertical))

## The same for anything that slides (a sheet, a card): `on` is drawn on, the list lies at `at` with `size`, is `all` high and has slid `y`.
func _draw_fade(on: Control, at: Vector2, size: Vector2, all: float, y: float) -> void:
	var h := size.y
	var over := all - h
	if over < 2.0:
		return
	var w := size.x
	var none := Color(PAPER, 0.0)
	var up := minf(y, 30.0)
	if up > 1.0:
		on.draw_polygon([at, at + Vector2(w, 0), at + Vector2(w, up), at + Vector2(0, up)], [PAPER, PAPER, none, none])
	var down := minf(over - y, 30.0)
	if down > 1.0:
		var b := at + Vector2(0, h)
		on.draw_polygon([b - Vector2(0, down), b + Vector2(w, -down), b + Vector2(w, 0), b], [none, none, PAPER, PAPER])
	var x := at.x + w + 3.5
	var bar_h := maxf(36.0, h * h / all)
	on.draw_line(Vector2(x + 2.0, at.y + 2.0), Vector2(x + 2.0, at.y + h - 2.0), Color(TEAK, BAR_TRACK), 4.0)
	on.draw_style_box(sbox(Color(TEAK, BAR_HANDLE), 2, Color(0, 0, 0, 0), 0, 0), Rect2(x, at.y + (h - bar_h) * clampf(y / over, 0.0, 1.0), 4.0, bar_h))

## A finger comes down on the sheet: whatever it lands on lets the drag through to the list it lies in, so that a
## swipe may begin on a tile, a card or a text (Godot then takes the press back). Bars to drag keep it for themselves.
static var fingers := DisplayServer.is_touchscreen_available()   # what the player uses: fingers on glass, or a mouse and keys

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		fingers = true
	elif ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION or ev is InputEventKey and ev.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D]:
		fingers = false
	if tutor != null:
		tutor.saw(ev)
	if lay != null:
		lay.saw(ev)
	if ev.is_action_pressed("ui_cancel") and is_instance_valid(rig) and is_instance_valid(rig.front_row):
		close_card()
		get_viewport().set_input_as_handled()
		return
	if not ev is InputEventMouseButton or sheet == null or not is_instance_valid(sheet):
		return
	var on_card := card_open()   # (a card slides in the same way)
	if not on_card and not sheet.is_visible_in_tree():
		return
	if not ev.pressed:
		if Engine.time_scale <= 0.0:   # paused: Godot works out the glide with a time of nought, and the list would be gone
			for sc in (_card_pan if on_card else sheet).find_children("*", "ScrollContainer", true, false):
				sc.set_process_internal(false)
		return
	_slid = false
	var walk: Array[Node] = [_card_box if on_card else sheet_body]
	while not walk.is_empty():
		var n: Node = walk.pop_back()
		walk.append_array(n.get_children())
		if n is ScrollContainer:
			if not n.has_meta("slides"):
				n.set_meta("slides", true)
				(n as ScrollContainer).scroll_started.connect(func() -> void: _slid = true)
		elif n is Control and not n is Slider and not n is ScrollBar and not n is LineEdit and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS

## A sheet, a card or the stores lie over the land and its buttons.
func covered() -> bool:
	return sheet.visible or card_open() or rui.modal_open() or pop_kind != ""

## One step back (Main._step_back): what lies on top is put away, one thing a press. False: there was nothing.
func step_back() -> bool:
	if card_open():
		close_card()
	elif picking or cab_picking or listing:
		_pick_back.call()
	elif rui.modal_open():
		rui.modal_back()
	elif pop_kind != "":
		close_pop()
	elif sheet.visible and sheet_kind == "fest_card":   # a day of the calendar: back to the calendar
		fui.open_year(true)
	elif sheet.visible and sheet_kind == "book" and BookUI.tab == "album" and book.album.back():   # a picture of the album: back to its page
		pass
	elif sheet.visible or not placing.is_empty():
		cancel_place()
		close_sheet()
	elif hidden and title == null:
		if main.moments != null and main.moments.touring:
			main.moments.give_back()
		else:
			set_hidden(false)
	else:
		return false
	return true

## The screen turned: lay everything out again and bring back what was open.
func _reflow() -> void:
	var kind := sheet_kind
	var b := sel
	var had_title := title != null
	var was_pick := picking
	var was_cab := cab_picking
	var was_list := listing
	var was_pop := pop_kind
	var had_modal = rui.modal_open()
	var typed := _cloud_typed
	var page := card_page.duplicate() if card_open() else []
	var card: Control = null   # any other card goes over as it is, with the buttons that were put on it
	if card_open():
		if page.is_empty():
			card = _card_dim
			root.remove_child(card)
		else:
			_card_dim.remove_meta("done")   # (not closed by the player)
	cancel_place()
	rebuild()
	_back_up(kind, b, had_title, was_pick, was_cab, was_list, was_pop, had_modal, typed)
	if card != null:
		root.add_child(card)
		root.move_child(card, bubble_layer.get_index())
	if not page.is_empty():
		if page[0] == "book":
			Later.of("card_view").again(self)
		else:
			kui.again(page)

func _back_up(kind: String, b: Game.Bld, had_title: bool, was_pick: bool, was_cab: bool, was_list: bool, was_pop: String, had_modal: bool, typed: String) -> void:
	if had_title:
		if was_cab:
			rui.show_picker(_pick_back)
		elif was_pick:
			_draw_sites()
		elif was_list:
			show_kampungs()
		else:
			show_title()
		return
	if hidden:   # the few buttons that are left, or nothing would bring the rest back
		watch_box.visible = true
		tour_changed()
	if had_modal:
		rui.modal_again()
	if was_pop == "stores":
		open_stores()
	match kind:
		"kampungs": open_kampungs()
		"cloud": open_cloud(typed)
		"log": open_log()
		"licences": About.open(self, About.page)
		"board_entry": open_board_entry(_entry[0], _entry[1])
		"feast": fui.open_feast()
		"year": fui.open_year()
		"fest_card": FestCard.open(fui, FestCard.shown, FestCard.shown_comm)
		"memorial": book.open_memorial(BookUI.gone_rec)
		"build": open_build()
		"heroes": open_heroes()
		"trade": open_trade()
		"market": open_market()
		"studies": open_studies()
		"planner": open_planner()
		"board": open_board()
		"settings": open_settings()
		"town": open_town()
		"orders": open_orders()
		"book": book.open()
		"life": book.reopen_life()
		"me": book.open_me()
		"name": book.open_name()
		"contract": open_contract()
		"info":
			if b != null and g.stands(b):   # site
				open_info(b)

var _timing := false
var _frames := 0
var _pend_from := 0
var _pend_n := 0
var _pend_frames := 0
var _pend_worst := 0.0

func _process(dt: float) -> void:
	if _timing:   # --timing: when the interface first runs, and how long queued pictures take to appear
		var pn := thumbs.pending()
		if _frames < 3:
			_frames += 1
			print("TIMING ui frame %d at %d ms, pictures still to draw: %d" % [_frames, Time.get_ticks_msec(), pn])
		if pn > 0 and _pend_from == 0:
			_pend_from = Time.get_ticks_msec()
			_pend_n = pn
			_pend_frames = 0
			_pend_worst = 0.0
		elif _pend_from > 0:
			_pend_frames += 1
			_pend_worst = maxf(_pend_worst, dt * 1000.0 / maxf(Engine.time_scale, 0.01))
			_pend_n = maxi(_pend_n, pn)
			if pn == 0:
				print("TIMING %d pictures drawn in %d ms over %d frames (longest frame %d ms), done at %d ms" % [_pend_n, Time.get_ticks_msec() - _pend_from, _pend_frames, int(_pend_worst), Time.get_ticks_msec()])
				_pend_from = 0
	# (where the scripts are too slow, everything is only put in its place now and then: nothing moves but by a new text)
	if Turns.now() < 2 or _dirty or sheet.visible or not placing.is_empty() or title != null or Engine.get_process_frames() % Turns.now() == 0 or root.get_viewport_rect().size != _vp:
		_layout()
	if rui != null:
		rui.tick()
	if _dirty:
		_dirty = false
		_refresh()
	var now_ms := Luck.ms()
	if now_ms - _tick > 400.0:
		_tick = now_ms
		_dirty = true   # dusk, dawn and people on the move change what the panels say
	_place_bubble(dt if Engine.time_scale <= 0.0 else dt / Engine.time_scale)
	if card_open():
		_fit_card()
	if not _bubble_pending.is_empty():
		_bubble_pending[2] = int(_bubble_pending[2]) - 1
		if int(_bubble_pending[2]) <= 0:
			bubble(_bubble_pending[0], _bubble_pending[1])
			_bubble_pending = []
	if _reveal_n > 0:
		_reveal_n -= 1
		if _reveal_n == 0:
			_reveal()
	# floating numbers
	for f: Dictionary in _floaters.duplicate():
		f["t"] = float(f["t"]) + dt
		var t: float = f["t"]
		var n: Control = f["node"]
		if t > 1.5:
			n.queue_free()
			_floaters.erase(f)
			continue
		var p := rig.screen_of(f["pos"])
		n.position = p + Vector2(-n.size.x * 0.5, -30.0 - t * 46.0)
		n.pivot_offset = n.size * 0.5
		var q := minf(t / 0.24, 1.0)
		n.scale = Vector2.ONE * (0.4 + 0.6 * q + 0.32 * sin(q * PI))   # it springs up
		n.modulate.a = clampf((1.5 - t) * 2.5, 0.0, 1.0)
	alert_frame.visible = _alert
	if _alert:
		alert_frame.modulate.a = 0.45 + 0.4 * sin(Luck.ms() * 0.006)
	overlay.queue_redraw()
	news.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))
	code_note.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))
	home_note.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))   # (before the other: an iPhone's kampung is best begun on the home screen)
	turn_note.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))
	tutor.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))
	lay.tick()
	danger.tick(minf(dt / maxf(Engine.time_scale, 0.01), 0.1))
	if not placing.is_empty() and ghost:
		ghost.position.y = 0.06 + 0.04 * sin(Luck.ms() * 0.005)
		ghost_tile.position.y = 0.045 - ghost.position.y   # (the building hovers, the plot stays on the ground)
		ghost_edge.position.y = ghost_tile.position.y + 0.006
		about.tick()

## The happiness row, when the game has one: the town row whose picture is a face.
func _happy_row() -> Dictionary:
	if src.has_method("town_rows"):
		var rows = src.call("town_rows")
		if rows is Array:
			for r in rows:
				if r is Dictionary and str(r.get("icon", "")) in ["smile", "sad"]:
					return r
	var h = g.get("happiness")
	if h is float or h is int:
		return row("smile" if float(h) >= 50.0 else "sad", str(int(round(float(h)))), "" if float(h) >= 50.0 else "bad")
	return {}

func _refresh() -> void:
	chips["pop"].text = "%d/%d" % [g.pop, g.pop_cap]
	chips["pop"].add_theme_color_override("font_color", RED if g.homeless > 0 else INK)
	chips["idle"].text = str(g.free_pop)
	idle_box.visible = g.free_pop > 0
	var hr := _happy_row()
	(chip_pan["happy"] as Control).visible = not hr.is_empty()
	if not hr.is_empty():
		happy_icon.texture = tex_of(str(hr["icon"]), 30)
		chips["happy"].text = str(hr.get("text", ""))
		chips["happy"].add_theme_color_override("font_color", TONE_FG.get(str(hr.get("tone", "")), INK))
	var fd := g.food_days()
	if g.hungry:
		chips["food"].text = "0"
	elif fd >= 99.0:
		chips["food"].text = L.t("food_fine")
	else:
		chips["food"].text = L.t("n_days", ["%.1f" % fd if fd < 9.95 else "9+"])
	chips["food"].add_theme_color_override("font_color", RED if (g.hungry or fd < 0.5) else (AMBER if fd < 1.5 else TONE_FG["good"]))
	chips["emas"].text = num(g.res["emas"])
	var full := false
	for k: String in D.RES:
		if k != "emas" and float(g.res[k]) >= g.cap - 0.5:
			full = true
	(chip_pan["stores"] as Control).modulate = Color(1.0, 0.55, 0.5) if full else Color.WHITE
	place_name.text = book.title() if g.run == null else Cabaran.title(g.run.id)
	book.refresh()
	era_lbl.text = "%s · %s" % [L.t("day", [g.day]), L.t("era%d" % g.istana_lvl())]
	dial.queue_redraw()
	_quest_draw()
	trade_btn.visible = g.find("pelabuhan") != null
	var docked: bool = not g.ship.is_empty() and g.ship.get("docked", false)
	trade_btn.text = L.t("trade") + (" ●" if docked else "")
	if sheet_kind == "info" and sel != null:
		if not g.stands(sel):   # site
			close_sheet()
		elif sel.lvl != sel_lvl or sel_work != g.works.busy(sel):   # site
			open_info(sel)
	for u in updaters:
		u.call()
	for u in _pop_upd:
		u.call()
	pui.layout()

# ---------- quest chip ----------

## Does the task ask for land to be cleared, and is nothing in hand? Then a tap on it takes up the tool.
func quest_tool() -> bool:
	return g.run == null and not g.quest_ok and g.quest_id() == "q_buka" and placing.is_empty()

## Collapsed: picture, the task cut short, progress. A tap opens it: the whole task and what it pays.
## When the task is done the chip turns green and holds the claim button.
func _quest_draw() -> void:
	if g.run != null:   # a short run has a chip of its own
		_quest_key = ""
		rui.quest_draw()
		return
	var done := g.quest >= D.QUESTS.size()
	var prog := g.quest_progress()
	var key := "%s|%s|%s|%d|%d|%d" % [g.quest_id(), str(g.quest_ok), str(quest_open), prog[0], prog[1], L.lang]
	if key == _quest_key:
		return
	_quest_key = key
	for c in quest_box.get_children():
		quest_box.remove_child(c)
		c.queue_free()
	var ok := g.quest_ok and not done
	quest_box.add_theme_stylebox_override("panel", sbox(Color(JADE.darkened(0.25), 0.92) if ok else Color(INK, 0.84), R_BTN, GOLD, 2, 7))
	var maxw := minf(400.0 if ok and not quest_open else 360.0, _vp.x - 16.0)
	var v := vbox(4)
	quest_box.add_child(v)
	var h := hbox(GAP)
	v.add_child(h)
	h.add_child(icon("gift" if ok else ("star" if done else ("tebang1" if quest_tool() else "quest")), 28, true))
	var text := L.t("all_done") if done else L.t(g.quest_id())
	if quest_open:
		quest_box.custom_minimum_size = Vector2(maxw, TOUCH)
		var tl := lbl(text, 18, CREAM, true)
		h.add_child(tl)
	else:
		quest_box.custom_minimum_size = Vector2(0, TOUCH)
		var rest := 64.0 + (0.0 if done else text_w("%d/%d" % [prog[0], prog[1]], 17)) + (text_w(L.t("claim"), 22) + 62.0 if ok else 0.0)   # (the picture, the count, the button)
		h.add_child(lbl_two(text, 18, CREAM, maxw - rest))
	if not done:
		h.add_child(lbl("%d/%d" % [prog[0], prog[1]], 17, GOLD))
	if ok:
		var cb := ibtn("check", func() -> void:
			g.claim_quest()
			main.sfx.play("coin"), 2, L.t("claim"), 22)
		cb.custom_minimum_size = Vector2(0, TOUCH)
		cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(cb)
	if quest_open and not done:
		var rh := hbox(GAP)
		v.add_child(rh)
		rh.add_child(lbl("%s %d/%d" % [L.t("quest"), g.quest + 1, D.QUESTS.size()], F_S, Color(CREAM, 0.7)))
		rh.add_child(spacer())
		rh.add_child(icon("gift", 22, true))
		var rew: Dictionary = g.quest_def()[4]
		for k: String in rew:
			rh.add_child(chip(row(k, "+%d" % int(rew[k])), 17, true, true))

# ---------- toasts, floaters, overlay ----------

## A short line at the top: the answer to what the player has just pressed, so it comes at once. What happens by itself
## goes through notes.news() and waits its turn (Notes).
func toast(text: String, kind := 0, where := Callable()) -> void:
	notes.answer(text, kind, where)

## Somebody has died (Hayat). Whoever the player was walking as: their life is told there and then. A favourite, or
## anybody taken suddenly: a word of it, and a tap tells the life.
func _on_passed(rec: Dictionary, led: bool, told: bool) -> void:
	var sudden := not str(rec["cause"]) in ["age", "ill"]
	if led:
		book.open_memorial(rec)
	elif told or sudden:
		notes.news(("★ " if told else "") + g.hayat.died_text(rec), 1 if sudden else 0, func() -> Vector3:
			book.open_memorial(rec)
			return Vector3.INF)

func _on_floater(pos: Vector3, text: String, kind: String) -> void:
	if _floaters.size() > 24 or title != null or hidden:
		return
	var h := hbox(2)
	if kind != "hit" and kind != "zz":
		h.add_child(icon(kind, 30, true))
	var l := lbl(text, 28 if kind != "hit" else 20, Color("fff3c4") if kind != "hit" else Color("ff8a70"))
	if kind == "zz":
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color("cfe0ff"))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.03))
	l.add_theme_constant_override("outline_size", 7)
	h.add_child(l)
	floats.add_child(h)
	_floaters.append({"node": h, "pos": pos, "t": 0.0})
	if kind != "hit" and kind != "zz":
		main.sfx.play_at("pop", pos)   # heard where it is seen: one from beyond the screen says nothing of this place

## Round marker over a work site: 0 nobody works here, 1 stock waiting for pickup, 2 a place is free and someone is idle;
## 3 over the Silat Arena: wounded warriors wait there for a bed (Wounded.mark).
func _badge(p: Vector2, kind: int) -> void:
	if not Rect2(Vector2.ZERO, _vp).grow(24.0).has_point(p):
		return   # a big town has many of them out of the picture
	if _badges.is_empty() or _badges_fine != Glyphs.fine():
		_badges_fine = Glyphs.fine()
		_badges.clear()
		for k in 4:
			_badges.append(_badge_shape(k))
	(_badges[kind] as Glyphs.Shape).draw(overlay.get_canvas_item(), p)

var _badges: Array = []
var _badges_fine := 0.0
var _lack_box: StyleBoxFlat

## A speech bubble over a workshop that stands still for want of something: the goods it is waiting for, side by side
## (three at most), with a red mark at the corner. `p` is the tip of its tail.
const WOE_ICON := {"flood": "rain", "fire": "fire", "scorch": "kayu"}

func _lack_bubble(p: Vector2, lack: Array[String]) -> void:
	var n := mini(lack.size(), 3)
	var ic := 28.0
	var size := Vector2(n * ic + (n - 1) * 3.0 + 12.0, ic + 10.0)
	var r := Rect2(Vector2(p.x - size.x * 0.5, p.y - size.y - 9.0), size)
	if not Rect2(Vector2.ZERO, _vp).grow(30.0).intersects(r):
		return   # a big town has many of them out of the picture
	if _lack_box == null:
		_lack_box = sbox(PAPER, 10, RED, 2, 0)
		_lack_box.shadow_color = Color(0.1, 0.06, 0.04, 0.35)
		_lack_box.shadow_size = 3
		_lack_box.shadow_offset = Vector2(0, 2)
	var b := Vector2(p.x, r.end.y)
	overlay.draw_colored_polygon(PackedVector2Array([b + Vector2(-8, -1), b + Vector2(8, -1), p]), RED)
	overlay.draw_polyline(PackedVector2Array([b + Vector2(-8, -1), p, b + Vector2(8, -1)]), RED, 1.0, true)
	overlay.draw_style_box(_lack_box, r)
	overlay.draw_colored_polygon(PackedVector2Array([b + Vector2(-5, -3), b + Vector2(5, -3), p + Vector2(0, -3.5)]), PAPER)
	for k in n:
		overlay.draw_texture_rect(Glyphs.tex(lack[k], 28, Glyphs.INK) if lack[k] in ["rain", "fire"] else tex_of(lack[k], 28), Rect2(r.position + Vector2(6.0 + k * (ic + 3.0), 5.0), Vector2(ic, ic)), false)
	var c := r.position + Vector2(size.x - 1.0, 1.0)
	overlay.draw_circle(c, 9.0, RED, true, -1.0, true)
	overlay.draw_rect(Rect2(c + Vector2(-1.5, -5.5), Vector2(3.0, 7.0)), PAPER)
	overlay.draw_rect(Rect2(c + Vector2(-1.5, 3.0), Vector2(3.0, 3.0)), PAPER)

## Drawn once, in pixels round its own middle.
static func _badge_shape(kind: int) -> Glyphs.Shape:
	var col: Color = [RED, Color("c9861a"), JADE, TEAK][kind]
	var r: float = [15.0, 15.0, 11.0, 16.0][kind]
	var p := Glyphs.Pen.new()
	p.d(0, 2, r + 2.0, Color(0.1, 0.06, 0.04, 0.45))
	p.d(0, 0, r + 2.0, col)
	p.d(0, 0, r, PAPER)
	match kind:
		0:   # a villager, struck out
			p.d(0, -5, 4.0, col)
			p.f([-7, 9, -5, 1, 5, 1, 7, 9], col)
			p.l(-9, 9, 9, -9, col.darkened(0.25), 3.0)
		1:   # a crate
			p.f([-8, -6, 8, -6, 8, 7, -8, 7], col)
			p.l(-7, -1, 7, -1, PAPER, 2.0)
			p.l(0, -5, 0, 6, PAPER, 2.0)
		2:   # plus
			p.f([-6, -1.5, 6, -1.5, 6, 1.5, -6, 1.5], col)
			p.f([-1.5, -6, 1.5, -6, 1.5, 6, -1.5, 6], col)
		3:   # a sticking plaster, aslant
			var skin := Color("dd9a5b")
			p.l(-6.5, 6.5, 6.5, -6.5, skin.darkened(0.45), 10.0)
			p.l(-6.5, 6.5, 6.5, -6.5, skin, 8.0)
			p.f([-4.6, -1.0, 1.0, 4.6, 4.6, 1.0, -1.0, -4.6], Color("fff6e2"))
			for q: Vector2 in [Vector2(-7.5, 5.5), Vector2(-5.5, 7.5), Vector2(7.5, -5.5), Vector2(5.5, -7.5)]:
				p.d(q.x, q.y, 0.9, skin.darkened(0.45))
	return p.out

func _draw_overlay() -> void:
	if title != null:
		return
	fui.draw()  # fest
	lay.draw(overlay)
	var ag = g.agents
	var now := Luck.ms() * 0.001
	# work sites that need the player's attention
	for b in g.blds:
		if Eyes.on and Eyes.at.distance_squared_to(b.center()) > 49.0:   # (out of somebody's own eyes a whole town would stand behind one another)
			continue
		if b.woe != "":   # under water, alight or waiting for wood: a bubble says which
			if b.woe != "mend":
				var sign: Array[String] = [WOE_ICON[b.woe]]
				_lack_bubble(rig.screen_of(b.center() + Vector3(0, 1.25, 0)) + Vector2(0, -3.0 * absf(sin(now * 2.2 + b.uid))), sign)
			continue
		if b.slots <= 0:
			if Wounded.mark(g, b):   # (it stands still: nothing is asked of the player)
				_badge(rig.screen_of(b.center() + Vector3(0, 2.1, 0)), 3)
			continue
		var kind := -1
		if b.idle_reason == "no_worker" or b.idle_reason == "no_tree":
			kind = 0
		elif b.idle_reason == "no_input":   # a workshop short of something: a bubble with what it wants
			var lack := g.missing(b)
			if lack.is_empty():
				kind = 1
			else:
				var at := rig.screen_of(b.center() + Vector3(0, 1.25, 0))
				_lack_bubble(at + Vector2(0, -3.0 * absf(sin(now * 2.2 + b.uid))), lack)
		elif b.idle_reason == "stock_full":
			kind = 1   # (when it is the stores that are full, the stores chip in the top bar already says so)
		elif g.free_pop > 0 and b.workers < b.slots:
			kind = 2
		if kind >= 0:
			var p := rig.screen_of(b.center() + Vector3(0, 1.25 if b.id != "sawah" else 0.7, 0))
			_badge(p + Vector2(0, -3.0 * absf(sin(now * 2.2 + b.uid))), kind)
	# tin deposits light up while a mine is being placed
	if not placing.is_empty() and D.B[placing["id"]].get("ore", false):
		for d: Vector2i in g.terrain.deposits:
			if g.ore_ok(d.x, d.y, placing["move"]):
				var c := rig.screen_of(Vector3(d.x + 1.0, 0.3, d.y + 1.0)) + Vector2(0, -22 - 4 * sin(now * 4.0))
				overlay.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0)]), Color(0.8, 0.86, 0.95))
				overlay.draw_polyline(PackedVector2Array([c + Vector2(0, -12), c + Vector2(10, 0), c + Vector2(0, 12), c + Vector2(-10, 0), c + Vector2(0, -12)]), Color(0.2, 0.25, 0.35), 2.0, true)
	for f in ag.foes:
		var p := rig.screen_of(Vector3(f.pos.x, 1.1, f.pos.y))
		_bar(p, f.hp / f.hp_max, Color(0.9, 0.2, 0.15))
		var q := p + Vector2(0, -26 - 5 * sin(now * 6.0))
		overlay.draw_colored_polygon(PackedVector2Array([q + Vector2(-13, -20), q + Vector2(13, -20), q + Vector2(0, 2)]), Color(0.95, 0.75, 0.1) if f.marked else Color(0.9, 0.18, 0.12))
		overlay.draw_polyline(PackedVector2Array([q + Vector2(-13, -20), q + Vector2(13, -20), q + Vector2(0, 2), q + Vector2(-13, -20)]), Color(0.2, 0.05, 0.02), 2.0, true)
	if not ag.foes.is_empty():
		for d in ag.guards:
			if d.hp < d.hp_max:
				_bar(rig.screen_of(Vector3(d.pos.x, 0.95, d.pos.y)), d.hp / d.hp_max, Color(0.3, 0.8, 0.4))
		for d in ag.heroes:
			if d.hp < d.hp_max:
				_bar(rig.screen_of(Vector3(d.pos.x, 0.95, d.pos.y)), d.hp / d.hp_max, Color(0.3, 0.8, 0.4))
	for a in ag.beasts:
		if a.marked and not a.dead:
			var p := rig.screen_of(Vector3(a.pos.x, 0.3, a.pos.y))
			overlay.draw_arc(p, 22.0 + 3.0 * sin(now * 5.0), 0, TAU, 24, Color(0.95, 0.3, 0.2), 3.0, true)
			_bar(p + Vector2(0, -30), a.hp / a.hp_max, Color(0.9, 0.5, 0.2))
	if ag.kancil:
		var p := rig.screen_of(Vector3(ag.kancil.pos.x, 0.9, ag.kancil.pos.y)) + Vector2(0, -8 * absf(sin(now * 4.0)))
		var pts := PackedVector2Array()
		for k in 10:
			var r := 15.0 if k % 2 == 0 else 6.5
			pts.append(p + Vector2(sin(k * TAU / 10.0), -cos(k * TAU / 10.0)) * r)
		overlay.draw_colored_polygon(pts, Color(1.0, 0.85, 0.25))
		pts.append(pts[0])
		overlay.draw_polyline(pts, Color(0.45, 0.25, 0.02), 2.0, true)

func _bar(p: Vector2, f: float, col: Color) -> void:
	overlay.draw_rect(Rect2(p + Vector2(-22, -4), Vector2(44, 8)), Color(0.1, 0.06, 0.04, 0.85))
	overlay.draw_rect(Rect2(p + Vector2(-20, -2), Vector2(40 * clampf(f, 0.0, 1.0), 4)), col)

# ---------- hiding the interface ----------

## One tap hides everything but a small eye to bring it back: for players who just want to watch.
func set_hidden(on: bool) -> void:
	if on:
		close_pop()
		close_sheet()
		cancel_place()
		bubble("", null)
	hidden = on
	hud.visible = not on and title == null
	watch_box.visible = on and title == null
	if main.moments == null:
		return
	if not on:
		main.moments.stop_tour()
		tour_cap.visible = false   # (the line of sitting back lies where the bar is)

# ---------- popovers ----------

func close_pop() -> void:
	if pop_panel != null and is_instance_valid(pop_panel):
		pop_panel.queue_free()
	pop_panel = null
	pop_kind = ""
	_pop_upd.clear()
	if pop_layer != null:
		pop_layer.visible = false

func _popover(kind: String) -> VBoxContainer:
	close_pop()
	pop_kind = kind
	pop_panel = PanelContainer.new()
	pop_panel.add_theme_stylebox_override("panel", sbox(PAPER, R_PANEL, TEAK, 3, 10))
	pop_layer.add_child(pop_panel)
	pop_layer.visible = true
	var v := vbox(GAP)
	pop_panel.add_child(v)
	return v

func _place_pop() -> void:
	if pop_panel == null or not is_instance_valid(pop_panel):
		return
	pop_panel.reset_size()
	var anchor: Control = chip_pan.get("stores", top)
	var ar := anchor.get_global_rect()
	var x := clampf(ar.get_center().x - pop_panel.size.x * 0.5, 8.0, maxf(8.0, _vp.x - pop_panel.size.x - 8.0))
	pop_panel.position = Vector2(x, _top_bottom + 6.0)

## Every store at a glance: picture + amount out of the room there is for it, with a bar that fills as the store does;
## red when that store is full. Gold and prosperity have no limit. A tap on one says what it is.
## Which buildings make a kind of goods, as a line for its tip in the stores: their names and how many the kampung
## has. Tapping the goods again and again walks the camera round the ones that stand.
## (`go` false: only the words, the camera stays.)
func _made_by(k: String, go := true) -> String:
	var ids: Array = D.makers(k)
	if ids.is_empty():
		return ""
	var names: PackedStringArray = []
	var have: Array = []
	for id: String in ids:
		var n := 0
		for b in g.blds:
			if b.id == id and not g.works.is_site(b):
				n += 1
				have.append(b)
		var unlock := int(D.B[id].get("unlock", 1))
		names.append("%s ×%d" % [L.t("b_" + id), n] if n > 0 else ("%s (%s)" % [L.t("b_" + id), L.t("need_palace", [unlock])] if unlock > g.istana_lvl() else L.t("b_" + id)))
	var out := "\n" + L.t("made_by", [", ".join(names)])
	if have.is_empty():
		return out + "\n" + L.t("made_none")
	if not go:
		return out
	_made_n = (_made_n + 1) % have.size() if _made_k == k else 0
	_made_k = k
	var b: Game.Bld = have[_made_n]
	rig.focus(b.center())
	return out + ("\n" + L.t("made_next", [_made_n + 1, have.size()]) if have.size() > 1 else "")

## What a kind of goods is, and who makes it: the words of its tip.
func good_tip(k: String, go := false) -> String:
	var nm := L.t(k) if L.T.has(k) else k
	return ("%s — %s" % [nm, L.t("tip_" + k)] if L.T.has("tip_" + k) else nm) + _made_by(k, go)

var shop_goods: Array = D.WORKSHOP_GOODS   # the goods of the second part of the stores (the review puts two of today's in their place)
var shop_open := false                     # that part is unfolded; kept while the game runs

## The goods of the workshops the player has met with.
func shop_known() -> Array:
	return shop_goods.filter(func(r: String) -> bool: return Chain.met(g, r))

## May this kind of goods be shown? (See Game.good_known.)
func good_shown(r: String) -> bool:
	return g.good_known(r) and (not shop_goods.has(r) or Chain.met(g, r))

var store_taps := {}   # the stores: goods -> what a tap on its cell does (for the review pictures)

func open_stores() -> void:
	if pop_kind == "stores":
		close_pop()
		return
	store_taps.clear()
	var v := _popover("stores")
	var hd := hbox(GAP)
	v.add_child(hd)
	hd.add_child(icon("box", 26))
	var sl := lbl(L.t("stores"), 20, MAROON)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(sl)
	hd.add_child(spacer())
	var capc := hbox(0)
	hd.add_child(capc)
	var last_cap := [-1]
	_pop_upd.append(func() -> void:
		if is_instance_valid(capc) and last_cap[0] != g.cap:
			last_cap[0] = g.cap
			for c in capc.get_children():
				c.queue_free()
			capc.add_child(chip(row("", L.t("cap_each", [num(g.cap)]), "", "tip_cap"))))
	var grid := _store_grid(v)
	for k: String in D.RES:
		if not shop_goods.has(k) and good_shown(k):   # (a workshop good is in the second part, or, not met yet, in neither)
			_store_cell(grid, k, _pop_upd)
	_store_cell(grid, "seri", _pop_upd)
	_shop_part(v)
	_dirty = true

func _store_grid(v: Container) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4 if _vp.x >= 600.0 else 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	return grid

## The second part, under the goods of every kampung: what the workshops of the product chains make. There is none of it to
## be seen before the player has met with the first of them; then a line that unfolds with a tap.
func _shop_part(v: VBoxContainer) -> void:
	var part := vbox(6)
	v.add_child(part)
	var had := [null]
	var live: Array[Callable] = []   # what keeps its figures right
	var upd := func() -> void:
		if not is_instance_valid(part):
			return
		var known := shop_known()
		if had[0] == [known, shop_open]:
			for u in live:
				u.call()
			return
		had[0] = [known, shop_open]
		live.clear()
		for c in part.get_children():
			part.remove_child(c)
			c.queue_free()
		for r: String in shop_goods:
			store_taps.erase(r)
		part.visible = not known.is_empty()
		if known.is_empty():
			return
		var hd := PanelContainer.new()
		hd.add_theme_stylebox_override("panel", sbox(Color(TEAK, 0.12), R_CHIP, Color(TEAK, 0.25), 1, 5))
		hd.custom_minimum_size = Vector2(0, TOUCH)
		hd.set_meta("shop", true)
		part.add_child(hd)
		var h := hbox(6)
		hd.add_child(h)
		h.add_child(icon("build", 24))
		h.add_child(lbl(L.t("shop_goods"), 18, MAROON))
		h.add_child(spacer())
		if not shop_open:   # folded: the goods themselves say what is inside
			for r: String in known.slice(0, 5):
				h.add_child(icon(r, 26))
			if known.size() > 5:
				h.add_child(lbl("+%d" % (known.size() - 5), 16, TEAK))
		h.add_child(icon("down" if shop_open else "right", 20))
		tappable(hd, func() -> void:
			shop_open = not shop_open
			bubble("", null)
			_refresh())
		if shop_open:
			var grid := _store_grid(part)
			for r: String in known:
				_store_cell(grid, r, live)
			for u in live:
				u.call()
	_pop_upd.append(upd)
	upd.call()

func _store_cell(grid: GridContainer, k: String, list: Array[Callable]) -> void:
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", sbox(PAPER2, R_CHIP, Color(TEAK, 0.25), 1, 5))
	cell.custom_minimum_size = Vector2(0, TOUCH)
	var h := hbox(4)
	cell.add_child(h)
	h.add_child(icon(k, 32))
	var limited := k != "emas" and k != "seri"
	var col := vbox(1)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.custom_minimum_size = Vector2(58 if not limited else 92, 0)
	h.add_child(col)
	var nums := hbox(2)
	col.add_child(nums)
	var l := lbl("0", 20)
	nums.add_child(l)
	var of := lbl("", 13, Color(INK, 0.55))   # "/1450": the room there is for this kind of goods
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	nums.add_child(of)
	var pb: ProgressBar = null
	if limited:
		pb = ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 4)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.add_theme_stylebox_override("background", sbox(Color(TEAK, 0.18), 2, Color(0, 0, 0, 0), 0, 0))
		col.add_child(pb)
	grid.add_child(cell)
	var tap := func() -> void:
		bubble(good_tip(k, true) + (g.homewater.note() if k == "air" else ""), cell)   # (water: who uses it, homes included)
	tappable(cell, tap)
	cell.tooltip_text = L.t(k)
	store_taps[k] = tap
	list.append(func() -> void:
		if not is_instance_valid(l):
			return
		if k == "seri":
			l.text = str(g.seri)
			return
		var have := float(g.res.get(k, 0.0))
		l.text = num(have)
		if not limited:
			return
		var full := have >= g.cap - 0.5
		l.add_theme_color_override("font_color", RED if full else INK)
		of.text = "/" + num(g.cap)
		pb.max_value = maxf(1.0, g.cap)
		pb.value = have
		pb.add_theme_stylebox_override("fill", sbox(RED if full else (GOLD.darkened(0.08) if have >= g.cap * 0.85 else JADE.lightened(0.1)), 2, Color(0, 0, 0, 0), 0, 0)))

# ---------- sheets ----------

func _open(kind: String, title_text: String, glyph := "") -> void:
	cancel_place()
	close_pop()
	bubble("", null)
	# the same page again (something on it was pressed) stays where it was scrolled to; another one begins at the top
	var key = kind + (":" + book.tab if kind == "book" else (build_cat + build_grp if kind == "build" else (title_text if kind in ["life", "memorial"] else "")))
	_keep_at = _open_at if key == _open_key else Vector2i.ZERO
	_keep_n = 3
	_keep_sel = sel if kind == "info" else null
	_open_key = key
	for c in sheet_body.get_children():
		sheet_body.remove_child(c)
		c.queue_free()
	for c in head_box.get_children():
		head_box.remove_child(c)
		c.queue_free()
	updaters.clear()
	if kind != "planner":
		_plan_preview([])
	sheet_kind = kind
	sel = null
	food_tab = null
	crew_row = null
	if glyph != "":
		head_box.add_child(icon(glyph, 30))
	if title_text != "":
		var tl := lbl(title_text, F_L + 2, MAROON)
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_box.add_child(tl)
	sheet.visible = true
	bar.visible = false
	_dirty = true

func close_sheet() -> void:
	_plan_preview([])
	bubble("", null)
	sheet.visible = false
	sheet_kind = ""
	_open_key = ""
	sel = null
	updaters.clear()
	bar.visible = placing.is_empty()
	_kp_armed = ""

func _tabs() -> ScrollContainer:
	var ts := ScrollContainer.new()
	ts.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ts.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	ts.scroll_deadzone = 12
	ts.custom_minimum_size = Vector2(0, TOUCH + 4.0)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tabs := hbox(6)
	ts.add_child(tabs)
	for cat: String in D.CATS:
		var b := ibtn(CAT_ICON.get(cat, "dot"), func() -> void:
			build_cat = cat
			open_build(), 0 if cat == build_cat else 1, L.t("cat_" + cat) if L.T.has("cat_" + cat) else cat.capitalize(), 24)
		b.mouse_filter = Control.MOUSE_FILTER_PASS   # so the row can be dragged when there are many
		b.set_meta("cat", cat)   # (the first guide points at one of them)
		if cat == "food":
			food_tab = b
		tabs.add_child(b)
	return ts

## The four shelves of the decorations, each shown by one of its pieces. On a wide screen they stand beside the pieces, two by two: a
## row above them would lift the tabs out from under the finger that has just pressed one.
func _decor_tabs() -> Container:
	var h: Container = hbox(6)
	if _wide:
		h = GridContainer.new()
		(h as GridContainer).columns = 2
		h.add_theme_constant_override("h_separation", 6)
		h.add_theme_constant_override("v_separation", 6)
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tabs: Array = [["border", "pagar"], ["garden", "bunga"], ["street", "lampu"], ["monument", "tugu_kancil"]]
	if g.run == null:
		tabs.append(["trophy", "astaka_juara"])   # what was won in the short runs stands at home
	elif build_grp == "trophy":
		build_grp = "border"
	for e: Array in tabs:
		var on: bool = e[0] == build_grp
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER if on else PAPER2, R_CHIP, MAROON if on else Color(TEAK, 0.35), 3 if on else 1, 3))
		p.custom_minimum_size = Vector2(136 if _wide else 0, 50 if _wide else int(TOUCH))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := hbox(4)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(c)
		c.add_child(icon(e[1] + "1", 36 if tabs.size() < 5 or _wide else 28))
		c.add_child(lbl(L.t("grp_" + e[0]), 16 if L.lang == 0 else (14 if tabs.size() < 5 or _wide else 12), MAROON if on else INK))
		tappable(p, func() -> void:
			build_grp = e[0]
			open_build())
		h.add_child(p)
	return h

const CARD_H := 162.0

func open_build() -> void:
	_open("build", L.t("build") if _wide else "", "build")
	if not D.CATS.has(build_cat) and build_cat != "*" and not D.CATS.is_empty():
		build_cat = D.CATS[0]
	if _wide:
		head_box.add_child(_tabs())
	else:
		head_box.add_child(lbl(L.t("build"), F_L + 2, MAROON))
		sheet_body.add_child(_tabs())
	var ids: Array[String] = []
	for id: String in D.ORDER:
		if D.B.has(id) and (D.B[id]["cat"] == build_cat or build_cat == "*") and (build_cat != "decor" or D.decor_group(id) == build_grp) and g.offered(id):
			ids.append(id)
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 12
	var shelves := _decor_tabs() if build_cat == "decor" else null
	if shelves != null and _wide:
		var beside := hbox(GAP)
		beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sheet_body.add_child(beside)
		beside.add_child(shelves)
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		beside.add_child(sc)
	else:
		if shelves != null:
			sheet_body.add_child(shelves)
		sheet_body.add_child(sc)
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(grid)
	var cw := 156.0
	if _wide:
		# one row that slides sideways
		grid.columns = maxi(1, ids.size())
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(0, CARD_H + 12.0)
	else:
		# a grid that slides up and down
		var cols := 4 if _vp.x >= 640.0 else 3
		grid.columns = cols
		cw = floorf((_sheet_w() - 24.0 - 12.0 - GAP * (cols - 1)) / cols)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(0, 2.3 * (CARD_H + GAP) - (TOUCH + GAP if shelves != null else 0.0))   # (as high for few pieces as for many: the tabs above do not move)
	for id in ids:
		grid.add_child(_build_card(id, cw))

## One building in the build menu: picture, short name, cost as picture + number; a lock with the palace level
## while it cannot be built yet; how many there are of how many allowed in the corner.
func _build_card(id: String, cw: float) -> PanelContainer:
	var def: Dictionary = D.B[id]
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(cw, CARD_H)
	card.set_meta("build", id)
	card.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.7), 2, 5))
	var v := vbox(1)
	card.add_child(v)
	var top_row := Control.new()
	top_row.custom_minimum_size = Vector2(0, 92)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_row)
	var trophy := Piala.is_trophy(id)
	var th := icon(("%s~%d" % [id, maxi(Piala.looks(id), 1) - 1]) if trophy else id + "1", 100)
	th.set_anchors_preset(Control.PRESET_CENTER)
	th.position = Vector2(-50, -50)
	th.size = Vector2(100, 100)
	top_row.add_child(th)
	var cnt := lbl("", F_S, TEAK)
	cnt.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cnt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cnt.position = Vector2(-2, -2)
	top_row.add_child(cnt)
	var nm := lbl(L.t("b_" + id), 17, INK)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if text_w(nm.text, 17) <= cw - 14.0:
		nm.clip_text = true
	else:   # a long name takes two lines, and the picture gives it the room: the card stays as high as the others
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_constant_override("line_spacing", -3)
		top_row.custom_minimum_size.y = 76.0
		th.position = Vector2(-37, -47)
		th.size = Vector2(74, 74)
	v.add_child(nm)
	var cr := flow(4, 0)
	cr.alignment = FlowContainer.ALIGNMENT_CENTER
	var price := g.price(id)
	var costs := cost_row(price, true, 15, false, 19)
	if price.is_empty() and id == "jalan":   # (paving is kept: the next path is laid out of it)
		costs.add_child(lbl(Repave.T.t("rp_free"), 15, JADE))
	for c in costs.get_children():
		costs.remove_child(c)
		cr.add_child(c)
	costs.free()
	v.add_child(cr)
	var lock := hbox(3)
	lock.alignment = BoxContainer.ALIGNMENT_CENTER
	lock.add_child(icon("lock", 22))
	if trophy and Piala.looks(id) == 0:   # to be won, not bought
		var won_in := Piala.won_in(id)
		var wl := lbl_clip(Cabaran.title(won_in) if won_in != "" else L.t("trophy_all_short"), 15, MAROON, cw - 40.0)
		lock.add_child(wl)
	else:
		lock.add_child(lbl(L.t("need_palace", [int(def.get("unlock", 1))]), 16, MAROON))
	v.add_child(lock)
	updaters.append(func() -> void:
		if not is_instance_valid(card):
			return
		var ist := g.istana_lvl()
		var locked := int(def.get("unlock", 1)) > ist or (trophy and Piala.looks(id) == 0)
		var lim := D.limit(id, ist)
		lock.visible = locked
		cr.visible = not locked
		if locked:
			cnt.text = ""
		elif D.tool(id):
			cnt.text = str(g.marked.size()) if not g.marked.is_empty() else ""
		elif lim < 99:
			cnt.text = "%d/%d" % [g.count(id), lim]
		else:
			cnt.text = "×%d" % g.count(id)
		th.modulate = Color(0.45, 0.42, 0.42, 0.75) if locked else Color.WHITE
		nm.modulate = Color(1, 1, 1, 0.6) if locked else Color.WHITE
		card.modulate = Color(1, 1, 1, 1.0 if (locked or g.can_build(id) == "") else 0.62))
	tappable(card, func() -> void:
		if g.can_build(id) != "":
			about.open(id)   # what it is for all the same, and what is missing
			return
		start_place(id), true)
	if def["cat"] != "decor":
		top_row.add_child(about.corner(id))
	return card

## Facts about a building at a level, as sentences (the info card). With `b` they are its live figures;
## without, what a full crew would do.
func stat_lines(id: String, lvl: int, b: Game.Bld = null) -> String:
	var def: Dictionary = D.B[id]
	var out: PackedStringArray = []
	if def.has("pop"):
		out.append(L.t("s_pop", [def["pop"][lvl]]))
		if b != null:
			out.append(L.t("residents", [b.res, g.beds(b)]))
	if def.has("store"):
		out.append(L.t("s_store", [def["store"][lvl]]))
		out.append(L.t("s_drop"))
	if def.has("troops"):
		out.append(L.t("s_troops", [def["troops"][lvl]]))
	if def.has("seri") and int(def["seri"]) > 0:
		out.append(L.t("s_seri", [int(def["seri"]) * lvl]))
	if def.get("market", false):
		out.append(L.t("s_market", [int(round(float(D.MARKET_RATE[clampi(lvl, 1, 3)]) * 100.0))]))
		out.append(L.t("w_slots", [D.slots(id, lvl)]))
	if def.get("replant", false):
		out.append(L.t("s_replant", [int(D.PLANT_RANGE)]))
		out.append(L.t("w_slots", [D.slots(id, lvl)]))
	var r := ""
	for k: String in def.get("out", {}):
		r = k
	if r != "":
		var n := D.slots(id, lvl)
		var ins := ""
		if def.has("in"):
			var parts: PackedStringArray = []
			for k: String in def["in"]:
				parts.append("%s %d" % [L.t(k), int(def["in"][k])])
			ins = "  (− " + ", ".join(parts) + ")"
		if b == null:
			if def.has("cycle"):
				var per := float(def["out"][r]) * 60.0 / float(def["cycle"]) * D.level_mult(lvl)
				out.append("%s: %s %d / %s%s" % [L.t("output"), L.t(r), int(round(per)), L.t("per_min"), ins])
			elif def.get("fell", false):
				out.append(L.t("s_fell", [int(round(float(def["out"][r]) * D.per_worker(id, lvl)))]))
			out.append(L.t("w_slots", [n]))
		else:
			# what the crew makes while at work, and what of it reaches storage once the carrying is counted
			# (a lumber camp has no output of its own: its timber is whatever the cutters carry back)
			if def.has("cycle"):
				out.append("%s: %s %d / %s%s" % [L.t("output"), L.t(r), int(round(float(g.rate(b).get(r, 0.0)))), L.t("per_min"), ins])
			var to := L.t("b_" + b.drop.id) if b.drop != null else "?"
			out.append("%s: %s %d / %s  (%s → %s)" % [L.t("arrives"), L.t(r), int(round(g.arrives(b))), L.t("per_min"), L.t("trip", [int(round(b.trip))]), to])
			if def.has("cycle"):
				out.append(L.t("stock", [int(g.stock_of(b)), int(round(g.stock_cap(b)))]))
			elif def.get("fell", false):
				out.append(L.t("s_fell", [int(round(g.batch(b)))]))
			if b.del_avg >= 0.0 and b.workers > 0:
				out.append(L.t("day_avg", ["%.1f" % b.del_avg]))
	match id:
		"istana":
			out.append(L.t("s_tax", ["%.1f" % (g.tax_rate() if b != null else g.pop * 0.55 * (0.6 + 0.4 * lvl))]))
			out.append(L.t("era%d" % lvl))
			if b != null:
				out.append(L.t("s_drop"))
		"perigi": out.append(L.t("s_boost", [5 + 5 * lvl]))
		"menara": out.append(L.t("s_menara", [4 + lvl, 5 + 4 * lvl]))
		"bomba": out.append(L.t("s_bomba", [Hazard.out_in(lvl)]))
		"akademi": out.append(L.t("s_akademi"))
		"rumah_pelawat": out.append(L.t("s_rumah_pelawat"))
		"tabib": out.append(L.t("s_beds", [1 + (Later.of("models_town").TABIB_COTS[lvl - 1] as Array).size()]))
		"hospital": out.append(L.t("s_beds", [6]))
		"pemburu":
			out.append(L.t("s_hunt", [b.workers if b != null else D.slots(id, lvl)]) + "  ×%.1f" % D.per_worker(id, lvl))
			if b != null and b.del_avg >= 0.0:
				out.append(L.t("day_avg", ["%.1f" % b.del_avg]))
			if b == null:
				out.append(L.t("w_slots", [D.slots(id, lvl)]))
		"pelabuhan": out.append(L.t("s_ship", [2 + lvl]))
		"jalan": out.append(L.t("s_road", ["%.1f" % float(D.ROAD_SPEED[lvl])]))
	return "\n".join(out)

# ----- rows: from the game when it provides them, otherwise made here from the same figures -----

func rows_for(b: Game.Bld) -> Array:
	if src.has_method("info_rows"):
		var got = src.call("info_rows", b)
		if got is Array:
			return got
	return _fallback_rows(b)

func status_for(b: Game.Bld) -> Dictionary:
	if src.has_method("status_row"):
		var got = src.call("status_row", b)
		if got is Dictionary:
			return got
	return _fallback_status(b)

func town_rows() -> Array:
	if src.has_method("town_rows"):
		var got = src.call("town_rows")
		if got is Array:
			return got
	return _fallback_town()

func _fallback_status(b: Game.Bld) -> Dictionary:
	if b.slots > 0:
		match b.idle_reason:
			"no_worker": return row("idle", L.t("st_no_worker"), "bad", "w_zero")
			"no_tree": return row("tree", L.t("st_no_tree"), "bad", "no_tree")
			"no_fish": return row("ikan", L.t("st_no_fish"), "bad", "tip_no_fish")
			"store_full": return row("box", L.t("st_store_full"), "bad", "store_full_w")
			"stock_full": return row("box", L.t("st_stock_full"), "warn", "stock_full")
			"asleep": return row("sleep", L.t("st_asleep"), "", "w_asleep")
			"evening": return row("moon", L.t("st_evening"), "", "w_evening")
			"no_input":
				var parts: PackedStringArray = []
				var first := "box"
				for k: String in D.B[b.id].get("in", {}):
					if float(g.res.get(k, 0.0)) + g.stock_of(b, k) < float(D.B[b.id]["in"][k]):
						parts.append(L.t(k))
						if first == "box":
							first = k
				if parts.is_empty():
					for k: String in D.B[b.id].get("in", {}):
						parts.append(L.t(k))
				return row(first, L.t("st_no_input", [parts[0] if not parts.is_empty() else "?"]), "bad", "w_input", [", ".join(parts)])
		match b.hint:
			"hungry": return row("food", L.t("st_hungry"), "bad", "w_hungry")
			"far": return row("clock", L.t("st_far"), "warn", g.far_tip(b))
			"no_road": return row("road", L.t("st_no_road"), "", "no_road")
		return row("ok", L.t("st_work"), "good")
	match b.id:
		"rumah":
			if g.homeless > 0:
				return row("home", L.t("st_homeless", [g.homeless]), "bad", "homeless_n", [g.homeless])
			if b.res < g.beds(b):
				return row("bed", L.t("st_beds"), "", "home_wait")
			return row("ok", L.t("st_full"), "good")
		"gudang":
			if not b.road:
				return row("road", L.t("st_no_road"), "warn", "no_road")
		"istana":
			if g.homeless > 0:
				return row("home", L.t("st_homeless", [g.homeless]), "bad", "homeless_n", [g.homeless])
			return row("star", L.t("era%d" % b.lvl))
	return {}

func _fallback_rows(b: Game.Bld) -> Array:
	var def: Dictionary = D.B[b.id]
	var out: Array = []
	var lvl := b.lvl
	var pm := L.t("per_min_s")
	if def.has("pop"):
		out.append(row("bed", "%d/%d" % [b.res, g.beds(b)], "", "tip_beds"))
	if def.has("store"):
		out.append(row("box", "+%d" % int(def["store"][lvl]), "", "tip_store"))
	if def.has("troops"):
		out.append(row("shield", "%d/%d" % [g.troops, g.troop_cap], "", "tip_troops"))
		if g.agents != null and g.agents.wounded() > 0:
			out.append(row("health", L.t("st_wounded", [g.agents.wounded()]), "warn", "tip_wounded"))
	if int(def.get("seri", 0)) > 0:
		out.append(row("seri", "+%d" % (int(def["seri"]) * lvl), "", "tip_seri"))
	out.append_array(g.replant_rows(b))
	var r := g.out_res(b)
	if b.id == "pemburu":
		out.append_array(g.piles.rows(b))   # the meat on the lodge's rack
	if r != "":
		if def.has("cycle"):
			out.append(row(r, "%d%s" % [int(round(float(g.rate(b).get(r, 0.0)))), pm], "", "tip_out"))
		out.append(row("cart", "%d%s" % [int(round(g.arrives(b))), pm], "", "tip_arrive"))
		if def.has("cycle"):
			var full := g.stock_of(b) >= g.stock_cap(b) - 0.01
			out.append(row(r, "%d/%d" % [int(g.stock_of(b)), int(round(g.stock_cap(b)))], "warn" if full else "", "tip_stock"))
		elif def.get("fell", false):
			out.append(row(r, "×%d" % int(round(g.batch(b))), "", "tip_load"))
			out.append_array(g.piles.rows(b))
		if b.drop != null:
			out.append(row("clock", "%d s" % int(round(b.trip)), "warn" if g.is_far(b) else "", "tip_walk"))
		for k: String in def.get("in", {}):
			var have := float(g.res.get(k, 0.0)) + g.stock_of(b, k)
			var need := float(def["in"][k])
			out.append(row(k, "%s/%d" % [num(have), int(need)], "bad" if have < need else "", "tip_in"))
	match b.id:
		"istana":
			out.append(row("tax", "+%.1f%s" % [g.tax_rate(), pm], "", "tip_tax"))
			out.append(row("people", "%d/%d" % [g.pop, g.pop_cap], "bad" if g.homeless > 0 else "", "tip_pop"))
		"perigi": out.append(row("up", "+%d%%" % (5 + 5 * lvl), "good", "tip_boost"))
		"bomba": out.append(row("fire", L.t("about_s", [Hazard.out_in(lvl)]), "good", "tip_bomba_range"))
		"menara":
			out.append(row("target", str(4 + lvl), "", "tip_range"))
			out.append(row("hit", str(5 + 4 * lvl), "", "tip_dmg"))
		"pemburu": out.append(row("daging", "×%.1f" % D.per_worker(b.id, lvl), "", "tip_hunt"))
		"pelabuhan": out.append(row("trade", "×%d" % (2 + lvl), "", "tip_deals"))
		"jalan": out.append(row("road", "×%.1f" % float(D.ROAD_SPEED[lvl]), "", "tip_speed"))
	return out

func _fallback_town() -> Array:
	var out: Array = []
	out.append(row("people", "%d/%d" % [g.pop, g.pop_cap], "bad" if g.homeless > 0 else "", "tip_pop"))
	var fd := g.food_days()
	var ft := "0" if g.hungry else (L.t("food_fine") if fd >= 99.0 else L.t("n_days", ["%.1f" % fd if fd < 9.95 else "9+"]))
	out.append(row("food", ft, "bad" if (g.hungry or fd < 0.5) else ("warn" if fd < 1.5 else "good"), "tip_food"))
	out.append(row("idle", str(g.free_pop), "good" if g.free_pop > 0 else "", "tip_idle"))
	if g.homeless > 0:
		out.append(row("home", L.t("st_homeless", [g.homeless]), "bad", "homeless_n", [g.homeless]))
	if g.troop_cap > 0:
		out.append(row("shield", "%d/%d" % [g.troops, g.troop_cap], "", "tip_troops"))
	out.append(row("seri", str(g.seri), "", "tip_seri"))
	out.append(row("tax", "+%.1f%s" % [g.tax_rate(), L.t("per_min_s")], "", "tip_tax"))
	return out

# ----- a building -----

func _stars(lvl: int, maxl: int) -> HBoxContainer:
	var h := hbox(0)
	for k in maxl:
		var s := icon("star", 17)
		if k >= lvl:
			s.modulate = Color(0.35, 0.28, 0.22, 0.28)
		h.add_child(s)
	return h

## A wide button: picture and word on the left, a cost (or what it is waiting for) on the right. Many costs wrap
## onto a second line and the button grows with them.
func _cost_btn(glyph: String, word: String, kind: int, cb: Callable) -> Dictionary:
	var b := btn("", cb, kind, 20)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, TOUCH + 6.0)
	var h := hbox(6)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	b.add_child(h)
	h.add_child(icon(glyph, 28, true))
	var wl := lbl(word, 20, CREAM)
	wl.visible = word != ""
	if word == "" and glyph == "upgrade":
		b.tooltip_text = L.t("upgrade")
	h.add_child(wl)
	var costs := flow(8, 0)
	costs.alignment = FlowContainer.ALIGNMENT_END
	costs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	costs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(costs)
	updaters.append(func() -> void:
		if is_instance_valid(b):
			b.custom_minimum_size.y = maxf(TOUCH + 6.0, costs.get_minimum_size().y + 14.0))
	return {"btn": b, "word": wl, "costs": costs}

func _set_costs(box: Container, cost: Dictionary, extra: Array = []) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for r: Dictionary in extra:
		box.add_child(chip(r, 18, true, true))
	for k: String in cost:
		var short := float(g.res.get(k, 0.0)) < float(cost[k])
		box.add_child(chip(row(k, str(int(cost[k])), "bad" if short else ""), 18, true, true))

## The worker row of a work site: a figure for every place (filled or empty) and big − and + buttons.
func _worker_row(b: Game.Bld) -> void:
	var h := hbox(GAP)
	sheet_body.add_child(h)
	crew_row = h
	var pips := flow(0, 0)
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pips)
	var faces: Array[TextureRect] = []
	for k in b.slots:
		var f := icon("worker", 38)
		f.set_meta("key", "worker")
		tappable(f, func() -> void:   # a tap on a face: the view goes to that worker and stays with them
			var u: Variant = f.get_meta("u") if f.has_meta("u") else null
			if u != null and not (u as Agents.Unit).dead and g.agents.folk.has(u):
				main.walk.open(u)
				main.walk.follow(), true)
		pips.add_child(f)
		faces.append(f)
	var cnt := lbl("", 19, INK)
	h.add_child(cnt)
	var minus := ibtn("minus", func() -> void: g.assign(b, -1), 1, "", 24)
	minus.custom_minimum_size = Vector2(58, TOUCH + 4.0)
	h.add_child(minus)
	var pb: Array = [null]   # a lambda keeps the value it sees when made, so the button goes in a box
	var plus := ibtn("plus", func() -> void:
		if b.workers < b.slots and g.free_pop <= 0:
			bubble(L.t("w_none"), pb[0])
			return
		var why := g.assign(b, 1)
		if why != "":
			bubble(why, pb[0]), 2, "", 24)
	pb[0] = plus
	plus.custom_minimum_size = Vector2(58, TOUCH + 4.0)
	h.add_child(plus)
	updaters.append(func() -> void:
		if not is_instance_valid(cnt) or not g.blds.has(b):
			return
		var crew: Array = []
		for u: Agents.Unit in g.agents.folk:
			if u.work == b and not u.dead:
				crew.append(u)
		crew.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.slot < y.slot)
		for k in faces.size():
			var u: Agents.Unit = crew[k] if k < crew.size() and k < b.workers else null
			var want := Walk.face_key(u) if u != null else "worker"
			if faces[k].get_meta("key") != want:   # their own face once they have the job
				faces[k].set_meta("key", want)
				faces[k].texture = tex_of(want, 38)
			faces[k].set_meta("u", u)
			faces[k].tooltip_text = g.agents.name_of(u) if u != null else L.t("tip_free")
			faces[k].modulate = Color.WHITE if k < b.workers else Color(0.3, 0.24, 0.2, 0.3)
		cnt.text = "%d/%d" % [b.workers, b.slots]
		minus.disabled = b.workers <= 0
		plus.disabled = b.workers >= b.slots
		plus.modulate = Color(1, 1, 1, 0.55) if (b.workers < b.slots and g.free_pop <= 0) else Color.WHITE)

## Whose work it is: a face for every community that lives here and may work at this place. A tap chooses it (more
## than one may be chosen; none = anybody). The chosen take the places, and on a feast day those who are not
## keeping it stand in. Muslims are not offered where rice wine is made or poured.
func _pref_row(b: Game.Bld) -> void:
	var here: Array[String] = []
	for c: String in D.COMM:
		if int(g.comm.get(c, 0)) > 0 and D.may_work(c, b.id):
			here.append(c)
	if here.size() < 2:
		return
	var h := hbox(6)
	sheet_body.add_child(h)
	var cap := lbl(L.t("pref"), 16, INK.lightened(0.25))
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cap)
	var row := flow(6, 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(row)
	var faces := {}
	for c in here:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(TOUCH, TOUCH)
		p.tooltip_text = L.t("c_" + c)
		var f := icon("who:%s:0:1" % D.COMM_INFO[c]["m"], 38)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(f)
		tappable(p, func() -> void:
			main.sfx.play("tap")
			g.prefer(b, c)
			bubble(L.t("pref_all") if b.pref.is_empty() else L.t("pref_set", [", ".join(b.pref.map(func(x: String) -> String: return L.t("c_" + x)))]), p))
		row.add_child(p)
		faces[c] = p
	updaters.append(func() -> void:
		if not is_instance_valid(row) or not g.blds.has(b):
			return
		for c: String in faces:
			var on := b.pref.has(c)
			var p: PanelContainer = faces[c]
			var key := "%s%s" % [on, b.pref.is_empty()]
			if p.has_meta("on") and p.get_meta("on") == key:
				continue
			p.set_meta("on", key)
			p.add_theme_stylebox_override("panel", sbox(JADE if on else Color(0, 0, 0, 0.06), R_CHIP, JADE.darkened(0.35) if on else Color(0, 0, 0, 0.18), 2, 2))
			p.modulate = Color.WHITE if on or b.pref.is_empty() else Color(1, 1, 1, 0.55))

func _info_card(b: Game.Bld) -> void:
	var extra := stat_lines(b.id, b.lvl, b)
	if b.lvl < D.max_lvl(b.id):
		var parts: PackedStringArray = []
		var cost := g.bill(D.cost(b.id, b.lvl))
		for k: String in cost:
			parts.append("%s %d" % [L.t(k) if L.T.has(k) else k, int(cost[k])])
		extra += "\n\n%s → %s  (%s)\n%s" % [L.t("upgrade"), L.t("lv", [b.lvl + 1]), ", ".join(parts), stat_lines(b.id, b.lvl + 1)]
	show_card(L.t("b_" + b.id), "", extra)
	var d := L.t("d_" + b.id) if L.T.has("d_" + b.id) else ""
	if d == "":
		return
	var v := vbox(8)   # what it is in one sentence, the rest behind "more", and the figures below
	_card_box.add_child(v)
	_card_box.move_child(v, 0)
	var line: String = Later.of("card_lines").first(d)
	if line == d:
		v.add_child(lbl(d, 19, INK, true))
	else:
		Later.of("card_view").fold(self, v, [lbl(line, 19, INK, true)], [lbl(d, 19, INK, true)])

# the card that tells of a piece whose own name has none
const CARD_OF := {"ladang": "cili", "kubur_cina": "kubur", "kubur_india": "kubur", "kubur_kadazan": "kubur", "kubur_iban": "kubur", "tugu_kancil": "kancil", "tugu_keris": "keris", "tugu_timah": "tin_money", "tugu_enggang": "enggang",
	"kolam_rangoli": "kolam", "gerai": "satay", "kereta_lembu": "kerbau", "perahu": "nelayan", "gong_besar": "gamelan_gong", "pentas_kecil": "dondang_sayang"}

static func culture_of(id: String) -> String:
	var k: String = CARD_OF.get(id, id)
	return k if Cards.has(k) else ""

## The story behind a building, in the same card as the festivals; its figures are one tap further.
func open_culture(b: Game.Bld) -> void:
	var k := culture_of(b.id)
	if k == "":
		_info_card(b)
		return
	Later.of("card_view").show_cards(self, PackedStringArray([k]), 0, [] if D.is_decor(b.id) else ["info", L.t("card_facts"), func() -> void: _info_card(b)])

func _playbill(b: Game.Bld) -> void:
	show_card(L.t("pentas_bill"), L.t("pentas_invite"))
	for id: String in Pentas.CAST:
		_card_box.add_child(ibtn("play", _watch_duet.bind(b, id), 1, L.t("pentas_" + id), 20))

# The stage fills the width on a phone. Frame the boards between two
# bands so the orthographic cut through the ground stays out of sight.
func _stage_frame(dim: ColorRect, act: Pentas) -> void:
	var h := maxf(0.0, (_vp.y - _vp.x * 0.66) * 0.5)
	var safe := _insets(_vp)
	var tall := h > 150.0 + maxf(safe.x, safe.y)
	if h > 0.0:
		for bottom in 2:
			var band := ColorRect.new()
			band.color = Color("341b1b")
			band.mouse_filter = Control.MOUSE_FILTER_IGNORE
			band.size = Vector2(_vp.x, h)
			band.position.y = _vp.y - h if bottom else 0.0
			dim.add_child(band)
			var rail := ColorRect.new()
			rail.color = GOLD
			rail.size = Vector2(_vp.x, 3.0)
			rail.position.y = 0.0 if bottom else h - 3.0
			band.add_child(rail)
			if tall:
				var box := vbox(12)
				band.add_child(box)
				box.alignment = BoxContainer.ALIGNMENT_CENTER
				box.position = Vector2(32, 0 if bottom else safe.x)
				box.size = Vector2(_vp.x - 64, h - (safe.y if bottom else safe.x))
				if not bottom and box.size.y >= 218:
					box.add_child(icon("pentas_kecil~0", 100))
				var line := lbl(L.t(act.dance + "_note") if bottom else L.t(act.dance), 21 if bottom else 28, CREAM if bottom else GOLD, true)
				line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				box.add_child(line)
				if bottom:
					var leave := ibtn("close", dim.queue_free, 1, L.t("close"), 20)
					leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					box.add_child(leave)
	if not tall:
		var strip := CenterContainer.new()
		dim.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		strip.offset_top = safe.x + 10
		strip.add_child(ibtn("close", dim.queue_free, 1, L.t(act.dance), 20))

func _watch_duet(b: Game.Bld, id: String) -> void:
	if not g.blds.has(b) or not card_open() or is_instance_valid(rig.front_row):
		return
	var act = g.fest.perform(b, id)
	if act == null:
		close_card()
		return
	# Keep the card's tap-to-dismiss and Android Back behaviour. The same
	# 3D view now looks onto the stage, with no second viewport to render.
	var dim := _card_dim as ColorRect
	_card_pan.hide()
	dim.color = Color.TRANSPARENT
	_stage_frame(dim, act)
	hud.hide()
	# A passer-by frozen on the path in front of the stage could be
	# bisected by the near plane. The two players belong to the building.
	var crowd: Array[Node3D] = []
	for group: Node3D in [g.agents, g.fest]:
		if group.visible:
			crowd.append(group)
			group.hide()
	var before := speed
	var enabled := rig.enabled
	rig.enabled = false
	rig.front_row = act
	act.begin_closeup()
	set_speed(0)
	# Let the duet play at its intended tempo even if village time is
	# paused or fast-forwarding. A second round catches the small details.
	var duration := float(Anim.ANIMS[act.dance]["len"]) * 2.0
	var tw := dim.create_tween().set_ignore_time_scale(true)
	tw.tween_method(act.advance, 0.0, duration, duration)
	tw.tween_callback(dim.queue_free)
	act.tree_exiting.connect(dim.queue_free)
	dim.tree_exiting.connect(func() -> void:
		for group in crowd:
			if is_instance_valid(group):
				group.show()
		if is_instance_valid(act):
			act.watching = false
			if is_instance_valid(g.fest) and g.fest.pentas == act:
				g.fest.clear_stage()
		if is_instance_valid(rig):
			rig.front_row = null
			rig.enabled = enabled
		if is_inside_tree() and is_instance_valid(hud):
			hud.visible = not hidden and title == null
			set_speed(before))

func open_info(b: Game.Bld) -> void:
	if b == null or hidden:
		return
	_open("info", "")
	sel = b
	sel_lvl = b.lvl
	sel_work = g.works.busy(b)   # site
	var maxl := D.max_lvl(b.id)
	# picture, name, level stars; the description is behind the info button
	head_box.add_child(pic("%s%d" % [b.id, b.lvl] if not D.is_decor(b.id) else "%s~%d" % [b.id, b.variant & 15], 64, true))
	var hv := vbox(0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	head_box.add_child(hv)
	var nm_text := L.t("b_" + b.id)
	var nm := lbl(nm_text, F_L if text_w(nm_text, F_L) <= _sheet_w() - 232.0 else 18, MAROON)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hv.add_child(nm)
	if maxl > 1:
		hv.add_child(_stars(b.lvl, maxl))
	var fp := Negeri.patch(str(Terrain.site().get("id", "")), 14.0) if HallFlag.of(b) != null else null
	if fp != null:   # the hall that flies the state's flag says which state it is
		var fr := hbox(6)
		fr.add_child(fp)
		fr.add_child(lbl(Negeri.label(str(Terrain.site()["id"])), 14, TEAK))
		hv.add_child(fr)
	if culture_of(b.id) != "" or not D.is_decor(b.id) or L.T.has("d_" + b.id):
		var ib := ibtn("info", func() -> void: open_culture(b), 1)
		ib.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head_box.add_child(ib)
	if g.works.is_site(b):   # site: not finished yet
		if D.B[b.id]["cat"] != "decor":
			sheet_body.add_child(Chain.strip(self, b.id))
		_site_panel(b)
		return
	# the status chip, then the figures
	sheet_body.add_child(chips_live(func() -> Array:
		if not g.blds.has(b):
			return []
		var rows: Array = [status_for(b)]
		rows.append_array(rows_for(b))
		return rows))
	if D.B[b.id]["cat"] != "decor":   # what it needs, what it makes, who uses that; and what is missing now
		sheet_body.add_child(Chain.strip(self, b.id, b))
	if b.slots > 0:
		_worker_row(b)
		_pref_row(b)
	if SiteStock.has_pile(b.id) and g.piles.on() and not sel_work:   # "bring it in": the workers carry off what lies here
		var bring := ibtn("cart", func() -> void:
			if g.piles.ask(b):
				main.sfx.play("pop"), 1, L.t("bring_in"), 24)
		bring.set_meta("key", "bring_in")
		sheet_body.add_child(bring)
		updaters.append(func() -> void:
			if is_instance_valid(bring):
				bring.disabled = not g.piles.can_ask(b))
	if b.id == "pentas_kecil" and b.woe == "":
		sheet_body.add_child(ibtn("music", _playbill.bind(b), 2, L.t("pentas_bill"), 22))
	if b.id == "gelanggang":
		var tb := _cost_btn("shield", L.t("train"), 0, func() -> void:
			var why := g.train()
			if why != "":
				toast(why, 1)
			else:
				main.sfx.play("build"))
		sheet_body.add_child(tb["btn"])
		var last := [""]
		updaters.append(func() -> void:
			if not is_instance_valid(tb["btn"]):
				return
			(tb["word"] as Label).text = L.t("training") if g.train_t >= 0.0 else L.t("train")
			var sig := str(g.train_cost()) + str(g.afford(g.train_cost()))
			if sig != last[0]:
				last[0] = sig
				_set_costs(tb["costs"], g.train_cost()))
	# upgrade: the cost as chips; what is missing in red, or the lock that stands in the way
	if sel_work:   # site: its next level is being built
		sheet_body.add_child(chips_live(func() -> Array: return g.works.rows(b)))
	elif b.lvl < maxl:
		var ub := _cost_btn("upgrade", L.t("upgrade"), 2, func() -> void:
			var why := g.upgrade_reason(b)
			if why != "":
				toast(why, 1)
			elif g.upgrade(b):
				if g.works.busy(b):
					main.sfx.play("pop")   # site
					return
				main.feel.raised(b))
		sheet_body.add_child(ub["btn"])
		var last := [""]
		updaters.append(func() -> void:
			if not is_instance_valid(ub["btn"]) or not g.blds.has(b):
				return
			var why := g.upgrade_reason(b)
			(ub["btn"] as Button).modulate = Color(1, 1, 1, 1.0 if why == "" else 0.62)
			var extra: Array = []
			if b.id == "istana":
				var need := int((D.ISTANA[b.lvl + 1] as Dictionary).get("pop", 0))
				if g.pop < need:
					extra.append(row("people", str(need), "bad"))
			elif b.lvl + 1 > g.istana_lvl():
				extra.append(row("lock", L.t("need_palace", [b.lvl + 1]), "warn"))
			var cost := g.bill(D.cost(b.id, b.lvl))   # (what will really be taken: beams first, Ways.bill)
			if b.id != "istana" and not extra.is_empty():
				cost = {}   # while the palace is too small the lock is what matters; the cost is on the info card
			var sig := str(extra) + str(cost) + str(g.afford(cost)) + why
			if sig != last[0]:
				last[0] = sig
				_set_costs(ub["costs"], cost, extra))
	# what else can be done with it: one row of picture + word buttons
	var acts := hbox(GAP)
	if b.id == "jalan" and b.lvl < maxl:
		var lv := b.lvl
		var all := ibtn("upgrade", func() -> void:
			if g.upgrade_roads(lv) > 0:
				main.feel.raised(b)
			else:
				toast(g.upgrade_reason(b), 1), 2, L.t("all_n", [0]), 24)
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(all)
		updaters.append(func() -> void:
			if not is_instance_valid(all) or not g.blds.has(b):
				return
			var n := 0
			for o in g.blds:
				if o.id == "jalan" and o.lvl == lv:
					n += 1
			all.text = L.t("all_n", [n]))
	if b.id == "istana":
		var pb := ibtn("road", open_planner, 2 if g.planner_ok() else 1, L.t("plan_open"), 24)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(pb)
	if b.id == "akademi":
		var sb := ibtn("learn", open_studies, 2, L.t("st_open"), 24)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(sb)
	if b.id == "tukar":
		var mk := ibtn("trade", open_market, 2, L.t("mk_open"), 24)
		mk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(mk)
	if b.id == "pelabuhan":
		var tr := ibtn("trade", open_trade, 2, L.t("trade"), 24)
		tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(tr)
	fui.host_btn(b, acts)  # fest
	if b.id != "istana":
		var mv := ibtn("move", func() -> void: start_move(b), 1, L.t("move"), 24)
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(mv)
		if Game.can_turn(b.id):
			acts.add_child(ibtn("rotate", func() -> void:
				if g.turn(b):
					main.feel.placed(b)
				else:
					toast(L.t("cant_turn"), 1), 1, "", 26))
		var armed: Array = [false, null]   # [asked once, the button]
		var dm := ibtn("demolish", func() -> void:
			if not armed[0]:
				armed[0] = true
				(armed[1] as Button).text = L.t("sure")
				set_glyph(armed[1], "check", 24)
				return
			close_sheet()
			g.demolish(b), 3, L.t("demolish"), 24)
		armed[1] = dm
		dm.set_meta("danger", true)
		dm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acts.add_child(dm)
	if acts.get_child_count() > 0:
		sheet_body.add_child(acts)
	else:
		acts.free()
	_reveal_n = 3

## A building site: what has been delivered, and a button that gives everything back.  # site
func _site_panel(b: Game.Bld) -> void:
	sheet_body.add_child(chips_live(func() -> Array: return g.works.rows(b)))
	var rm := _cost_btn("demolish", L.t("site_undo"), 3, func() -> void:
		close_sheet()
		g.demolish(b))
	(rm["btn"] as Button).set_meta("danger", true)
	var cost := Works._cost(g.works.job_of(b)) if g.works.job_of(b) != null else D.cost(b.id, 0)   # (what was paid comes back)
	for k: String in cost:
		(rm["costs"] as Container).add_child(chip(row(k, "+%d" % int(cost[k])), 18, true, true))
	sheet_body.add_child(rm["btn"])
	_reveal_n = 3

## Keeps the selected building in view: if the panel covers it, the camera slides it into the open part of the screen.
func _reveal() -> void:
	if sel == null or sheet_kind != "info" or not sheet.visible:
		return
	var p := rig.screen_of(sel.center() + Vector3(0, 0.5, 0))
	var covered := Rect2(sheet.position, sheet.size).grow(40.0)
	if not covered.has_point(p) and p.y > _top_bottom + 50.0 and p.y < _vp.y - 30.0 and p.x > 30.0 and p.x < _vp.x - 30.0:
		return
	var free := Rect2(0, _top_bottom, sheet.position.x, _vp.y - _top_bottom) if _wide else Rect2(0, _top_bottom, _vp.x, sheet.position.y - _top_bottom)
	var d := rig.ground_at(p) - rig.ground_at(free.get_center())
	rig.focus(rig.target + Vector3(d.x, 0, d.z))

# ----- orders -----

## The chip at the right: a basket and how many are waiting; green when one can be filled from the stores.
## The player's own villager: a face under the orders. A tap opens their page; before there is one, it goes for a first walk.
func _me_chip() -> void:
	var w = main.get("walk")
	me_box.visible = playing_now() and not (sheet.visible and _wide) and w != null and w.mode == "" and placing.is_empty()
	if not me_box.visible:
		return
	var u = g.bonds.my_unit()
	var key := "%s|%s" % [Walk.face_key(u) if u != null else "", not g.bonds.errand.is_empty()]
	if key != _me_key:
		_me_key = key
		for c in me_box.get_children():
			me_box.remove_child(c)
			c.queue_free()
		me_box.add_theme_stylebox_override("panel", sbox(Color(INK, 0.84), R_BTN, GOLD, 2, 5))
		me_box.custom_minimum_size = Vector2(TOUCH, TOUCH)
		var h := hbox(4)
		me_box.add_child(h)
		if u != null:
			thumbs.get_now(Walk.face_key(u))
			h.add_child(icon(Walk.face_key(u), 34))
		h.add_child(icon("walk" if g.bonds.errand.is_empty() else "quest", 26, true))
	me_box.reset_size()
	me_box.position = Vector2(_vp.x - 8.0 - _side.y - me_box.size.x, _top_bottom + 6.0 + (order_box.size.y + 6.0 if order_box.visible else 0.0))

func playing_now() -> bool:
	return main.playing and title == null

func _order_chip() -> void:
	var n = g.orders.open.size()
	var at_side := sheet.visible and _wide
	order_box.visible = n > 0 and not at_side and (main.get("walk") == null or main.walk.mode == "")
	if not order_box.visible:
		return
	var key := "%d|%d" % [n, g.orders.ready()]
	if key != _order_key:
		_order_key = key
		for c in order_box.get_children():
			order_box.remove_child(c)
			c.queue_free()
		order_box.add_theme_stylebox_override("panel", sbox(Color(JADE.darkened(0.25), 0.92) if g.orders.ready() > 0 else Color(INK, 0.84), R_BTN, GOLD, 2, 7))
		order_box.custom_minimum_size = Vector2(0, TOUCH)
		var h := hbox(5)
		order_box.add_child(h)
		h.add_child(icon("order", 28, true))
		h.add_child(lbl(str(n), 19, CREAM))
	order_box.reset_size()
	order_box.position = Vector2(_vp.x - 8.0 - _side.y - order_box.size.x, _top_bottom + 6.0)

## Who asks, for what (have / wanted), and what they pay.
func open_orders() -> void:
	var again := sheet.visible and sheet_kind == "orders"
	_open("orders", L.t("orders"), "order")
	var shown = g.orders.open.duplicate()   # one has run out, or another has come, while this is read: made again
	updaters.append(func() -> void:
		if g.orders.open != shown:
			(func() -> void:
				if sheet_kind == "orders":
					open_orders()).call_deferred())
	if g.orders.open.is_empty():
		sheet_body.add_child(lbl(L.t("no_orders"), F_M, TEAK, true))
	for o: Dictionary in g.orders.open:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.5), 1, 6))
		sheet_body.add_child(p)
		var h := hbox(GAP)
		p.add_child(h)
		h.add_child(pic("perahu~0" if o["by"] == "ship" and L.inland() else str(o["who"]), 58, true))
		var v := vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(v)
		var nm := lbl(str(o["name"]) if o["by"] != "ship" else L.t("ship_" + str(o["who"]).trim_suffix("1")), 17, MAROON)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(nm)
		var r := hbox(5)
		v.add_child(r)
		r.add_child(chips_live(func() -> Array:
			var ok = g.orders.can(o)
			return [row(o["r"], "%s/%d" % [num(minf(g.res.get(o["r"], 0.0), 9999.0)), o["n"]], "good" if ok else "")]))
		r.add_child(icon("right", 18))
		var pay := hbox(3)
		r.add_child(pay)
		pay.add_child(icon("emas", 26))
		pay.add_child(lbl(str(int(o["gold"])), F_M, INK))
		pay.add_child(icon("smile", 24))
		var b := ibtn("check", func() -> void:
			if g.orders.fill(o):
				main.sfx.play("coin")
				if g.orders.open.is_empty():
					close_sheet()
				else:
					open_orders()
			else:
				toast(L.t("not_enough"), 1), 2, "", 26)
		b.tooltip_text = L.t("tip_give")
		if again:   # one is gone and the next has come under the finger: it was not meant
			ActRow.guard(b, Luck.ms())
		b.custom_minimum_size = Vector2(56, TOUCH + 4.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		updaters.append(func() -> void:
			if is_instance_valid(b):
				b.modulate = Color(1, 1, 1, 1.0 if g.orders.can(o) else 0.55))

# ----- the village -----

## Happiness, needs, communities and harmony as rows of picture + bar / number, from the game's town_rows();
## until the game has that: people, food, idle hands, warriors, prosperity, tax.
func open_town() -> void:
	_open("town", book.title(), "people")   # the era is already in the top bar; a long title pushed the sheet off screen
	var holder := vbox(0)
	fui.town_btn(sheet_body)  # fest
	sheet_body.add_child(chips_live(book.season_rows))   # the wind of the season, and the durians when they drop
	# the player's favourites: a tap goes to them and stays with them
	var fr := hbox(6)
	fr.add_child(icon("star", 22))
	for u: Agents.Unit in (g.agents.folk + g.agents.kin):
		if u.pin and not u.gone and fr.get_child_count() < 8:
			var pc := pic(Walk.face_key(u), 40, true)
			pc.tooltip_text = g.agents.name_of(u)
			tappable(pc, func() -> void:
				close_sheet()
				main.walk.open(u)
				main.walk.follow())
			fr.add_child(pc)
	if fr.get_child_count() == 1:
		fr.add_child(lbl(L.t("card_pin_tip"), F_S, TEAK, true))
		(fr.get_child(1) as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_body.add_child(fr)
	book.gone_row(sheet_body)
	# who lives here comes first (this sheet opens from the people count); on a low screen the rest scrolls
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.add_theme_constant_override("separation", 8)
	sc.add_child(holder)
	sheet_body.add_child(sc)
	var last := [""]
	var upd := func() -> void:
		if not is_instance_valid(holder):
			return
		var rows := town_rows().filter(func(r: Dictionary) -> bool: return not str(r.get("icon", "")).begins_with("c_"))   # the communities are in the table below
		var who := _resident_counts()
		var sig := str(rows) + str(who)
		if sig == last[0]:
			return
		last[0] = sig
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
		holder.add_child(_residents(who))
		holder.add_child(rows_view(rows, _sheet_w() - 34.0))
		var need := holder.get_combined_minimum_size().y
		sc.custom_minimum_size.y = minf(need, maxf(160.0, _sheet_max_h() - 225.0))
		_place_sheet.call_deferred()
	updaters.append(upd)
	upd.call()

## Who lives here: for every community its children, grown-ups and elders (the young and the old are Agents.kin).
func _resident_counts() -> Array:
	var n := {}
	for c: String in D.COMM:
		n[c] = [0, int(g.comm.get(c, 0)), 0]
	for u: Agents.Unit in g.agents.kin:
		if n.has(u.comm) and not u.dead and not u.gone:
			n[u.comm][0 if u.age == 0 else 2] += 1
	var out: Array = []
	for c: String in D.COMM:
		if int(n[c][0]) + int(n[c][1]) + int(n[c][2]) > 0:
			out.append([c, n[c][0], n[c][1], n[c][2]])
	return out

## The residents as one small table: a row for each community, a column each for children, grown-ups and elders,
## and the sums along the bottom.
func _residents(who: Array) -> Control:
	var box := PanelContainer.new()
	var sb := sbox(PAPER2, R_CHIP, Color(TEAK, 0.3), 1, 8)
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	box.add_theme_stylebox_override("panel", sb)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 1)
	box.add_child(grid)
	var cell := func(text: String, col: Color, size := F_M) -> Label:
		var l := lbl(text, size, col)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.custom_minimum_size.x = 44.0
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(l)
		return l
	var soft := INK.lightened(0.3)
	grid.add_child(Control.new())
	var head := lbl(L.t("who_lives"), F_S, soft)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(head)
	for k: String in ["age_child", "age_grown", "age_old", "age_all"]:
		cell.call(L.t(k), soft, 13)
	var sum := [0, 0, 0]
	for r: Array in who:
		var c: String = r[0]
		var f := icon("who:%s:0:1" % D.COMM_INFO[c]["m"], 26)
		grid.add_child(f)
		var nm := lbl(L.t("c_" + c), F_M, INK)
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # ("Kadazan-Dusun" takes two lines where the columns beside it are wide)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(nm)
		for k in 3:
			sum[k] += int(r[1 + k])
			cell.call(str(int(r[1 + k])) if int(r[1 + k]) > 0 else "–", INK if int(r[1 + k]) > 0 else Color(INK, 0.35))
		cell.call(str(int(r[1]) + int(r[2]) + int(r[3])), MAROON)
	if who.size() > 1:
		grid.add_child(Control.new())
		var all := lbl(L.t("age_all"), F_S, soft)
		all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(all)
		for k in 3:
			cell.call(str(sum[k]), TEAK)
		cell.call(str(sum[0] + sum[1] + sum[2]), MAROON)
	return box

# ----- heroes -----

func open_heroes() -> void:
	_open("heroes", L.t("heroes"), "hero")
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 12
	sc.custom_minimum_size = Vector2(0, minf(D.HERO_ORDER.size() * 90.0 - 6.0, _sheet_max_h() - 90.0))
	sheet_body.add_child(sc)
	var list := vbox(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for h: String in D.HERO_ORDER:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.5), 1, 5))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(p)
		var rw := hbox(GAP)
		p.add_child(rw)
		var face := icon("hero_" + h, 70)
		rw.add_child(face)
		var v := vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		rw.add_child(v)
		var nm := lbl(L.t("h_" + h), 19, MAROON)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(nm)
		var line := hbox(6)
		v.add_child(line)
		var facts := hbox(6)
		line.add_child(facts)
		line.add_child(spacer())
		var ub := _cost_btn("upgrade", "", 2, func() -> void:
			if g.hero_up(h):
				main.sfx.play("good")
			else:
				toast(L.t("not_enough"), 1))
		(ub["btn"] as Button).size_flags_horizontal = Control.SIZE_SHRINK_END
		(ub["btn"] as Button).custom_minimum_size.y = TOUCH
		line.add_child(ub["btn"])
		var last := [""]
		updaters.append(func() -> void:
			if not is_instance_valid(nm):
				return
			var lv := g.hero_lvl(h)
			var per := int(D.HEROES[h]["per"])
			var cost := D.hero_cost(maxi(lv, 1))
			var sig := "%d|%s" % [lv, str(g.afford(cost))]
			if sig == last[0]:
				return
			last[0] = sig
			face.modulate = Color.WHITE if lv > 0 else Color(0.25, 0.22, 0.25, 0.7)
			for c in facts.get_children():
				facts.remove_child(c)
				c.queue_free()
			if lv > 0:
				facts.add_child(chip(row("star", str(lv), "", "ht_" + h)))
				facts.add_child(chip(row(HERO_ICON.get(h, "up"), "+%d%%" % (lv * per), "good", "hb_" + h, [lv * per])))
			else:
				var u := str(D.HEROES[h]["unlock"])
				var what := L.t("need_palace", [int(u.substr(6))]) if u.begins_with("istana") else L.t("b_" + u)
				facts.add_child(chip(row("lock", what, "", "hu_" + h)))
			var can := lv > 0 and lv < D.HERO_MAX
			(ub["btn"] as Button).visible = can
			if can:
				(ub["btn"] as Button).modulate = Color(1, 1, 1, 1.0 if g.afford(cost) else 0.62)
				_set_costs(ub["costs"], cost)
				(ub["btn"] as Button).custom_minimum_size.x = 56.0 + 60.0 * cost.size())

# ----- trade -----

func open_trade() -> void:
	_open("trade", L.t("trade"), "trade")
	if g.ship.is_empty() or not g.ship.get("docked", false):
		var nh := hbox(GAP)
		sheet_body.add_child(nh)
		nh.add_child(icon("clock", 30))
		nh.add_child(lbl(L.t("no_ship"), 19, TEAK, true))
		return
	var kind: String = g.ship["kind"]
	var hd := hbox(GAP)
	sheet_body.add_child(hd)
	hd.add_child(pic(kind + "1" if not L.inland() else "perahu~0", 64, true))
	hd.add_child(lbl(L.t("ship_" + str(g.ship.get("from", kind))), 20, INK, true))
	var deals: Array = g.ship["deals"]
	for k in deals.size():
		var deal: Dictionary = deals[k]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.5), 1, 6))
		sheet_body.add_child(p)
		var rw := hbox(GAP)
		if deal["get"].has(Armour.COAT):   # (the one thing on the list that is no good of the stores: it says what it is)
			var two := VBoxContainer.new()
			two.add_theme_constant_override("separation", 2)
			p.add_child(two)
			two.add_child(lbl(L.t("coat_deal"), 17, TEAK, true))
			two.add_child(rw)
		else:
			p.add_child(rw)
		rw.add_child(cost_row(deal["give"], true, 20))
		rw.add_child(icon("right", 22))
		rw.add_child(cost_row(deal["get"], false, 20))
		rw.add_child(spacer())
		var db := ibtn("check", func() -> void:
			var no := g.deal_block(k)
			if g.do_deal(k):
				main.sfx.play("coin")
			else:
				toast(L.t(no if no != "" else "not_enough"), 1), 2, L.t("deal"), 22)
		db.custom_minimum_size = Vector2(104, TOUCH + 2.0)
		rw.add_child(db)
		updaters.append(func() -> void:
			if not is_instance_valid(db):
				return
			db.disabled = deal["done"]
			db.modulate = Color(1, 1, 1, 1.0 if (deal["done"] or g.deal_block(k) == "") else 0.62)
			db.text = L.t("sold_out") if deal["done"] else L.t("deal"))

# ----- the barter market -----

var mk_from := "emas"
var mk_to := "kayu"
var mk_n := 50

## Pick what to give, what to get and how much; one line says what the market hands over, one button does it.
# ---------- the scoreboard ----------

var board_top: Array = []      # the board as last fetched
var board_of := 0

## A score, row by row: what there is and the points for it, with the total underneath.
func _score_rows(parts: Dictionary) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	for k: String in Game.SCORE_ROWS:
		if not parts.has(k):
			continue
		var v: Array = parts[k]
		var rw := hbox(6)
		rw.add_child(icon(str(Game.SCORE_ICON[k]), 24))
		var nm := lbl(L.t("sc_" + k), 17, INK)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rw.add_child(nm)
		rw.add_child(lbl(_short(float(v[0])), 17, Color(TEAK, 0.85)))
		var pts := lbl("+%d" % int(v[1]), 17, JADE)
		pts.custom_minimum_size = Vector2(70, 0)
		pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rw.add_child(pts)
		col.add_child(rw)
	col.add_child(HSeparator.new())
	var tot := hbox(6)
	var tl := lbl(L.t("board_total"), 20, MAROON)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tot.add_child(tl)
	tot.add_child(lbl(str(Game.score_of(parts)), 22, MAROON))
	col.add_child(tot)
	return col

## The view as it is now, without the panels: a small JPEG for the board (empty when no picture can be had).
func board_picture() -> PackedByteArray:
	root.visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	root.visible = true
	if img == null or img.is_empty():
		return PackedByteArray()
	var w := img.get_width()
	var h := img.get_height()
	var cw := mini(w, int(h * 16.0 / 9.0))   # the middle of the view, 16 : 9
	var ch := mini(h, int(cw * 9.0 / 16.0))
	img = img.get_region(Rect2i((w - cw) / 2, (h - ch) / 2, cw, ch))
	img.convert(Image.FORMAT_RGB8)
	img.resize(480, 270, Image.INTERPOLATE_LANCZOS)
	return img.save_jpg_to_buffer(0.78)

func open_board() -> void:
	var c: Cloud = main.cloud if main.get("cloud") != null else null
	_open("board", L.t("board"), "star")
	sheet_body.add_child(lbl(L.t("board_tip"), F_S, TEAK, true))
	# my township
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.5), 1, 8))
	sheet_body.add_child(p)
	var col := VBoxContainer.new()
	p.add_child(col)
	var head := hbox(GAP)
	col.add_child(head)
	var nm := lbl(book.title(), 22, MAROON)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	head.add_child(nm)
	head.add_child(btn(L.t("board_rename"), book.pick_name, 1, 16))
	var parts := g.score_parts()
	col.add_child(_score_rows(parts))
	if c == null or not c.available():
		sheet_body.add_child(lbl(L.t("board_offline"), F_S, Color("b4532a"), true))
		return
	var state := lbl(L.t("board_rank", [c.board_rank, c.board_score]) if c.board_id > 0 else L.t("board_pic_tip"), F_S, JADE if c.board_id > 0 else TEAK, true)
	col.add_child(state)
	var post := ibtn("star", func() -> void: pass, 2, L.t("board_again") if c.board_id > 0 else L.t("board_post"))
	post.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(post)
	post.pressed.connect(func() -> void:
		if post.disabled:
			return
		post.disabled = true
		var name_ = book.title()
		var mine := g.score_parts()
		var jpg: PackedByteArray = await board_picture()
		if is_instance_valid(state):
			state.text = L.t("board_wait")
		c.board_post(name_, mine, jpg)
		var r: Array = await c.board_posted
		if r[0]:
			main.sfx.play("camera")
			toast(L.t("board_ok", [int(r[1].get("rank", 0)), int(r[1].get("of", 0))]), 2)
			if sheet_kind == "board":
				open_board()
		else:
			toast(L.t("board_fail", [L.t("board_unreachable") if r[2] in ["offline", "server", "no_server"] else str(r[2])]), 1)
			if is_instance_valid(post):
				post.disabled = false
				state.text = L.t("board_pic_tip"))
	# everybody's
	sheet_body.add_child(lbl(L.t("board_top"), 19, TEAK))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	sheet_body.add_child(list)
	var fill := func() -> void:
		for ch in list.get_children():
			ch.queue_free()
		if board_top.is_empty():
			list.add_child(lbl(L.t("board_empty"), F_S, TEAK, true))
		for k in board_top.size():
			var e: Dictionary = board_top[k]
			if c.hidden.has(int(e.get("id", 0))):   # (put away by this player: open_board_entry)
				continue
			var own: bool = int(e.get("id", 0)) == c.board_id
			var b := btn("%d.  %s" % [k + 1, Story.board_name(e)], func() -> void: open_board_entry(e, k + 1), 2 if own else 1, 18)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, TOUCH)
			var sc := lbl(str(int(e.get("score", 0))), 18, CREAM)
			sc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			sc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			sc.position.x -= 12.0
			sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(sc)
			list.add_child(b)
	if board_top.is_empty():
		list.add_child(lbl(L.t("board_loading"), F_S, TEAK, true))
	else:
		fill.call()
	c.board_top(50)
	var got: Array = await c.board_listed
	if sheet_kind != "board" or not is_instance_valid(list):
		return
	if got[0]:
		board_top = got[1]
		board_of = int(got[2])
		fill.call()
	elif board_top.is_empty():
		for ch in list.get_children():
			ch.queue_free()
		list.add_child(lbl(L.t("board_unreachable"), F_S, Color("b4532a"), true))

var _entry: Array = []   # the one being looked at: it is there again after the screen has turned

## One township on the board: its picture and its score row by row.
func open_board_entry(e: Dictionary, place: int) -> void:
	_entry = [e, place]
	var c: Cloud = main.cloud
	_open("board_entry", "%d.  %s" % [place, Story.board_name(e)], "star")
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(0, 150)
	sheet_body.add_child(pic)
	var wait := lbl(L.t("board_loading") if e.get("shot", false) else L.t("board_no_pic"), F_S, TEAK)
	sheet_body.add_child(wait)
	var parts: Dictionary = e.get("parts", {}) if typeof(e.get("parts")) == TYPE_DICTIONARY else {}
	sheet_body.add_child(_score_rows(parts))
	var back := ibtn("back", open_board, 1, L.t("board_back"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet_body.add_child(back)
	var id := int(e.get("id", 0))
	if id != c.board_id:   # somebody else's: the app stores ask for a way to report what others have put up, and to be rid of it
		var acts := hbox(GAP)
		sheet_body.add_child(acts)
		for a: Array in [["eye_off", "board_hide", func() -> void:
					c.hide_entry(id)
					toast(L.t("board_hidden"), 0)
					open_board()],
				["warn", "board_report", func() -> void:
					DisplayServer.clipboard_set("Kampung Malaysia #%d" % id)   # (which one it is about)
					toast(L.t("board_reported", [id]), 0)
					OS.shell_open(Cloud.CONTACT)]]:
			var ab := ibtn(a[0], a[2], 1, L.t(a[1]), 22)
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acts.add_child(ab)
	if not e.get("shot", false):
		return
	c.board_shot(id)
	while true:
		var r: Array = await c.board_pic
		if not is_instance_valid(pic) or sheet_kind != "board_entry":
			return
		if int(r[0]) != id:
			continue
		if r[1] != null:
			pic.texture = r[1]
			wait.visible = false
		else:
			wait.text = L.t("board_no_pic")
		return

# ---------- the town planner ----------

var plan_list: Array = []      # what the planner proposed when the sheet was opened
var plan_sel := ""
var pui              # rearranging the town: its part of this sheet, and the chip while the roads are up
var plan_node: MultiMeshInstance3D

## Draws a plan on the land (nothing: takes the drawing away).
func _plan_preview(tiles: Array) -> void:
	if plan_node != null:
		plan_node.queue_free()
		plan_node = null
	if tiles.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.86, 0.86)
	mm.mesh = pm
	mm.instance_count = tiles.size()
	for k in tiles.size():
		var t: Vector2i = tiles[k]
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(t.x + 0.5, g.terrain.height(t.x + 0.5, t.y + 0.5) + 0.07, t.y + 0.5)))
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1.0, 0.86, 0.3, 0.82)
	sm.no_depth_test = true
	plan_node = MultiMeshInstance3D.new()
	plan_node.multimesh = mm
	plan_node.material_override = sm
	plan_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(plan_node)

## The planner's sheet: three layouts for the township as it stands, each with its length and its price.
func open_planner(again := false) -> void:
	_open("planner", L.t("plan_open"), "road")
	if not g.planner_ok():
		sheet_body.add_child(lbl(L.t("plan_need", [Planner.UNLOCK]), 19, TEAK, true))
		return
	if not g.plan_q.is_empty():
		var busy := lbl("", 19, TEAK, true)
		sheet_body.add_child(busy)
		var upd := func() -> void:
			busy.text = L.t("plan_busy", [g.plan_q.size()])
			if g.plan_q.is_empty():
				open_planner.call_deferred()
		upd.call()
		updaters.append(upd)
		return
	if not again or plan_list.is_empty():
		plan_list = Planner.plans(g)
		if not again:
			plan_sel = ""
			pui.shown = {}
	pui.part(sheet_body)
	if not (pui.shown.get("tiles", []) as Array).is_empty():
		return   # (one plan at a time: the three others are there again when the sheet is next opened)
	sheet_body.add_child(lbl(L.t("plan_intro"), 16, Color(TEAK, 0.85), true))
	if not plan_list.is_empty() and int(plan_list[0]["cut"]) > 0:
		sheet_body.add_child(lbl(L.t("plan_cut", [int(plan_list[0]["cut"])]), 15, Color("b4532a"), true))
	for pl: Dictionary in plan_list:
		var id: String = pl["id"]
		var tiles: Array = pl["tiles"]
		var on: bool = id == plan_sel
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(Color("fff1c9") if on else PAPER2, R_BTN, Color(TEAK, 0.9 if on else 0.4), 2 if on else 1, 8))
		sheet_body.add_child(p)
		var col := VBoxContainer.new()
		p.add_child(col)
		col.add_child(lbl(L.t("plan_" + id), 20, TEAK))
		col.add_child(lbl(L.t("pd_" + id), 16, Color(TEAK, 0.8), true))
		if tiles.is_empty():
			col.add_child(lbl(L.t("plan_nothing") if int(pl["all"]) == 0 else L.t("limit"), 16, Color("3d7a3a") if int(pl["all"]) == 0 else RED, true))
			continue
		col.add_child(lbl(L.t("plan_sum", [tiles.size(), int(pl["linked"]), int(pl["doors"])]), 16, INK, true))
		if pl["short"]:
			col.add_child(lbl(L.t("plan_short", [int(pl["all"]), tiles.size()]), 15, Color("b4532a"), true))
		var rw := hbox(GAP)
		col.add_child(rw)
		var cost: Dictionary = g.repave.cost_for(tiles.size())   # (paving that is kept is laid first, for nothing)
		var cr := cost_row(cost, true, 19)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rw.add_child(cr)
		var show := btn(L.t("plan_show"), func() -> void:
			plan_sel = id
			pui.shown = {}
			_plan_preview(tiles)
			var mid := Vector3.ZERO
			for t: Vector2i in tiles:
				mid += Vector3(t.x + 0.5, 0, t.y + 0.5)
			rig.focus(mid / float(tiles.size()))
			open_planner(true), 2 if not on else 1, 17)
		show.custom_minimum_size = Vector2(0, TOUCH)
		rw.add_child(show)
		if on:
			var go := btn(L.t("plan_build"), func() -> void:
				var why := g.plan_lay(tiles)
				if why != "":
					toast(why, 1)
					return
				plan_list = []
				plan_sel = ""
				close_sheet(), 2, 17)
			go.custom_minimum_size = Vector2(0, TOUCH)
			go.disabled = not g.afford(cost)
			rw.add_child(go)

## The academy's studies: what each is worth, how far it has got, and which one the scholars are at.
func open_studies() -> void:
	_open("studies", L.t("b_akademi"), "learn")
	if g.academy() == null:
		sheet_body.add_child(lbl(L.t("st_none"), 19, TEAK, true))
		return
	if g.study_now != "" and g.study_rate() <= 0.0:
		sheet_body.add_child(lbl(L.t("st_idle"), 17, Color("b4532a"), true))
	for k: String in D.STUDY_ORDER:
		var s: Dictionary = D.STUDIES[k]
		var got := float(g.studies.get(k, 0.0))
		var now: bool = k == g.study_now
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2 if not now else Color("fff1c9"), R_BTN, Color(TEAK, 0.9 if now else 0.4), 2 if now else 1, 8))
		sheet_body.add_child(p)
		var rw := hbox(GAP)
		p.add_child(rw)
		rw.add_child(icon(str(s["icon"]), 40))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rw.add_child(col)
		col.add_child(lbl(L.t("study_" + k), 20, TEAK))
		col.add_child(lbl(L.t("sd_" + k, [int(round(float(s["v"]) * 100.0))]), 16, Color(TEAK, 0.8), true))
		if got >= 1.0:
			rw.add_child(lbl("✓ " + L.t("st_done"), 18, Color("3d7a3a")))
			continue
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = got
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10)
		col.add_child(bar)
		var left := lbl("", 15, Color(TEAK, 0.75))
		col.add_child(left)
		var upd := func() -> void:
			bar.value = float(g.studies.get(k, 0.0))
			var r := g.study_rate() if k == g.study_now else 0.0
			left.text = (L.t("st_now") + " · " + L.t("st_left", ["%.1f" % ((1.0 - bar.value) / r / DaySky.DAY_LEN)])) if r > 0.0 else "%d%%" % int(bar.value * 100.0)
			if bar.value >= 1.0 or (k == g.study_now) != now:
				open_studies.call_deferred()
		upd.call()
		updaters.append(upd)
		if not now:
			var pb := btn(L.t("st_pick"), func() -> void:
				g.study_pick(k)
				open_studies(), 2, 17)
			pb.custom_minimum_size = Vector2(0, TOUCH)
			rw.add_child(pb)

func open_market() -> void:
	_open("market", L.t("b_tukar"), "trade")
	if g.market() == null:
		sheet_body.add_child(lbl(L.t("mk_none"), 19, TEAK, true))
		return
	for side: String in ["from", "to"]:
		sheet_body.add_child(lbl(L.t("mk_give" if side == "from" else "mk_get"), 17, TEAK))
		var fl := flow(5, 5)
		sheet_body.add_child(fl)
		for r: String in D.MARKET:
			if not good_shown(r):
				continue
			var on: bool = r == (mk_from if side == "from" else mk_to)
			var rb := btn("", func() -> void:
				if side == "from":
					if r == mk_to:
						mk_to = mk_from
					mk_from = r
				else:
					if r == mk_from:
						mk_from = mk_to
					mk_to = r
				open_market(), 2 if on else 1, 16)
			rb.icon = tex_of(r, 30)
			rb.add_theme_constant_override("icon_max_width", 30)
			rb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rb.custom_minimum_size = Vector2(TOUCH + 4.0, TOUCH)
			rb.tooltip_text = L.t(r)
			if side == "from":   # how much of it there is to give
				rb.text = _short(float(g.res.get(r, 0.0)))
				rb.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
				rb.custom_minimum_size.x = TOUCH + 34.0
			fl.add_child(rb)
	var lots := hbox(5)
	sheet_body.add_child(lots)
	for n: int in D.MARKET_LOTS:
		var lb := btn(str(n), func() -> void:
			mk_n = n
			open_market(), 2 if n == mk_n else 1, 18)
		lb.custom_minimum_size = Vector2(TOUCH + 12.0, TOUCH)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lots.add_child(lb)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER2, R_BTN, Color(TEAK, 0.5), 1, 6))
	sheet_body.add_child(p)
	var rw := hbox(GAP)
	p.add_child(rw)
	var got := g.market_get(mk_from, mk_to, mk_n)
	rw.add_child(cost_row({mk_from: mk_n}, true, 20))
	rw.add_child(icon("right", 22))
	rw.add_child(cost_row({mk_to: got}, false, 20))
	rw.add_child(spacer())
	var db := ibtn("check", func() -> void:
		var why := g.market_block(mk_from, mk_to, mk_n)
		if why != "":
			toast(L.t(why), 1)
		elif g.market_trade(mk_from, mk_to, mk_n) > 0:
			main.sfx.play("coin")
			open_market(), 2, L.t("deal"), 22)
	db.custom_minimum_size = Vector2(104, TOUCH + 2.0)
	rw.add_child(db)
	updaters.append(func() -> void:
		if is_instance_valid(db):
			db.modulate = Color(1, 1, 1, 1.0 if g.market_block(mk_from, mk_to, mk_n) == "" else 0.62))
	sheet_body.add_child(lbl(L.t("mk_rate", [int(round(g.market_rate() * 100.0))]), 15, Color(TEAK, 0.8), true))

static func _short(v: float) -> String:
	return str(int(v)) if v < 10000.0 else "%dk" % int(v / 1000.0) if v < 1000000.0 else "%.1fM" % (floorf(v / 100000.0) / 10.0)

# ----- settings -----

func _tile(glyph: String, word: String, state: String, kind: int, cb: Callable) -> Button:
	var b := ibtn(glyph, cb, kind, word if state == "" else "%s\n%s" % [word, state], 32)
	b.add_theme_font_size_override("font_size", 17)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 66)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.resized.connect(func() -> void:   # a long name, or a long word of another language, is written smaller rather than cut
		var need := maxf(text_w(word, 17), text_w(state, 17))
		b.add_theme_font_size_override("font_size", clampi(int(17.0 * word_room(b) / maxf(need, 1.0)), 13, 17)))
	return b

## How much room there is for the words of a button, beside its picture (or under it, where the whole width is theirs).
static func word_room(b: Button) -> float:
	var room := b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
	if b.icon != null and b.vertical_icon_alignment != VERTICAL_ALIGNMENT_TOP:
		room -= minf(b.icon.get_width(), b.get_theme_constant("icon_max_width")) + b.get_theme_constant("h_separation")
	return room

## One line of Settings: [icon + word: on/off] [a bar to drag]. Dragging the bar to the left end switches it off.
func _vol_row(glyph: String, word: String, is_sound: bool) -> Control:
	var on: bool = Prefs.sound if is_sound else Prefs.music
	var h := hbox(GAP)
	var b := ibtn(glyph, func() -> void:
		if is_sound:
			Prefs.sound = not Prefs.sound
			if Prefs.sound and Prefs.vol_sound < 0.05:
				Prefs.vol_sound = 0.6
		else:
			Prefs.music = not Prefs.music
			if Prefs.music and Prefs.vol_music < 0.05:
				Prefs.vol_music = 0.6
		Prefs.save_all()
		main.sfx.apply()
		open_settings(), 2 if on else 1, word, 28)
	b.custom_minimum_size = Vector2(118, TOUCH + 8.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(b)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = (Prefs.vol_sound if is_sound else Prefs.vol_music) if on else 0.0
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(120, TOUCH + 8.0)
	s.focus_mode = Control.FOCUS_NONE
	s.scrollable = false   # (the wheel scrolls the sheet, it does not change the volume in passing)
	s.add_theme_stylebox_override("slider", _bar_box(Color(TEAK, 0.22)))
	s.add_theme_stylebox_override("grabber_area", _bar_box(GOLD if is_sound else JADE))
	s.add_theme_stylebox_override("grabber_area_highlight", _bar_box(GOLD if is_sound else JADE))
	for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(k, _knob())
	var num_ := lbl("%d%%" % roundi(s.value * 100.0), 18, INK)
	num_.custom_minimum_size = Vector2(54, 0)
	num_.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		num_.text = "%d%%" % roundi(v * 100.0)
		if is_sound:
			Prefs.vol_sound = v
			Prefs.sound = v > 0.02
		else:
			Prefs.vol_music = v
			Prefs.music = v > 0.02
		main.sfx.apply())
	s.drag_ended.connect(func(_changed: bool) -> void:
		Prefs.save_all()
		if is_sound and Prefs.sound:
			main.sfx.play("tap")   # how loud it is now
		if (Prefs.sound if is_sound else Prefs.music) != on:
			open_settings())       # the button shows off / on
	h.add_child(s)
	h.add_child(num_)
	return h

func _bar_box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(6)
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb

var _knob_tex: ImageTexture
## The round handle of a bar: cream with a teak rim, big enough for a thumb.
func _knob() -> ImageTexture:
	if _knob_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var c := Vector2(n - 1, n - 1) * 0.5
		for y in n:
			for x in n:
				var d := Vector2(x, y).distance_to(c)
				var a := clampf(30.0 - d, 0.0, 1.0)
				var col := CREAM.lerp(TEAK, clampf(d - 24.5, 0.0, 1.0))
				img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
		img.resize(34, 34, Image.INTERPOLATE_LANCZOS)
		_knob_tex = ImageTexture.create_from_image(img)
	return _knob_tex

func open_settings() -> void:
	_open("settings", L.t("settings"), "settings")
	sheet_body.add_child(chips_live(func() -> Array:
		return [row("map", "%s · %s" % [site_name(), L.t("s_%s_kind" % Terrain.site()["id"])]), row("star", L.t("era%d" % g.istana_lvl())), row("sun", L.t("day", [g.day]))]))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	sheet_body.add_child(grid)
	# sound and music: a button that switches it off and on, and a bar to drag for how loud
	sheet_body.add_child(_vol_row("sound", L.t("sound"), true))
	sheet_body.add_child(_vol_row("music", L.t("music"), false))
	# the small pictures over people's heads that tell what they are doing (Doing): a line to itself, the words are long
	sheet_body.add_child(_tile("worker", L.t("show_doing"), L.t("on") if Prefs.doing else L.t("off"), 2 if Prefs.doing else 1, func() -> void:
		Prefs.doing = not Prefs.doing
		Prefs.save_all()
		open_settings()))
	sheet_body.move_child(grid, -1)
	grid.add_child(_tile("lang", L.t("lang"), L.NAMES[L.lang], 1, func() -> void:
		L.lang = (L.lang + 1) % 3
		Prefs.save_all()
		rebuild()
		open_settings()))
	grid.add_child(_tile("quality", L.t("quality"), L.t("low") if Prefs.low else L.t("high"), 1, func() -> void:
		Prefs.by_hand = true
		if await QualityTurn.to(main, not Prefs.low) and sheet_kind == "settings":   # (nothing else was opened meanwhile)
			open_settings()))
	var own := g.run == null   # in a short run the rules are the run's: nothing here to switch, only the way home
	if own:
		grid.add_child(_tile("heart", L.t("peace"), L.t("on") if g.peace else L.t("off"), 2 if g.peace else 1, func() -> void:
			g.set_peace(not g.peace)
			toast(L.t("peace_on" if g.peace else "peace_off"), 0)
			open_settings()))
		grid.add_child(_tile("smile", L.t("santai"), L.t("on") if g.santai else L.t("off"), 2 if g.santai else 1, func() -> void:
			g.set_santai(not g.santai)
			toast(L.t("santai_on" if g.santai else "santai_off"), 0)
			open_settings()))
		grid.add_child(_tile("map", L.t("name_tile"), book.title(), 1, book.pick_name))
		grid.add_child(_tile("moon", L.t("quick_night"), L.t("on") if Prefs.quick_night else L.t("off"), 2 if Prefs.quick_night else 1, func() -> void:
			Prefs.quick_night = not Prefs.quick_night
			Prefs.save_all()
			open_settings()))
	if TurnNote.app():
		grid.add_child(_tile("rotate", TurnNote.t("tile"), L.t("on") if Prefs.sideways else L.t("off"), 2 if Prefs.sideways else 1, func() -> void:
			TurnNote.set_sideways(not Prefs.sideways)
			open_settings()))
	home_note.tile(grid)
	if Feel.in_hand():
		grid.add_child(_tile("buzz", L.t("buzz"), L.t("on") if Prefs.buzz else L.t("off"), 2 if Prefs.buzz else 1, func() -> void:
			Prefs.buzz = not Prefs.buzz
			Prefs.save_all()
			Feel.buzz(Feel.BUZZ_DONE)   # what it is like (nothing when it has just been switched off)
			open_settings()))
	grid.add_child(_tile("target", L.t("auto_cam"), L.t("on") if Prefs.auto_cam else L.t("off"), 2 if Prefs.auto_cam else 1, func() -> void:
		Prefs.auto_cam = not Prefs.auto_cam
		Prefs.save_all()
		open_settings()))
	if own:
		grid.add_child(_tile("eye", L.t("sit_auto"), L.t("on") if Prefs.sit_back else L.t("off"), 2 if Prefs.sit_back else 1, func() -> void:
			Prefs.sit_back = not Prefs.sit_back
			Prefs.save_all()
			open_settings()))
		grid.add_child(_tile("camera", L.t("al_self"), L.t("on") if Prefs.album else L.t("off"), 2 if Prefs.album else 1, func() -> void:
			Prefs.album = not Prefs.album
			Prefs.save_all()
			open_settings()))
	if not Prefs.low:   # photographs (PhotoLens); in Saver mode they are sharp all over
		grid.add_child(_tile("camera", L.t("soft_back"), L.t("on") if Prefs.soft else L.t("off"), 2 if Prefs.soft else 1, func() -> void:
			Prefs.soft = not Prefs.soft
			Prefs.save_all()
			open_settings()))
	if own:
		grid.add_child(_tile("rain", L.t("hazards"), L.t("on") if Prefs.hazards else L.t("off"), 2 if Prefs.hazards else 1, func() -> void:
			Prefs.hazards = not Prefs.hazards
			Prefs.save_all()
			open_settings()))
		grid.add_child(_tile("star", L.t("board"), "%d" % Game.score_of(g.score_parts()), 2, open_board))
		grid.add_child(_tile("quest", L.t("tut_offer"), "", 1, func() -> void:   # the first guide, once more
			close_sheet()
			tutor.again()))
		grid.add_child(_tile("walk", L.t("res_offer"), "", 1, func() -> void:   # ...and the one to living here as a villager
			close_sheet()
			tutor.again_me()))
		if main.get("cloud") != null and main.cloud.available():
			grid.add_child(_tile("save", L.t("cloud"), Cloud.pretty(main.cloud.code) if main.cloud.code != "" else L.t("cloud_none"), 2 if main.cloud.code != "" else 1, open_cloud))
		var won := 0
		for c: String in Cabaran.ORDER:
			won += Piala.medal_of(c)
		grid.add_child(_tile("clock", L.t("mode_run"), L.t("cab_medals_n", [won, Cabaran.ORDER.size() * 3]), 2, func() -> void:
			close_sheet()
			g.save_game()
			rui.show_picker(_leave_title)))
		# the player's kampungs: a new one is begun from there, and the present one is kept
		grid.add_child(_tile("home", L.t("kp_title"), L.t("kp_n", [Shelf.count() + 1]), 2, func() -> void:
			_kp_armed = ""
			open_kampungs()))
	else:
		grid.add_child(_tile("home", L.t("cab_leave"), L.t("cab_leave_text"), 1, func() -> void: main.go_home()))
	Desk.tiles(self, grid)
	news.settings(sheet_body)
	var cr := lbl("Kampung Malaysia v%s · Godot Engine · LXGW WenKai (OFL)" % Updater.version(), 13, TEAK, true)
	cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_body.add_child(cr)
	var pv := lbl(L.t("privacy"), 15, TEAK, true)   # the app stores ask for this link inside the game
	pv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pv.custom_minimum_size = Vector2(0, TOUCH)
	tappable(pv, func() -> void: OS.shell_open(Cloud.HOST + "/privacy/#" + ["zh", "en", "ms"][L.lang]), true)
	sheet_body.add_child(pv)
	var lic := lbl(About.t("title"), 15, TEAK, true)   # (their text has to go with every copy of the game)
	lic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lic.custom_minimum_size = Vector2(0, TOUCH)
	tappable(lic, func() -> void: About.open(self), true)
	sheet_body.add_child(lic)
	# one small line about the device, so that a screenshot of this sheet says what the game is running on
	var dev := lbl("%s · %s%s" % [RenderingServer.get_video_adapter_name(), L.t("low") if Prefs.low else L.t("high"),
		(" · pics %d%s" % [thumbs.baked_count(), (" -%d" % thumbs.failed) if thumbs.failed > 0 else ""]) if thumbs != null else ""], 11, Color(TEAK, 0.7), true)
	dev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev.custom_minimum_size = Vector2(0, 26)
	tappable(dev, open_log)   # for bug reports: what the game and the phone's graphics driver wrote down
	sheet_body.add_child(dev)
	# how many pictures a second the device is drawing just now, and whether the villagers move at the smooth rate
	var rate := lbl("", F_S, TEAK, true)
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet_body.add_child(rate)
	sheet_body.move_child(rate, dev.get_index())
	var shown := [""]
	var upd := func() -> void:
		if not is_instance_valid(rate):
			return
		var now := int(round(Engine.get_frames_per_second()))
		var txt := L.t("fps_line", [now, int(round(Anim.wanted_fps())), L.t("fps_smooth" if Anim.smooth else ("fps_saver" if Prefs.low else "fps_thrifty"))])
		if txt != shown[0]:
			shown[0] = txt
			rate.text = txt
	updaters.append(upd)
	upd.call()

## The record for bug reports (Diag): small print, and one button that copies it.
func open_log() -> void:
	_open("log", L.t("log"), "settings")
	var lines := Diag.report()
	sheet_body.add_child(ibtn("save", func() -> void:
		DisplayServer.clipboard_set("\n".join(lines))
		toast(L.t("copied"), 0), 2, L.t("copy"), 24))
	var t := lbl("\n".join(lines), 10, INK, true)
	t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	sheet_body.add_child(t)

# ---------- cloud save ----------

var _cloud_typed := ""

## The kampung code, a Save button, and a letter pad to load another kampung by its code (no keyboard needed).
## now: the player has asked for the code already, so it is fetched as if the button had been pressed.
func open_cloud(typed_ := "", now := false) -> void:
	var c: Cloud = main.cloud
	_open("cloud", L.t("cloud"), "save")
	var note := lbl(L.t("cloud_newer_tip" if c.newer else ("cloud_tip" if c.code != "" else "cloud_first")), F_S, MAROON if c.newer else TEAK, true)
	sheet_body.add_child(note)
	var state := lbl("", F_S, JADE, true)
	if c.code != "":   # the code, large, with a button that copies it
		var mine := hbox(GAP)
		sheet_body.add_child(mine)
		var code := lbl(Cloud.pretty(c.code), 30, MAROON)
		code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mine.add_child(code)
		var cb: Array = [null]
		var copy := ibtn("book", func() -> void:
			var text := Cloud.pretty(c.code)
			DisplayServer.clipboard_set(text)
			if OS.has_feature("web"):
				JavaScriptBridge.eval("if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText('%s');" % text, true)
			bubble(L.t("cloud_copied"), cb[0]), 1, L.t("cloud_copy"))
		cb[0] = copy
		mine.add_child(copy)
	var top := hbox(GAP)
	sheet_body.add_child(top)
	var sb := ibtn("save", func() -> void: pass, 2, L.t("cloud_mine" if c.newer else ("cloud_again" if c.code != "" else "cloud_get")))
	if c.newer:
		top.add_child(ibtn("down", func() -> void: _cloud_fetch(c.code, state), 2, L.t("cloud_theirs")))
	top.add_child(sb)
	state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(state)
	sb.pressed.connect(func() -> void:
		if c.busy:
			return
		state.text = L.t("cloud_wait")
		c.push(g.save_game(), c.newer)   # (another device has saved since: the button then says "Keep this one")
		var r: Array = await c.saved
		if not is_instance_valid(state):
			return
		if r[0]:
			toast(L.t("cloud_ok"), 2)
			open_cloud()
		elif r[2] == "newer":
			open_cloud()
		else:
			state.text = L.t("cloud_slow" if r[2] == "slow_down" else "cloud_fail"))
	if now and c.code == "":
		sb.pressed.emit()
	_code_pad(sheet_body, state, typed_)

## Loading by code: a pad of letters, so that no keyboard is needed, and a button that pastes one. `state` says how it goes.
func _code_pad(box: Container, state: Label, typed_: String, key := TOUCH) -> void:
	var c: Cloud = main.cloud
	_cloud_typed = typed_
	var typed := lbl("____-____-____", 26 if key == TOUCH else 34, INK)
	typed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(typed)
	var show := func() -> void:
		var t := _cloud_typed + "_".repeat(12 - _cloud_typed.length())
		typed.text = "%s-%s-%s" % [t.substr(0, 4), t.substr(4, 4), t.substr(8, 4)]
	show.call()
	var pad := GridContainer.new()
	pad.columns = 8
	pad.add_theme_constant_override("h_separation", 4)
	pad.add_theme_constant_override("v_separation", 4)
	box.add_child(pad)
	for ch in Cloud.LETTERS:
		var kb := btn(ch, func() -> void: pass, 1, 20 if key == TOUCH else 27)
		kb.custom_minimum_size = Vector2(key, key)
		kb.pressed.connect(func() -> void:
			if _cloud_typed.length() < 12:
				_cloud_typed += ch
				show.call())
		pad.add_child(kb)
	var acts := hbox(GAP)
	box.add_child(acts)
	acts.add_child(ibtn("back", func() -> void:
		_cloud_typed = _cloud_typed.substr(0, maxi(0, _cloud_typed.length() - 1))
		show.call(), 1))
	var pb: Array = [null]
	var paste := ibtn("book", func() -> void:   # a code copied on another phone or sent in a message
		var got := DisplayServer.clipboard_get()
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window._kmPaste=''; if (navigator.clipboard && navigator.clipboard.readText) navigator.clipboard.readText().then(function(t){window._kmPaste=t;}).catch(function(){});", true)
			await get_tree().create_timer(0.5).timeout
			var js = JavaScriptBridge.eval("window._kmPaste || ''", true)
			if js != null and str(js) != "":
				got = str(js)
		if not is_instance_valid(typed):
			return
		var t := Cloud.tidy(got)
		if t.length() == 12:
			_cloud_typed = t
			show.call()
		else:
			bubble(L.t("cloud_nopaste"), pb[0]), 1, L.t("cloud_paste"))
	pb[0] = paste
	acts.add_child(paste)
	var warn := lbl(L.t("cloud_replace" if Shelf.full() else "cloud_keep") if g.settled else "", F_S, TEAK, true)
	warn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acts.add_child(warn)
	var lb := ibtn("down", func() -> void: pass, 3, L.t("cloud_load"))
	acts.add_child(lb)
	lb.pressed.connect(func() -> void:
		if _cloud_typed.length() == 12:
			_cloud_fetch(_cloud_typed, state))
	# kampungs this device had before: a tap fills in the code
	if not c.old.is_empty():
		box.add_child(lbl(L.t("cloud_old"), F_S, TEAK, true))
		var fl := flow(GAP, GAP)
		box.add_child(fl)
		for was: String in c.old:
			fl.add_child(btn(Cloud.pretty(was), func() -> void:
				_cloud_typed = was
				show.call(), 1, 18))

## The same on the title page, where a game that was just put on the home screen has no kampung yet (HomeNote).
func ask_code() -> void:
	show_card(HomeNote.t("have"), "")
	var state := lbl("", F_S, JADE, true)
	var tall := not is_wide(_vp)   # (upright there is room for larger letters, and they come out smaller there)
	if tall:
		_card_pan.custom_minimum_size.x = minf(660.0, _vp.x - 32.0)
	_code_pad(_card_box, state, "", 72.0 if tall else 48.0)
	_card_box.add_child(state)

## Fetches a kampung from the cloud and starts again from it; `state` says how it goes.
func _cloud_fetch(code: String, state: Label) -> void:
	var c: Cloud = main.cloud
	if c.busy:
		return
	state.text = L.t("cloud_wait")
	c.pull(code)
	var r: Array = await c.loaded
	if r[0] and main.adopt_save(JSON.stringify(r[1])):
		return
	if is_instance_valid(state):
		state.text = L.t("save_failed" if r[0] else ("cloud_bad" if r[2] in ["no_such_code", "bad_code"] else "cloud_fail"))

# ---------- the player's kampungs ----------

## The player's kampungs: the one being played and those that wait (Shelf). From here one goes over to another,
## deletes one, or begins a new one, which keeps the present one.
func open_kampungs() -> void:
	_open("kampungs", L.t("kp_title"), "home")
	_kampungs_into(sheet_body, false)

## The same on the title page, for when no kampung is loaded but some wait.
func show_kampungs() -> void:
	_new_title()
	listing = true
	_pick_back = func() -> void:
		_kp_armed = ""
		show_title()
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.035, 0.03, 0.6)
	title.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_child(cc)
	var vs := root.get_viewport_rect().size
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER, R_PANEL + 2, GOLD.darkened(0.15), 4, 16))
	p.custom_minimum_size = Vector2(minf(560.0, vs.x - 32.0), 0)
	cc.add_child(p)
	var v := vbox(10)
	p.add_child(v)
	var head := hbox(GAP)
	v.add_child(head)
	head.add_child(icon("home", 30))
	head.add_child(lbl(L.t("kp_title"), 26, MAROON))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(0, clampf(92.0 * Shelf.count() + 150.0, 200.0, vs.y - 190.0))
	v.add_child(sc)
	var body := vbox(GAP)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body)
	_kampungs_into(body, true)
	var bb := ibtn("back", _pick_back, 1, L.t("back"), 24)
	bb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(bb)

func _kampungs_into(box: Container, on_title: bool) -> void:
	var redo := show_kampungs if on_title else open_kampungs
	box.add_child(lbl(L.t("kp_tip"), F_S, TEAK, true))
	if g.settled and SaveFile.slot == "":
		box.add_child(_kampung_row({"id": "now", "name": g.story.name, "site": Terrain.site_id, "day": g.day, "pop": g.pop, "time": 0.0, "bad": false}, redo))
	for e: Dictionary in Shelf.list():
		box.add_child(_kampung_row(e, redo))
	var full: bool = main._own() and Shelf.full()   # the present one could not be kept
	var nb := ibtn("plus", func() -> void:
		_kp_armed = ""
		if not on_title:
			close_sheet()
		show_sites(show_kampungs if on_title else _leave_title), 0, L.t("kp_new"), 26)
	nb.set_meta("kp", "new")
	nb.set_meta("danger", true)   # (not for the check that presses everything)
	nb.custom_minimum_size = Vector2(0, TOUCH + 8.0)
	nb.disabled = full
	box.add_child(nb)
	if full:
		box.add_child(lbl(L.t("kp_full", [Shelf.ROOM]), F_S, MAROON, true))

## One kampung in the list: what it is, and the buttons to go there and to delete it (asked twice).
func _kampung_row(e: Dictionary, redo: Callable) -> Control:
	var id := str(e["id"])
	var now := id == "now"
	var bad: bool = e["bad"]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(JADE, 0.13) if now else Color(TEAK, 0.07), 12, JADE if now else Color(TEAK, 0.35), 2, 8))
	p.set_meta("kp", "row:" + id)
	var col := vbox(6)
	p.add_child(col)
	var h := hbox(GAP)
	col.add_child(h)
	var pic := icon("warn" if bad else "home", 32)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v := vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var what := L.t("kp_bad")
	if bad:
		v.add_child(lbl(what, F_M, MAROON, true))
	else:
		what = Shelf.title(e)
		var facts := L.t("kp_line", [e["day"], e["pop"]])
		var tl := lbl(what, F_M + 2, INK)
		tl.clip_text = true
		v.add_child(tl)
		var where := hbox(6)
		v.add_child(where)
		var fp := Negeri.patch(str(Terrain.SITES[clampi(int(e["site"]), 0, Terrain.SITES.size() - 1)]["id"]), 13.0)
		if fp != null:   # the flag of the state it is in
			where.add_child(fp)
		where.add_child(lbl(facts if str(e["name"]) == "" else "%s · %s" % [Shelf.place(e), facts], F_S, TEAK, true))
		v.add_child(lbl(L.t("kp_now") if now else L.t("kp_last", [Shelf.date(e["time"])]), F_S, JADE if now else Color(TEAK, 0.8)))
	var armed := _kp_armed == id
	if not now and not bad and not armed:
		var ob := ibtn("play", func() -> void:
			_kp_armed = ""
			if not main.open_kampung(id):
				toast(L.t("kp_fail"), 1)
				redo.call(), 2, L.t("kp_open"), 24)
		ob.set_meta("kp", "open:" + id)
		ob.set_meta("danger", true)
		ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ob)
	var db := ibtn("demolish", func() -> void:
		if _kp_armed != id:   # asked first
			_kp_armed = id
			redo.call()
			return
		_kp_armed = ""
		if now:
			main.drop_current()
			return
		if main.drop_kampung(id):
			toast(L.t("kp_gone", [what]), 0)
			if not bad and str(e["code"]) != "":
				toast(L.t("cloud_left", [Cloud.pretty(e["code"])]), 0)
		redo.call(), 3 if armed else 1, L.t("kp_del_sure") if armed else "", 24)
	db.set_meta("kp", "del:" + id)
	db.set_meta("danger", true)
	db.tooltip_text = L.t("kp_del")
	db.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if armed:   # the question gets a line of its own, with a way out beside it
		var ask := hbox(GAP)
		col.add_child(ask)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.clip_text = true   # (never wider than the sheet)
		ask.add_child(db)
		var no := ibtn("back", func() -> void:
			_kp_armed = ""
			redo.call(), 1, "", 24)
		no.tooltip_text = L.t("back")
		no.set_meta("kp", "keep:" + id)
		ask.add_child(no)
	else:
		h.add_child(db)
	return p

## On the title page: says when the kampung on this device could not be read, and offers the one in the cloud.
func show_trouble() -> void:
	var c: Cloud = main.cloud
	if SaveFile.trouble == "backup":
		show_card(L.t("save_mended"), L.t("save_mended_text"))
	if g.settled or Game.SAVE_OFF:
		return
	var there: bool = c.available() and not c.old.is_empty()
	if SaveFile.trouble != "damaged" and not there:
		return
	show_card(L.t("save_lost") if SaveFile.trouble == "damaged" else L.t("cloud"), L.t("save_lost_text") if SaveFile.trouble == "damaged" else L.t("cloud_there"),
		L.t("cloud_code") + ": " + Cloud.pretty(c.old[0]) if there else "")
	if there:
		var state := lbl("", F_S, JADE, true)
		var b := ibtn("down", func() -> void: _cloud_fetch(c.old[0], state), 0, L.t("cloud_theirs"), 24)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_card_box.add_child(b)
		_card_box.add_child(state)

# ---------- popup cards ----------

## A small card in the middle of the screen: a title, a text and, below a line, more text in small print.
## Closed by its button or a tap beside it. Used for building descriptions; a later stage feeds it culture cards.
func show_card(title_text: String, body: String, extra: String = "") -> void:
	_card(title_text, body, extra, {})

func _card(head: String, body: String, extra: String, gains: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	root.move_child(dim, bubble_layer.get_index())
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			dim.queue_free())
	dim.tree_exiting.connect(func() -> void:   # closed (not: made anew when the screen turns): whoever asked hears of it
		if dim.has_meta("done"):
			(dim.get_meta("done") as Callable).call())
	card_page = []
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(PAPER, R_PANEL + 2, GOLD.darkened(0.15), 4, 16))
	p.custom_minimum_size = Vector2(minf(470.0, _vp.x - 32.0), 0)
	cc.add_child(p)
	var ov := vbox(10)   # the title and the cross stay; what is below them slides when it is taller than the screen
	p.add_child(ov)
	var hh := hbox(GAP)
	ov.add_child(hh)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 12
	ov.add_child(sc)
	var v := vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var more := Control.new()
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.draw.connect(func() -> void:
		_draw_fade(more, sc.position, sc.size, v.get_combined_minimum_size().y, float(sc.scroll_vertical)))
	p.add_child(more)
	_card_box = v
	_card_dim = dim
	_card_pan = p
	_card_sig = Vector3.ZERO
	var hl := lbl(head, 26, MAROON, true)
	hh.add_child(hl)
	if gains.is_empty():
		var xb := ibtn("close", dim.queue_free, 1)
		xb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		hh.add_child(xb)
	else:
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body != "":
		v.add_child(lbl(body, 19, INK, true))
	if extra != "":
		var ep := PanelContainer.new()
		ep.add_theme_stylebox_override("panel", sbox(PAPER2, R_CHIP, Color(0, 0, 0, 0), 0, 9))
		ep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ep.add_child(lbl(extra, 16, TEAK, true))
		v.add_child(ep)
	if not gains.is_empty():
		var fl := flow(8, 6)
		fl.alignment = FlowContainer.ALIGNMENT_CENTER
		v.add_child(fl)
		for k: String in gains:
			var n := int(gains[k])
			fl.add_child(chip(row(k, ("+%d" if n >= 0 else "%d") % n, "good" if n >= 0 else "bad"), 22))
		var ok := ibtn("check", dim.queue_free, 0, L.t("done"), 24)
		ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ok.custom_minimum_size = Vector2(160, TOUCH + 8.0)
		v.add_child(ok)

var _card_box: VBoxContainer   # the card shown last, for a button below its text
var _card_dim: Control
var _card_pan: PanelContainer
var _card_sig := Vector3.ZERO
var card_page: Array = []      # a page that is to be there again after the screen has turned (KisahUI.again)

func card_open() -> bool:
	return is_instance_valid(_card_dim) and not _card_dim.is_queued_for_deletion()

func close_card() -> void:
	if card_open():
		_card_dim.queue_free()

## A card is never taller than the screen: its head stays, the rest slides under it (as the sheets do).
func _fit_card() -> void:
	var sc := _card_box.get_parent() as ScrollContainer
	var ov := sc.get_parent() as VBoxContainer
	var need := _card_box.get_combined_minimum_size().y
	var ins := _insets(_vp)   # (it sits in the middle: as much kept free below as the notch takes above, and the other way)
	var room := _vp.y - 16.0 - 2.0 * maxf(ins.x, ins.y) - _card_pan.get_theme_stylebox("panel").get_minimum_size().y - (ov.get_child(0) as Control).get_combined_minimum_size().y - ov.get_theme_constant("separation")
	sc.custom_minimum_size.y = minf(need, maxf(80.0, floorf(room)))
	var sig := Vector3(sc.scroll_vertical, need, sc.size.y)
	if sig != _card_sig:
		_card_sig = sig
		_card_pan.get_child(1).queue_redraw()

func _popup(head: String, body: String, gains: Dictionary = {}) -> void:
	_card(head, body, "", gains)

func show_offline() -> void:
	book.welcome()

## A short run begins: what it asks, before its clock starts.
func show_brief() -> void:
	rui.show_brief()

# ---------- proving the row contract without the game's side ----------

const SAMPLE_TEXT := [
	["46/分", "3/4", "缺辣椒", "仓库满了", "72%", "12 秒", "+8", "没有工人", "38", "傍晚收工"],
	["46/min", "3/4", "No chilli", "Stores full", "72%", "12 s", "+8", "No workers", "38", "Evening off"],
	["46/min", "3/4", "Tiada cili", "Stor penuh", "72%", "12 s", "+8", "Tiada pekerja", "38", "Rehat petang"],
]

## Sample rows in the shape the game will return: every glyph name of the contract and every resource picture,
## every tone, short and longer texts in the language in use. `--ui=contract` shows them through the same
## functions the real panels use (chip, chips_live, rows_view).
func sample_rows(what: String) -> Array:
	var tones := ["", "good", "warn", "bad"]
	var txt: Array = SAMPLE_TEXT[L.lang]
	var out: Array = []
	match what:
		"status":
			out = [row("ok", L.t("st_work"), "good", "w_working"), row("sleep", L.t("st_asleep"), "", "w_asleep"), row("clock", L.t("st_far"), "warn", "far"),
				row("idle", L.t("st_no_worker"), "bad", "w_zero"), row("cili", L.t("st_no_input", [txt[2].get_slice(" ", 1) if " " in txt[2] else "辣椒"]), "bad", "w_input", ["cili"])]
		"info":
			var names: Array = Glyphs.NAMES.slice(0, 33)
			names.append_array(Thumbs.ICONS.slice(0, 12))
			for k in names.size():
				# a real tip, no tip, and a tip key that does not exist (nothing may show for the last two)
				out.append(row(names[k], txt[k % txt.size()], tones[k % 4], ["tip_out", "", "no_such_key"][k % 3]))
		"town":
			out = [row("smile", "72%", "good", "tip_pop"), row("food", "90%", "good", "tip_food"), row("home", "64%", "", "tip_beds"), row("health", "38%", "warn"),
				row("faith", "55%", ""), row("learn", "12%", "bad"), row("fun", "47%", "warn"), row("shield", "4/6", ""), row("harmony", "81%", "good"),
				row("food", L.t("n_days", ["3.2"]), "good", "tip_food"), row("c_melayu", "24"), row("c_cina", "12"), row("c_india", "9"), row("c_kadazan", "6"), row("c_iban", "5"),
				row("sad", txt[7], "bad", "w_zero"), row("moon", txt[9], "", "w_evening")]
	return out

## The 3D pictures: resources, people, heroes and a few buildings (`--ui=icons`).
func open_icons() -> void:
	_open("contract", "")
	var fl := flow(4, 4)
	sheet_body.add_child(fl)
	var keys: Array = Thumbs.ICONS.duplicate()
	keys.append_array(["pop", "troops"])
	for h: String in D.HERO_ORDER:
		keys.append("hero_" + h)
	for n: String in keys:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, 8, Color(TEAK, 0.4), 1, 0))
		var h := hbox(3)
		p.add_child(h)
		h.add_child(icon(n, 104))
		h.add_child(icon(n, 30))
		fl.add_child(p)

## Every glyph, on paper and on dark, large and at chip size (`--ui=glyphs`).
func open_glyphs() -> void:
	_open("contract", "")
	var fl := flow(4, 4)
	sheet_body.add_child(fl)
	for n: String in Glyphs.NAMES:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, 8, Color(0, 0, 0, 0), 0, 3))
		var h := hbox(3)
		p.add_child(h)
		h.add_child(icon(n, 56))
		h.add_child(icon(n, 26))
		var d := PanelContainer.new()
		d.add_theme_stylebox_override("panel", sbox(Color(INK, 0.9), 6, Color(0, 0, 0, 0), 0, 3))
		d.add_child(icon(n, 26, true))
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(d)
		fl.add_child(p)
	for n: String in Thumbs.ICONS:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER2, 8, Color(0, 0, 0, 0), 0, 3))
		var h := hbox(3)
		p.add_child(h)
		h.add_child(icon(n, 72))
		h.add_child(icon(n, 30))
		fl.add_child(p)

## Stands in for the game's three row functions, so that the real panels (a building, the village, the
## happiness chip in the top bar) can be seen fed by rows before the game provides them.
class Sample extends RefCounted:
	var ui: UI
	func info_rows(_b: Game.Bld) -> Array:
		var pm := L.t("per_min_s")
		return [UI.row("makanan", "31" + pm, "", "tip_out"), UI.row("cart", "24" + pm, "", "tip_arrive"), UI.row("box", "34/34", "warn", "tip_stock"),
			UI.row("clock", "12 s", "warn", "tip_walk"), UI.row("cili", "2/5", "bad", "tip_in"), UI.row("padi", "40/10", "", "tip_in"),
			UI.row("smile", "+4", "good"), UI.row("faith", "+2", "good"), UI.row("c_cina", "8")]
	func status_row(_b: Game.Bld) -> Dictionary:
		return UI.row("cili", L.t("st_no_input", [["辣椒", "chilli", "cili"][L.lang]]), "bad", "w_input", [["辣椒", "chilli", "cili"][L.lang]])
	func town_rows() -> Array:
		return ui.sample_rows("town")

func use_sample_rows() -> void:
	var sm := Sample.new()
	sm.ui = self
	src = sm
	_dirty = true

func open_contract() -> void:
	_open("contract", "status_row · info_rows · town_rows")
	sheet_body.add_child(chips_live(func() -> Array: return sample_rows("status")))
	sheet_body.add_child(chips_live(func() -> Array: return sample_rows("info")))
	sheet_body.add_child(rows_view(sample_rows("town"), _sheet_w() - 24.0))

# ---------- title ----------

func _new_title() -> void:
	if title != null and is_instance_valid(title):
		title.queue_free()
	picking = false
	cab_picking = false
	listing = false
	bubble("", null)
	title = Control.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(title)
	root.move_child(title, bubble_layer.get_index())
	hud.visible = false
	watch_box.visible = false

func _leave_title() -> void:
	if title != null:
		title.queue_free()
		title = null
	picking = false
	cab_picking = false
	listing = false
	hud.visible = not hidden
	watch_box.visible = hidden

func show_title() -> void:
	_new_title()
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.03, 0.34)
	title.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_child(cc)
	var v := vbox(14)
	v.custom_minimum_size = Vector2(minf(600.0, root.get_viewport_rect().size.x - 40), 0)
	cc.add_child(v)
	var t1 := lbl(L.t("title"), 84 if L.lang == 0 else 68, Color("ffe9a8"))
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_color_override("font_outline_color", Color("4a1810"))
	t1.add_theme_constant_override("outline_size", 18)
	t1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	t1.add_theme_constant_override("shadow_offset_y", 6)
	v.add_child(t1)
	var t2 := lbl(L.t("subtitle"), 24, CREAM, true)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	t2.add_theme_constant_override("outline_size", 8)
	v.add_child(t2)
	if not Prefs.seen_intro:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(Color(PAPER, 0.93), R_PANEL, TEAK, 3, 14))
		v.add_child(p)
		p.add_child(lbl("%s\n%s\n%s" % [L.t("intro1"), L.t("intro2"), L.t("intro3")], 19, INK, true))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	# two ways to play: the kampung that has no end, and the short runs against the sun
	var cozy := func() -> void:
		Prefs.seen_intro = true
		Prefs.save_all()
		if not g.settled:
			if Shelf.count() > 0 and not Game.SAVE_OFF and SaveFile.slot == "":
				show_kampungs()   # none is loaded, but some wait
			else:
				show_sites(show_title)
			return
		_leave_title()
		main.start_play()
	var race := func() -> void:
		Prefs.seen_intro = true
		Prefs.save_all()
		rui.show_picker(show_title)
	var narrow := root.get_viewport_rect().size.x < 620.0
	var modes: BoxContainer = vbox(10) if narrow else hbox(16)
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	modes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(modes)
	for e: Array in [["home", "mode_cozy", 0, cozy], ["clock", "mode_run", 2, race]]:
		var col := vbox(4)
		modes.add_child(col)
		var play := ibtn(e[0], e[3], e[2], L.t(e[1]), 34)
		play.add_theme_font_size_override("font_size", 30)
		play.custom_minimum_size = Vector2(264, 72)
		play.set_meta("mode", e[1])
		col.add_child(play)
		var cap := lbl(L.t(e[1] + "_text"), 16, CREAM, true)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.custom_minimum_size = Vector2(264, 0)
		cap.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
		cap.add_theme_constant_override("outline_size", 6)
		col.add_child(cap)
	# back from a short run: on to where the player asked to go
	var then := RunUI.after
	RunUI.after = ""
	if then == "picker":
		race.call_deferred()
	elif then == "play" and g.settled:
		cozy.call_deferred()
	# one button per language, so the English and Malay versions are one tap away
	var langs := hbox(GAP)
	langs.alignment = BoxContainer.ALIGNMENT_CENTER
	langs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for k in L.NAMES.size():
		var lg := btn(L.NAMES[k], func() -> void:
			L.lang = k
			Prefs.save_all()
			rebuild()
			show_title()
			show_trouble(), 0 if k == L.lang else 1, 19)
		lg.custom_minimum_size = Vector2(150 if k < 2 else 190, TOUCH + 4.0)
		langs.add_child(lg)
	v.add_child(langs)
	if HomeNote.page == "app" and not g.settled and Shelf.count() == 0 and main.cloud.available():   # a kampung played in the browser before
		var hb := ibtn("save", ask_code, 1, HomeNote.t("have"), 24)
		hb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hb.custom_minimum_size.y = TOUCH + 14.0
		hb.set_meta("does", "have")
		v.add_child(hb)
	news.at_title(v)

# ---------- choosing a place ----------

const MOD_ICON := {"balak": "kayu", "pemburu": "daging", "sawah": "padi", "jeti": "ikan", "trade": "emas", "lombong": "timah", "kebun": "rempah"}
var picking := false
var cab_picking := false   ## the cards of the short runs are up (RunUI.show_picker)
var listing := false       ## the list of kampungs is up on the title page (show_kampungs)
var _pick_wide := true
var _pick := 0
var _pick_back: Callable
var _cards: Array[PanelContainer] = []
var _site_map: SiteMap
var _hov := -1                         # the place the mouse is on, -1 none
var _shown := -1                       # the place whose card is up
var _card_tw: Tween

static var _site_pics := {}   # id -> WeakRef of its picture, while something shows it

## The painted picture of a place, or null when it has none yet. The files go into the game as they were painted
## (their importer is "keep"): an imported copy holds the same pixels at four times the size. A picture stays in
## memory only while it is shown somewhere, as a loaded one did.
static func site_picture(id: String) -> Texture2D:
	var held: WeakRef = _site_pics.get(id)
	var pic: Texture2D = held.get_ref() if held != null else null
	if pic == null:
		var path := "res://assets/sites/%s.webp" % id
		var img := Image.new()
		if FileAccess.file_exists(path) and img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			pic = ImageTexture.create_from_image(img)
			_site_pics[id] = weakref(pic)
	return pic

static func site_name() -> String:
	return L.t("s_" + str(Terrain.site()["id"]))

## The places as pins on a chart of Malaysia. Pointing at a pin pops out that place's card; pressing it chooses the
## place, whose card stays up while nothing else is pointed at. `back` runs when the player changes their mind.
func show_sites(back: Callable) -> void:
	_pick = Terrain.site_id
	_pick_back = back
	_draw_sites()

func _draw_sites() -> void:
	_new_title()
	picking = true
	var vs := root.get_viewport_rect().size
	_pick_wide = vs.x > vs.y
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.035, 0.03, 0.72)
	title.add_child(shade)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 16 + int({"left": _side.x, "right": _side.y}.get(side, 0.0)))
	var above := int(top.position.y) + 8   # below a notch
	pad.add_theme_constant_override("margin_top", above)
	var below := 16 + int(_insets(vs).y)   # above the phone's own bar
	pad.add_theme_constant_override("margin_bottom", below)
	title.add_child(pad)
	var v := vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(v)
	var hl := lbl(L.t("sites_title"), 36, Color("ffe9a8"))
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hl.add_theme_color_override("font_outline_color", Color("4a1810"))
	hl.add_theme_constant_override("outline_size", 12)
	v.add_child(hl)
	var n := Terrain.SITES.size()
	_pick = clampi(_pick, 0, n - 1)
	var ids: PackedStringArray = []
	var names: PackedStringArray = []
	for s: Dictionary in Terrain.SITES:
		ids.append(str(s["id"]))
		names.append(L.t("s_" + str(s["id"])))
	_site_map = SiteMap.new()
	_site_map.setup(ids, names, font)
	_site_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_site_map)
	_cards.clear()
	_shown = -1
	if _pick_wide:
		# the chart takes the screen; the cards wait in a layer over it and pop out beside their pins
		_site_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_site_map.custom_minimum_size = Vector2(0, 220)
		var layer := Control.new()
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.add_child(layer)
		for k in n:
			var c := _site_card(k, Vector2(roundf(clampf(vs.x * 0.28, 320.0, 380.0)), 0), false)
			c.visible = false
			# its lines are counted only once it has its width: it is then let shrink to fit them, and set down again
			c.minimum_size_changed.connect(c.reset_size)
			c.resized.connect(_place_card)
			layer.add_child(c)
			_cards.append(c)
		_site_map.laid_out.connect(_place_card)
		_site_map.item_rect_changed.connect(_place_card)
	else:
		# the chart across the top, as tall as leaves the card under it room for its picture
		var w := vs.x - 32.0
		var rest := vs.y - above - below - 56.0 - 60.0 - 36.0
		var map_h := roundf(clampf(rest - 560.0, w / SiteMap.ASPECT_MAX, w / SiteMap.ASPECT_MIN))
		_site_map.custom_minimum_size = Vector2(0, map_h)
		var slot := MarginContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = Vector2(0, clampf(rest - map_h, 300.0, 640.0))
		v.add_child(slot)
		for k in n:
			var c := _site_card(k, Vector2(w, 0), true)
			c.visible = false
			slot.add_child(c)
			_cards.append(c)
	var row := hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var bb := ibtn("back", func() -> void: _pick_back.call(), 1, L.t("back"), 26)
	bb.add_theme_font_size_override("font_size", 22)
	bb.custom_minimum_size = Vector2(170, 60)
	row.add_child(bb)
	var ok := ibtn("check", func() -> void:
		_leave_title()
		main.found(_pick)
		_dirty = true, 2, L.t("settle"), 28)
	ok.add_theme_font_size_override("font_size", 26)
	ok.custom_minimum_size = Vector2(300, 60)
	row.add_child(ok)
	_site_map.picked.connect(func(k: int) -> void:
		if k != _pick:
			_pick = k
			main.sfx.play("tap")
			_site_map.sel = k
			_mark_card()
		_show_card())
	_site_map.hovered.connect(func(k: int) -> void:
		_hov = k
		_show_card())
	# for looking at the screen without a mouse: --hover=<n> draws it as if place n were pointed at
	var hv := str(main.arg("hover"))
	_hov = clampi(int(hv), 0, n - 1) if hv.is_valid_int() else -1
	_site_map.sel = _pick
	_site_map.hov = _hov
	_mark_card()
	_show_card()

## A place's card: its picture, name, kind, a line about it and what it is good and bad at. `tall` puts the picture
## on top (under the chart on an upright screen), otherwise it is at the left (popping out beside a pin).
func _site_card(k: int, sz: Vector2, tall: bool) -> PanelContainer:
	var s: Dictionary = Terrain.SITES[k]
	var id := str(s["id"])
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: BoxContainer = vbox(8) if tall else hbox(10)
	p.add_child(box)
	var path := "res://assets/sites/%s.webp" % id
	var pic: Control
	if FileAccess.file_exists(path):
		var tr := TextureRect.new()
		# Only the card at the current pin is visible. Reuse its picture on subsequent hovers.
		tr.visibility_changed.connect(func() -> void:
			if tr.is_visible_in_tree() and tr.texture == null:
				tr.texture = site_picture(id))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.clip_contents = true
		pic = tr
	else:   # a place whose picture is not painted yet: plain paper
		var blank := Panel.new()
		blank.add_theme_stylebox_override("panel", sbox(PAPER2.darkened(0.06), R_CHIP, Color(TEAK, 0.35), 2, 0))
		pic = blank
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tall:
		pic.custom_minimum_size = Vector2(0, 120)
		pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		pic.custom_minimum_size = Vector2(roundf(sz.x * 0.36), 150)
	box.add_child(pic)
	var v := vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not tall:
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(v)
	var big := 3 if tall else -1   # the card beside a pin is a small one: it must not hide the next pin
	# under its name the state it lies in today, then what kind of place it is; that state's flag goes with them: large
	# at the right of both on the card under the chart, before them on the one beside a pin
	var head := vbox(3)
	var fp := Negeri.patch(id, 54.0 if tall else 42.0)
	if tall and fp != null:
		var hr := hbox(12)
		v.add_child(hr)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(head)
		hr.add_child(fp)
	else:
		v.add_child(head)
	head.add_child(lbl(L.t("s_" + id), 23 + big, MAROON, true))
	var st: Container
	if not tall and fp != null:   # beside the flag, the state over the kind of place
		var fr := hbox(9)
		head.add_child(fr)
		fr.add_child(fp)
		st = vbox(0)
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fr.add_child(st)
	else:
		st = flow(8, 0)
		head.add_child(st)
	if fp != null:
		st.add_child(lbl(Negeri.label(id), 16 + big, TEAK))
	st.add_child(lbl(L.t("s_%s_kind" % id), 16 + big, JADE))
	v.add_child(lbl(L.t("s_%s_text" % id), 17 + big, INK, true))
	var fl := HFlowContainer.new()
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_theme_constant_override("h_separation", 10)
	fl.add_theme_constant_override("v_separation", 0)
	v.add_child(fl)
	var mods: Dictionary = s["mods"]
	if mods.is_empty():
		fl.add_child(chip(row("star", L.t("mod_even"), "good"), 16 + big, true))
	for m: String in mods:
		fl.add_child(chip(row(MOD_ICON.get(m, "up"), "%+d%%" % int(round(float(mods[m]) * 100.0)), "good" if float(mods[m]) > 0.0 else "bad"), 16 + big, true))
	if float(s["tiger"]) > 0.7 and not D.PEACE_DEFAULT:
		fl.add_child(chip(row("warn", L.t("mod_tiger"), "bad"), 16 + big, true))
	return p

## The chosen place's card is framed in gold, one that is only pointed at in teak.
func _mark_card() -> void:
	for k in _cards.size():
		var on := k == _pick
		var sb := sbox(PAPER if on else PAPER2.lightened(0.25), R_PANEL, GOLD if on else TEAK, 5 if on else 3, 8)
		if _pick_wide:   # it lies over the chart
			sb.shadow_color = Color(0, 0, 0, 0.4)
			sb.shadow_size = 12
			sb.shadow_offset = Vector2(0, 4)
		_cards[k].add_theme_stylebox_override("panel", sb)

## Puts up the card of the place pointed at, or else of the chosen one, with a little pop when it changes.
func _show_card() -> void:
	if _cards.is_empty():
		return
	var k := _hov if _hov >= 0 and _hov < _cards.size() else clampi(_pick, 0, _cards.size() - 1)
	if k == _shown:
		_place_card()
		return
	_shown = k
	if _card_tw != null and _card_tw.is_valid():
		_card_tw.kill()
	for j in _cards.size():
		_cards[j].visible = j == k
		_cards[j].scale = Vector2.ONE
		_cards[j].modulate.a = 1.0
	var c := _cards[k]
	_place_card()
	c.modulate.a = 0.0
	_card_tw = c.create_tween().set_parallel()
	_card_tw.tween_property(c, "modulate:a", 1.0, 0.12)
	if _pick_wide:
		c.scale = Vector2(0.86, 0.86)
		_card_tw.tween_property(c, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## On a wide screen the card stands beside its pin and the pin's name: on the side of the open sea when it can,
## slid along to where it covers no other pin, clear of the title and the buttons, and never on its own pin.
func _place_card() -> void:
	if not picking or not _pick_wide or _shown < 0 or _shown >= _cards.size() or _site_map == null or not is_instance_valid(_site_map):
		return
	var c := _cards[_shown]
	var sz := c.size
	var org := (c.get_parent() as Control).global_position
	var vs := root.get_viewport_rect().size
	var room := Rect2(8.0 + _side.x, _site_map.global_position.y, vs.x - 16.0 - _side.x - _side.y, _site_map.size.y)   # between the title and the buttons
	var me := _site_map.pin_rect(_shown)
	var gap := 10.0
	var lap := 8.0   # however far it slides, this much of it stays level with the pin
	var east := _site_map.sea_east(_shown)
	var best := me.end + Vector2(gap, gap)
	var best_bad := INF
	for side in 4:   # towards the sea, away from it, above, below
		for step in 9:
			var t := step / 8.0
			var at := Vector2.ZERO
			if side < 2:
				at.x = me.end.x + gap if (side == 0) == east else me.position.x - gap - sz.x
				at.y = lerpf(me.position.y + lap - sz.y, me.end.y - lap, t)
			else:
				at.x = lerpf(me.position.x + lap - sz.x, me.end.x - lap, t)
				at.y = me.position.y - gap - sz.y if side == 2 else me.end.y + gap
			var to := at.clamp(room.position, (room.end - sz).max(room.position))
			var r := Rect2(to, sz)
			var bad := side * 4.0 + absf(t - 0.5) * 6.0 + at.distance_to(to) * 0.05
			if r.intersects(me.grow(2.0)):
				bad += 1000.0
			for j in _cards.size():
				if j == _shown:
					continue
				if r.intersects(_site_map.pin_body(j)):
					bad += 30.0
				if r.intersects(_site_map.pin_label(j)):
					bad += 15.0
			if bad < best_bad:
				best_bad = bad
				best = to
	c.position = (best - org).round()
	# it grows out of the pin
	c.pivot_offset = (_site_map.pin_at(_shown) - best).clamp(Vector2.ZERO, sz)

# ---------- placing and moving ----------

func _make_ghost(id: String, lvl: int, variant: int, turn := 0) -> void:
	_free_ghost()
	var own := D.size(id)
	var sz := Game.size_of(id, turn)
	ghost = Node3D.new()
	ghost_pivot = Node3D.new()
	ghost_pivot.position = Vector3(sz.x * 0.5, 0, sz.y * 0.5)
	ghost.add_child(ghost_pivot)
	ghost_pivot.rotation.y = turn * PI * 0.5
	ghost_mesh = MeshInstance3D.new()
	if D.GRAVES.has(id):   # a burial ground is shown as it will be drawn for this turn (Pusara)
		variant = Pusara.variant(id, turn)
	ghost_mesh.mesh = Models.mesh(id, lvl, variant)
	ghost_mesh.position = Vector3(-own.x * 0.5, 0, -own.y * 0.5)
	ghost_pivot.add_child(ghost_mesh)
	ghost_tile = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sz.x, sz.y)
	ghost_tile.mesh = pm
	ghost_tile.position = Vector3(sz.x * 0.5, 0.0, sz.y * 0.5)
	# It lies on the ground: people, plants and the building itself stand before it. So that it is found at once all the same, it has an
	# edge, and that is seen through what stands there as well while it may not be built (_update_ghost).
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_tile.material_override = sm
	ghost_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(ghost_tile)
	ghost_edge = MeshInstance3D.new()
	ghost_edge.mesh = _frame(Vector2(sz))
	ghost_edge.position = ghost_tile.position + Vector3(0, 0.006, 0)
	ghost_edge.material_override = sm.duplicate()
	ghost_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.add_child(ghost_edge)
	BuildCard.ring(ghost, id, lvl, ghost_pivot.position)
	g.add_child(ghost)

## The edge of a plot, flat on the ground, its middle at the origin.
static func _frame(sz: Vector2, wide := 0.07) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := c * sz * 0.5
		v.append(Vector3(p.x, 0, p.y))
		v.append(Vector3(p.x - c.x * wide, 0, p.y - c.y * wide))
	for k in 4:
		var a := k * 2
		var b := (a + 2) % 8
		ix.append_array([a, b, a + 1, b, b + 1, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _free_ghost() -> void:
	g.terrain.show_hover(Vector2i(-1, -1))
	if ghost:
		ghost.queue_free()
		ghost = null
	if sight_ring:
		sight_ring.queue_free()
		sight_ring = null

## A gold ring on the ground round the sight of the place: a lodge may stand with its middle inside it.
func _show_sight_ring() -> void:
	var s := Tours.sight()
	if sight_ring != null or s == Vector2.INF:
		return
	var r := Tours.NEAR * Terrain.K
	var tm := TorusMesh.new()
	tm.inner_radius = r - 0.07
	tm.outer_radius = r + 0.07
	tm.rings = 96
	tm.ring_segments = 4
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.no_depth_test = true
	sm.albedo_color = Color(1.0, 0.82, 0.3, 0.75)
	sight_ring = MeshInstance3D.new()
	sight_ring.mesh = tm
	sight_ring.material_override = sm
	sight_ring.scale = Vector3(1, 0.05, 1)
	sight_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight_ring.position = Vector3(s.x, 0.12, s.y)
	g.add_child(sight_ring)

func _nearest_ok(id: String, i0: int, j0: int, ignore: Game.Bld, turn := 0) -> Vector2i:
	var best := Vector2i(i0, j0)
	var bd := 99999
	for j in Terrain.N:
		for i in Terrain.N:
			var d := (i - i0) * (i - i0) + (j - j0) * (j - j0)
			if d < bd and g.can_place(id, i, j, ignore, turn) == "":
				bd = d
				best = Vector2i(i, j)
	return best

func start_place(id: String) -> void:
	close_sheet()
	var c := rig.ground_at(_vp * Vector2(0.5, 0.42))
	var sz := D.size(id)
	var t := _nearest_ok(id, int(round(c.x - sz.x * 0.5)), int(round(c.z - sz.y * 0.5)), null)
	placing = {"id": id, "i": t.x, "j": t.y, "move": null, "turn": 0, "look": -1}
	if D.is_decor(id):
		placing["look"] = int(last_look.get(id, maxi(Piala.looks(id), 1) - 1 if Piala.is_trophy(id) else 0))
	_make_ghost(id, 1, placing["look"] if D.is_decor(id) else g.next_uid % 3)
	_begin_place()

func start_move(b: Game.Bld) -> void:
	close_sheet()
	placing = {"id": b.id, "i": b.i, "j": b.j, "move": b, "turn": b.turn, "look": b.variant}
	_make_ghost(b.id, b.lvl, b.variant, b.turn)
	b.node.visible = false
	_begin_place()

func _begin_place() -> void:
	bar.visible = false
	place_bar.visible = true
	var lv := 1 if placing["move"] == null else (placing["move"] as Game.Bld).lvl
	place_pic.texture = thumbs.get_now("%s%d" % [placing["id"], lv])
	turn_btn.visible = Game.can_turn(placing["id"]) and not D.tool(placing["id"])
	place_no.text = L.t("cancel")
	lay.begin()
	place_line.visible = not lay.on
	place_row.visible = not lay.on
	place_row.custom_minimum_size.x = 0.0 if _wide else minf(_vp.x - 40.0, 680.0)
	_place_words()
	_fill_looks()
	if D.B[placing["id"]].get("sight", false):
		_show_sight_ring()
	_update_ghost()
	if lay.on and not lay.tool and not rig._has_goal and not lay.path(rig.ground_at(lay.land().get_center())).is_empty():
		return   # (a road can be laid where the player is looking: the view stays)
	rig.focus(Vector3(placing["i"] + 1.0, 0, placing["j"] + 1.0) + CamRig.out(Vector3(0, 0, 1)))   # (a little above the middle)

## What the green button says, and the price under it.
func _place_words() -> void:
	var fresh: bool = placing["move"] == null
	place_go.text = L.t("build_here" if fresh else "move_here")
	for c in place_price.get_children():
		place_price.remove_child(c)
		c.queue_free()
	place_price.visible = fresh
	if fresh:
		place_price.add_child(cost_row(g.price(placing["id"]), true, 18 if _wide else 23, true, 22 if _wide else 28))
	var w := maxf(text_w(place_go.text, 21 if _wide else 29), place_price.get_combined_minimum_size().x) + 34.0
	place_ok.custom_minimum_size = Vector2(maxf(w, 130.0), 58 if _wide else 82)
	place_hint.custom_minimum_size.x = clampf(_vp.x * 0.16, 120.0, 210.0) if _wide else 0.0   # (more if the row has it to spare)

## The looks of a decoration as a row of small pictures; the chosen one is ringed.
func _fill_looks() -> void:
	for c in place_opts.get_children():
		place_opts.remove_child(c)
		c.queue_free()
	var id: String = placing["id"]
	var n := int(DecorList.CATALOGUE[id]["variants"]) if D.is_decor(id) else 1
	if Piala.is_trophy(id):
		n = mini(n, Piala.looks(id))   # the looks its medal has opened
	place_opts.visible = n > 1 and placing["move"] == null
	if not place_opts.visible:
		return
	var h := hbox(6)
	place_opts.add_child(h)
	for k in n:
		var on: bool = k == int(placing["look"])
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sbox(PAPER if on else PAPER2, R_CHIP, MAROON if on else Color(TEAK, 0.35), 3 if on else 1, 1))
		p.add_child(icon("%s~%d" % [id, k], 54))
		h.add_child(p)
		if on:
			place_pic.texture = thumbs.get_now("%s~%d" % [id, k])
		tappable(p, func() -> void:
			placing["look"] = k
			last_look[id] = k
			_make_ghost(id, 1, k, placing["turn"])
			_fill_looks()
			_update_ghost(), true)
	var w := n * 64.0
	place_opts.custom_minimum_size = Vector2(minf(w, _vp.x - 40.0), 60)

func turn_ghost() -> void:
	if placing.is_empty():
		return
	var id: String = placing["id"]
	var mv: Game.Bld = placing["move"]
	placing["turn"] = (int(placing["turn"]) + 1) % 4
	var sz := Game.size_of(id, placing["turn"])
	placing["i"] = clampi(placing["i"], 0, Terrain.N - sz.x)
	placing["j"] = clampi(placing["j"], 0, Terrain.N - sz.y)
	_make_ghost(id, 1 if mv == null else mv.lvl, (placing["look"] if D.is_decor(id) else g.next_uid % 3) if mv == null else mv.variant, placing["turn"])
	_update_ghost()

func _update_ghost() -> void:
	var id: String = placing["id"]
	var i: int = placing["i"]
	var j: int = placing["j"]
	ghost.position = Vector3(i, 0.06, j)
	if lay.on:   # nothing is held over the land: what is touched is marked or laid at once
		ghost.visible = false
		lay.refresh()
		about.follow()
		return
	var why := g.can_place(id, i, j, placing["move"], placing["turn"])
	if D.joins(id):   # the piece already takes the shape it will have there
		ghost_mesh.mesh = Models.mesh(id, 1, DecorList.pack(placing["look"], g.join_mask(id, i, j)))
	var sm: StandardMaterial3D = ghost_tile.material_override
	sm.albedo_color = Color(0.3, 0.95, 0.42, 0.55) if why == "" else Color(1.0, 0.25, 0.2, 0.55)
	var em: StandardMaterial3D = ghost_edge.material_override
	em.albedo_color = Color(0.72, 1.0, 0.68, 0.95) if why == "" else Color(1.0, 0.42, 0.34, 0.95)
	em.no_depth_test = why != ""
	if D.B[id].get("water", false):
		var sz := D.size(id)
		var dir := g.terrain.near_water(i, j, sz.x, sz.y)
		ghost_pivot.rotation.y = atan2(float(dir.x), float(dir.y)) if dir != Vector2i.ZERO else 0.0
		ghost_pivot.scale.x = -1.0 if Game.mirrored(id, dir) else 1.0
	place_ok.disabled = why != ""
	# the trees that must go first are picked out, so that it is seen what is in the way
	g.terrain.show_in_way(g.in_way(id, i, j, placing["turn"]) if why == "need_clear" else [], Color(1.0, 0.3, 0.25))
	place_lbl.text = L.t("b_" + id)
	place_hint.text = L.t("place_hint") if why == "" else L.t(why)
	place_hint.add_theme_color_override("font_color", INK if why == "" else RED)
	place_ok.modulate = Color(1, 1, 1, 0.5) if why != "" else Color.WHITE
	place_go.add_theme_color_override("font_color", CREAM if why == "" else INK)   # (still to be read while it waits)
	about.follow()

func place_tap(sp: Vector2) -> void:
	if lay.on:
		lay.tap(sp)
		return
	var p := rig.ground_at(sp)
	var sz := Game.size_of(placing["id"], placing["turn"])
	placing["i"] = clampi(int(round(p.x - sz.x * 0.5)), 0, Terrain.N - sz.x)
	placing["j"] = clampi(int(round(p.z - sz.y * 0.5)), 0, Terrain.N - sz.y)
	_update_ghost()

func confirm_place() -> void:
	if placing.is_empty():
		return
	var id: String = placing["id"]
	var mv: Game.Bld = placing["move"]
	if lay.on:   # (the tools' way: a tap on that tile)
		lay.at(Vector2i(placing["i"], placing["j"]))
		return
	if mv != null:
		if g.move(mv, placing["i"], placing["j"], placing["turn"]):
			main.feel.placed(mv)
			cancel_place()
		return
	if g.can_place(id, placing["i"], placing["j"], null, placing["turn"]) != "":
		return
	var why := g.can_build(id)
	if why != "":
		toast(why, 1)
		cancel_place()
		return
	var b := g.place(id, placing["i"], placing["j"], false, placing["look"], placing["turn"])
	main.feel.placed(b)   # (when the villagers have finished it: Feel.finished)
	# decorations can be put down one after another
	if D.B[id]["cat"] == "decor" and g.can_build(id) == "":
		place_no.text = L.t("done")   # (what stands is not taken away again)
		_place_words()
		var t := _nearest_ok(id, b.i + b.w(), b.j, null, placing["turn"])
		placing["i"] = t.x
		placing["j"] = t.y
		_update_ghost()
	else:
		cancel_place()

# ---------- a finger on the land while something is in hand: Laying ----------

func _unhandled_input(ev: InputEvent) -> void:
	if lay != null and lay.input(ev):
		get_viewport().set_input_as_handled()

func cancel_place() -> void:
	if placing.is_empty():
		return
	var mv: Game.Bld = placing["move"]
	if mv != null and mv.node:
		mv.node.visible = true
	lay.end()
	placing = {}
	_free_ghost()
	place_bar.visible = false
	bar.visible = not sheet.visible

## Screenshots: shows the tip of the first chip of the open panel, as a tap on it would.
func demo_tip() -> void:
	for c in sheet_body.get_children():
		if c is HFlowContainer and c.get_child_count() > 1:
			var rows: Array = [status_for(sel)] if sel != null else []
			if sel != null:
				rows.append_array(rows_for(sel))
			for k in mini(rows.size(), c.get_child_count()):
				var tip := tip_text(rows[k])
				if tip != "" and k > 0:
					_bubble_pending = [tip, c.get_child(k), 3]
					return
			return

var _bubble_pending: Array = []

# ---------- an automated run through the interface ----------

func _press(c: Control) -> void:
	if c is Button:
		if not (c as Button).disabled:
			(c as Button).pressed.emit()
		return
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = c.size * 0.5
		ev.global_position = c.global_position + c.size * 0.5
		c.gui_input.emit(ev)

## Presses everything under `at` that can be pressed, the way a finger would (buttons, chips, cards), except
## what destroys things. Returns how many were pressed.
func _press_all(at: Node) -> int:
	var list: Array = []
	var walk: Array = [at]
	while not walk.is_empty():
		var c: Node = walk.pop_back()
		for ch in c.get_children():
			walk.append(ch)
		if c is Control and (c is Button or c.has_meta("tap")) and not c.has_meta("danger"):
			list.append(c)
	var n := 0
	var was := root
	for c: Control in list:
		if root != was or not is_instance_valid(c) or not c.is_inside_tree():
			break
		_press(c)
		n += 1
		if not placing.is_empty():
			cancel_place()
		_refresh()
	return n

## `--ui=smoke`: opens every panel for every kind of building and presses every control in it, then pulls a
## road down and starts over. A script error anywhere shows in the log; the count is printed at the end.
func smoke() -> String:
	var keep := [Prefs.sound, Prefs.music, Prefs.low, L.lang]
	var calm := g.peace
	var n := 0
	var seen := {}
	for b in g.blds.duplicate():
		if seen.has(b.id) or not g.blds.has(b):
			continue
		seen[b.id] = true
		open_info(b)
		_refresh()
		_info_card(b)
		n += _press_all(sheet)
	for cat: String in D.CATS:
		build_cat = cat
		open_build()
		_refresh()
		n += _press_all(sheet)
	for grp: String in D.DECOR_GROUPS:   # every decoration in every look, turned about; its story
		build_cat = "decor"
		build_grp = grp
		open_build()
		n += _press_all(sheet)
	for id: String in D.ORDER:
		if D.is_decor(id):
			start_place(id)
			_refresh()
			for k in place_opts.find_children("*", "PanelContainer", true, false).size():
				_press(place_opts.find_children("*", "PanelContainer", true, false)[k])
				n += 1
			for k in 4:
				if turn_btn.visible:
					_press(turn_btn)
			_press(place_ok)
			cancel_place()
			var b := g.find(id)
			if b != null:
				open_info(b)
				_refresh()
				n += _press_all(sheet)
	for k in 3:
		g.orders.ask()
	for f: Callable in [open_orders, fui.open_feast, fui.open_year, open_heroes, open_trade, open_town, open_contract, open_glyphs, open_icons, open_settings]:   # fest
		f.call()
		_refresh()
		n += _press_all(sheet)
	open_stores()
	_refresh()
	n += _press_all(pop_layer)
	close_pop()
	g.quest_ok = g.quest < g.tasks().size()
	_quest_key = ""
	_refresh()
	n += _press_all(quest_box)
	n += _press_all(top)
	if pill2 != null:
		n += _press_all(pill2)
	n += _press_all(btn_box)
	_press(eye_btn)
	set_speed(1)
	for k in 3:   # all three languages, back to the first
		open_settings()
		for c in sheet_body.get_children():
			if c is GridContainer:
				_press(c.get_child(2))
				n += 1
				break
	var idle := g.free_pop
	g.free_pop = 0
	for b in g.blds:
		if b.slots > 0 and b.workers < b.slots:
			open_info(b)
			_refresh()
			n += _press_all(sheet_body)
			break
	g.free_pop = idle
	start_place("rumah")
	_press(place_ok)
	cancel_place()
	var road := g.find("jalan")
	if road != null:
		open_info(road)
		for k in 2:
			var walk: Array = [sheet_body]
			while not walk.is_empty():
				var c: Node = walk.pop_back()
				for ch in c.get_children():
					walk.append(ch)
				if c.has_meta("danger") and is_instance_valid(c):
					_press(c)
					n += 1
					break
	toast("a", 0); toast("b", 1); toast("★ c", 2); toast("d", 0)
	Prefs.sound = keep[0]; Prefs.music = keep[1]; Prefs.low = keep[2]; L.lang = keep[3]   # the settings as they were
	Prefs.save_all()
	main.apply_quality()
	main.sfx.apply()
	g.set_peace(calm)
	open_kampungs()   # a new kampung: on to the choice of places
	for c in sheet_body.get_children():
		if c.has_meta("kp") and c.get_meta("kp") == "new":
			_press(c)
			break
	return "pressed %d controls, picking a place: %s, road gone: %s" % [n, str(picking), str(road != null and not g.blds.has(road))]

## The album has a new picture: a dot at the book, and nothing else.
func album_new() -> void:
	book.refresh()
