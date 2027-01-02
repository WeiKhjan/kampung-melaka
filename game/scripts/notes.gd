class_name Notes
extends RefCounted
## The short messages at the top, one at a time: in the free space between the name card and the round buttons, so that
## nothing of the kampung is covered. The next slides in when the last has gone.
##   news(text, kind, where, live)   what happens in the kampung: waits its turn
##   answer(text, kind)              what the player's own press has to be told: comes at once, before all others
## kind: 0 a note, 1 a warning, 2 good news; with OWN added it is about the player's own people. Warnings, those and
## whatever begins with a star go first and are never dropped, then what one can go and see, then the chatter; what has
## waited too long of these two is left out.
## The list belongs to the UI and outlives every UI.rebuild(); make() gives it a new place to be drawn in.
## Time is real time: the game's speed, and whether it is paused, make no difference to how long one has to read.

const OWN := 8
const IN := 0.22             # seconds of sliding in...
const OUT := 0.2             # ...and out
const STALE := 20.0          # chatter older than this is no longer news
const LEAST := 1.8           # however many wait, each is seen this long
const AWAY := 6              # while the interface is hidden so many important ones are kept, the latest
const PAD := Vector2(8, 4)
const NARROW := 230.0        # with less room than this between the card and the buttons it goes below them

class Note:
	var text := ""
	var kind := 0
	var star := false
	var where := Callable()
	var live := false        # `where` may be asked whether the thing is still there
	var big := false         # never dropped
	var stays := false      # stands there for as long as the trouble it tells of lasts, and can be pressed again
	var asked := false       # the answer to a press
	var born := 0.0
	var heard := false       # its sound has been played
	var from := 0             # a long one is read page by page: what stands there now begins here in the text...
	var to := 0               # ...and ends here
	func rank() -> int:      # the higher goes first; among equals the older
		return 3 if asked else 2 if big else 1 if where.is_valid() else 0
	func over() -> bool:
		return stays and where.call() == Vector3.INF
	func more() -> bool:
		return to < text.length()

var ui: UI
var cur: Note                # the one that is showing
var waiting: Array[Note] = []
var pill: PanelContainer
var log: PackedStringArray = []   # (for the check: everything as it was shown)
var logging := false
var rung := 0
var quick := 1.0             # (for the check too: its clock runs faster)
var _t := 0.0                # how long the present page has been there
var _going := -1.0           # how long it has been leaving, -1 while it stays
var _last := ""
var _last_at := -1000.0
var _now := 0.0              # seconds, by the clock on the wall
var _ms := 0
var _slot := Rect2()
var _down := Vector2.INF

func _init(u: UI) -> void:
	ui = u
	_ms = Luck.ms()

# ---------- what is to be said ----------

func news(text: String, kind := 0, where := Callable(), live := false) -> void:
	var n := _note(text, kind, where)
	n.live = live and where.is_valid() and where.call() != Vector3.INF
	if cur != null and cur.text == n.text or n.text == _last and _now - _last_at < STALE:
		return   # it stands there, or has just been said
	for o in waiting:
		if o.text == n.text:
			o.born = n.born
			o.where = n.where
			o.big = o.big or n.big
			return
	waiting.append(n)

func answer(text: String, kind := 0, where := Callable()) -> void:
	var n := _note(text, kind, where)
	n.asked = true
	n.big = false
	for k in range(waiting.size() - 1, -1, -1):
		if waiting[k].text == n.text or waiting[k].asked:
			waiting.remove_at(k)   # (only the last press wants its answer)
	if not ui.hud.is_visible_in_tree():
		waiting.append(n)
		return
	if cur != null and cur.text != n.text and not cur.asked and _going < 0.0 and (cur.more() or _t < maxf(LEAST, _time() * 0.6)):
		waiting.push_front(cur)   # it had hardly been read: that page again, afterwards
	var same := cur != null and cur.text == n.text and _going < 0.0
	_show(n)
	if same:   # pressed again: it stays where it is, and longer
		_t = IN
		_place()

## True when something still waits, or stands there.
func busy() -> bool:
	return cur != null or not waiting.is_empty()

func clear() -> void:
	waiting.clear()
	_drop()

func _note(text: String, kind: int, where: Callable) -> Note:
	var n := Note.new()
	n.star = text.begins_with("★ ")
	n.text = text.trim_prefix("★ ")
	n.big = n.star or kind >= OWN or kind == 1
	n.kind = clampi(kind % OWN, 0, 2)
	n.where = where
	n.stays = where.is_valid() and where == Callable(ui.g.agents, "foe_at")
	n.born = _now
	return n

# ---------- every frame ----------

func tick() -> void:
	var ms := Luck.ms()
	var dt := (ms - _ms) * 0.001 * quick
	_ms = ms
	_now += dt
	dt = minf(dt, 0.25)   # (after a hitch nobody has been reading)
	for k in range(waiting.size() - 1, -1, -1):
		var n := waiting[k]
		var age := _now - n.born
		if n.over() or not n.big and (age > STALE or (n.live and age > 1.0 and n.where.call() == Vector3.INF)):
			waiting.remove_at(k)
	if not ui.hud.is_visible_in_tree():   # nobody can read: it waits, but no long line of it
		var left := AWAY
		for k in range(waiting.size() - 1, -1, -1):
			left -= 1 if waiting[k].big else 0
			if left < 0 and waiting[k].big:
				waiting.remove_at(k)
		if cur != null and not cur.big and _now - cur.born > STALE + 8.0:
			_drop()
		return
	if cur != null and pill == null:
		_draw_page()
	if cur == null:
		if not waiting.is_empty() and not _behind():
			_show(_next())
		return
	if _going >= 0.0:
		_going += dt
		if _going >= OUT:
			if cur.more():
				cur.from = cur.to
				_turn()
				_place()
			else:
				_drop()
				if not waiting.is_empty() and not _behind():
					_show(_next())
			return
	elif cur.asked or not _behind():
		_t += dt
		if cur.stays:   # a raid, a tiger: until it is over, but for other news that will not wait
			if cur.over():
				_going = 0.0
			elif _t > IN + _time() and waiting.any(func(n: Note) -> bool: return n.rank() >= cur.rank()):
				waiting.append(cur)
				_going = 0.0
		elif _t > IN + _time():
			_going = 0.0
	_place()

## Something stands over the whole screen (a page of the story, a card, the loading screen): what is new waits behind it.
func _behind() -> bool:
	return Loading.up() or is_instance_valid(ui._card_dim) and not ui._card_dim.is_queued_for_deletion() or ui.rui != null and ui.rui.modal_open()

func _next() -> Note:
	var at := 0
	for k in waiting.size():
		if waiting[k].rank() > waiting[at].rank():
			at = k
	return waiting.pop_at(at)

## How long the present page is to be read; with others waiting, shorter.
func _time() -> float:
	var read := 0.0
	for k in range(cur.from, cur.to):
		read += 0.16 if cur.text.unicode_at(k) > 0x2e80 else 0.05
	var secs := clampf(1.5 + read, 2.6, 7.0)
	if cur.where.is_valid():
		secs = maxf(secs + 2.0, 6.5)
	var n := waiting.size() + (1 if cur.more() else 0)
	var least := maxf(LEAST, read * 0.7) + (0.8 if cur.where.is_valid() else 0.0)
	return maxf(least, secs / (1.0 + 0.35 * n))

func _show(n: Note) -> void:
	_forget()
	cur = n
	if n.kind > 0 and not n.heard:
		ui.main.sfx.play("warn" if n.kind == 1 else "good")
		rung += 1
	n.heard = true
	_turn()
	_place()

## The next page of it: nearly always there is only one.
func _turn() -> void:
	_forget()
	_t = 0.0
	_going = -1.0
	_draw_page()
	if logging:
		log.append(page())

func _drop() -> void:
	if cur != null:
		_last = cur.text
		_last_at = _now
	cur = null
	_forget()

func _forget() -> void:
	if pill != null and is_instance_valid(pill):
		pill.get_parent().remove_child(pill)
		pill.queue_free()
	pill = null

# ---------- where it stands ----------

## The interface was made anew (another language, the screen turned): what stood there stands there again.
func make() -> void:
	pill = null
	_down = Vector2.INF
	_slot = Rect2()

func layout() -> void:
	_slot = _room()
	if pill != null and (pill.size.x > _slot.size.x + 0.5 or pill.size.y > _slot.size.y + 0.5):
		_forget()   # the name card has grown: the same words, set anew
	tick()

## Between the name card and the buttons, from the edge of the safe area down to the figures.
func _room() -> Rect2:
	var top := ui.top.get_rect()
	var up := top.position.y - 6.0
	var low := (ui.pill2.position.y if ui.pill2 != null else ui._top_bottom + 6.0) - 3.0
	var r := Rect2(top.end.x + 8.0, up, ui.btn_box.position.x - top.end.x - 16.0, low - up)
	if r.size.x >= NARROW:
		return r
	# hardly any room there (a window nearly square): below all that stands at the top
	var w := minf(470.0, ui._vp.x - 16.0)
	r = Rect2((ui._vp.x - w) * 0.5, ui._top_bottom + 6.0, w, r.size.y)
	var walk: Walk = ui.main.walk
	var stand: Array[Control] = [ui.quest_box, ui.order_box, ui.me_box, ui.compass]
	if ui.fui != null: stand.append(ui.fui.box)
	if ui.kui != null: stand.append(ui.kui.chip)
	if walk != null and walk.mode == "walk": stand.append_array([walk.card, walk.err_box])
	stand.sort_custom(func(a: Control, b: Control) -> bool: return a.position.y < b.position.y)
	for c in stand:
		if c != null and c.is_visible_in_tree() and c.get_rect().intersects(r):
			r.position.y = c.get_rect().end.y + 6.0
	return r

func _place() -> void:
	if pill == null:
		return
	var on := smoothstep(0.0, 1.0, _t / IN) if _going < 0.0 else 1.0 - smoothstep(0.0, 1.0, _going / OUT)
	var s := pill.size
	pill.position = Vector2(_slot.position.x + (_slot.size.x - s.x) * 0.5, _slot.position.y + (_slot.size.y - s.y) * 0.5 - ((1.0 - on) * 10.0 if _slot.position.y < ui.top.position.y else 0.0))
	pill.modulate.a = on
	var n := mini(waiting.size() + (1 if cur.more() else 0), 3)
	if n != int(pill.get_meta("dots")):
		pill.set_meta("dots", n)
		pill.queue_redraw()

# ---------- how it looks ----------

## The words that stand there now; "…" where a sentence goes on on the next page.
func page() -> String:
	return _part(cur.text, cur.from, cur.to) if cur != null else ""

static func _part(text: String, from: int, to: int) -> String:
	var t := text.substr(from, to - from).strip_edges()
	return t if to >= text.length() or t.right(1) in ENDS or text[to - 1] == "\n" else t + "…"

const ENDS := [".", "!", "?", ":", ";", "。", "！", "？", "：", "；"]

## As much of the text as fits: in one or two lines, else in three of smaller letters, else page by page.
func _draw_page() -> void:
	if not _slot.has_area():
		_slot = _room()
	var go := cur.where.is_valid()
	var slim := _slot.size.x < 420.0   # (then one picture is enough: the target of what can be gone to)
	var ic := 24.0 if slim else 26.0
	var room := minf(_slot.size.x, 640.0) - (PAD.x + 6.0 + ic + (6.0 + ic if go and not slim else 0.0) + PAD.x + 6.0) - 2.0
	var src := _part(cur.text, cur.from, cur.text.length())
	var px := 0
	var rows := 2
	for e: Array in [[18, 2], [17, 2], [15, 3]] if cur.from == 0 else []:
		if e[1] * _line(e[0]) + (PAD.y - (1.0 if e[0] < 17 else 0.0)) * 2.0 <= _slot.size.y and _lines(src, e[0], room) <= e[1]:
			px = e[0]
			break
	cur.to = cur.text.length()
	if px == 0:   # two pages, or as few as can be; all of one size
		px = 17 if _lines(_part(cur.text, 0, cur.text.length()), 17, room) <= 4 else 15
		rows = 2 if px == 17 else 3
		cur.to = _cut(px, room, rows)
		src = page()
	var n := _lines(src, px, room)
	var w := room
	if n == 1:
		w = ui.text_w(src, px)
	else:   # as narrow as it can be in as many lines: the lines come out alike, and no word is left alone
		var a := room / n
		for word in src.split(" ", false):
			a = maxf(a, minf(room, ui.text_w(word, px)) if word.unicode_at(0) < 0x2e80 else 0.0)
		for k in 6:
			var mid := (a + w) * 0.5
			if _lines(src, px, mid) <= n:
				w = mid
			else:
				a = mid
	_build(src, px, ceilf(w) + 2.0, ic, go, slim)

func _line(px: int) -> float:
	return ui.font.get_height(px) - (2.0 if px < 17 else 0.0)

func _lines(text: String, px: int, w: float) -> int:
	var tp := TextParagraph.new()
	tp.width = w
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	tp.add_string(text, ui.font, px)
	return tp.get_line_count()

## Where the page ends that begins at cur.from: as many lines as there is room for, or sooner if a sentence ends there; about as much on each
## page, so that the last is not a single word.
func _cut(px: int, room: float, rows: int) -> int:
	var t := cur.text
	var a := cur.from + 1
	var b := t.length()
	while a < b:   # the longest that fits
		var mid := (a + b + 1) / 2
		if _lines(_part(t, cur.from, mid), px, room) <= rows:
			a = mid
		else:
			b = mid - 1
	if a == t.length():
		return a
	var need := maxi(2, ceili(_lines(_part(t, cur.from, t.length()), px, room) / float(rows)))   # pages, this one too
	for k in range(a, cur.from + (a - cur.from) / 3, -1):
		if (t[k - 1] in ENDS or t[k - 1] == "\n") and _lines(_part(t, k, t.length()), px, room) <= rows * (need - 1):
			return k
	a = mini(a, cur.from + ceili((t.length() - cur.from) * 1.12 / need))
	for k in range(a, cur.from + (a - cur.from) / 2, -1):
		if t[k - 1] == " " or t[k - 1] in ["，", "、", ","] or t.unicode_at(k - 1) > 0x2e80 and t.unicode_at(mini(k, t.length() - 1)) > 0x2e80 and not t[k] in ["，", "、", "。", "！", "？", "：", "」", "）"]:
			return k
	return a

func _build(text: String, px: int, w: float, ic: float, go: bool, slim: bool) -> void:
	var p := PanelContainer.new()
	var col: Color = [Color(UI.INK, 0.88), Color(Color("7d1f14"), 0.94), Color(UI.JADE.darkened(0.3), 0.94)][cur.kind]
	var sb := ui.sbox(col, UI.R_BTN, Color(1, 1, 1, 0.25), 1, 0)
	sb.content_margin_left = PAD.x
	sb.content_margin_right = PAD.x + 6.0
	sb.content_margin_top = PAD.y - (1.0 if px < 17 else 0.0)
	sb.content_margin_bottom = sb.content_margin_top
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(0, UI.TOUCH)
	p.set_meta("dots", 0)
	var h := ui.hbox(6)
	p.add_child(h)
	if not (go and slim):
		h.add_child(ui.icon("star" if cur.star else ["info", "warn", "ok"][cur.kind], int(ic), true))
	var l := ui.lbl(text, px, UI.CREAM, true)
	l.custom_minimum_size = Vector2(w, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_constant_override("line_spacing", -2 if px < 17 else 0)
	h.add_child(l)
	if go:
		h.add_child(ui.icon("target", int(ic), true))
		p.set_meta("tap", true)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(_touched)
	p.draw.connect(func() -> void:   # a dot for each that waits, three at most
		var n := int(p.get_meta("dots"))
		for k in n:
			p.draw_circle(Vector2(p.size.x - 7.0, p.size.y * 0.5 + (k - (n - 1) * 0.5) * 7.0), 2.0, Color(UI.CREAM, 0.6), true, -1.0, true))
	ui.toasts.add_child(p)
	p.reset_size()
	pill = p

## A tap goes to see, or has read it; a push upwards sends it away.
func _touched(ev: InputEvent) -> void:
	if cur == null or pill == null or _going >= 0.0:
		return
	if ev is InputEventMouseMotion and _down != Vector2.INF and _down.y - (ev as InputEventMouseMotion).global_position.y > 14.0:
		_down = Vector2.INF
		cur.to = cur.text.length()
		_going = 0.0
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at := (ev as InputEventMouseButton).global_position
		if ev.is_pressed():
			_down = at
			pill.self_modulate = Color(0.85, 0.85, 0.85)
			return
		pill.self_modulate = Color.WHITE
		if _down == Vector2.INF or _down.distance_to(at) > 16.0:
			return
		_down = Vector2.INF
		ui.main.sfx.play("tap")
		if not cur.stays:
			_going = 0.0
		if cur.where.is_valid():
			cur.to = cur.text.length()
			ui.go_see(cur.where.call(), 6.5, cur.where)
