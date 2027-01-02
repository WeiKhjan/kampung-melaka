class_name ActRow
extends Container
## What one can do here, as buttons under the right thumb (Walk._actions, Court.buttons). Nothing in it moves while a finger is on
## its way: every deed has a place, counted from the corner inwards, and keeps it for as long as it is offered.
##   * The corner belongs to one button for good: whose eyes one looks out of. The place beside it belongs to the other one that is
##     pressed again and again: Talk, and whatever ends or answers what one is doing. Where one of the two is not offered its
##     place stays free.
##   * All others come and go beside them. Whoever comes takes the place it had last, or the nearest that has been free for a while.
##   * What has only just come there, or means something else than a moment ago, does not take a press yet: a finger that was
##     on its way to the button before it must not set off the new one.

const W := 104.0
const H := 80.0
const GAP := 10.0
const MOST := 4              # side by side; the next ones go above them
const DEAF := 0.3            # seconds in which a new one does not take a press
const COOL := 1.5            # ...and in which the place of one that has gone is given to no other
const ONE := {"eyes_out": "eyes", "pole": "sail"}   # two faces of one button
const SECOND := ["greet", "stand", "stop", "done", "pull", "ashore", "rise"]   # never two of these at once, but for "pull" and "stand"

var columns := MOST
var _corner := Vector2.INF   # where the corner is, on the screen
var _at := {}                # deed -> the place it has or had last
var _by := {}                # deed -> its button
var _left := {}              # place -> when it became free
var _keys := {}              # deed -> [how it looks, what it is about]

func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()

static func _slot_name(what: String) -> String:
	return ONE.get(what, what)

## What is offered now: [name, how it looks (any other makes it anew), what it is about (any other, and it does not take a press for
## a moment), what makes its button]. The first is the one a key does.
func offer(l: Array) -> void:
	var now := Luck.ms()
	for k: String in _by.keys():
		if not is_instance_valid(_by[k]) or _by[k].get_parent() != self:
			_drop(k)
	var here := {}
	for e: Array in l:
		here[_slot_name(e[0])] = e
	for k: String in _by.keys():
		if not here.has(k):
			_left[_at[k]] = now
			_drop(k)
	for e: Array in l:
		var k := _slot_name(e[0])
		var key: Array = ["%s|%s" % [e[0], e[1]], str(e[2])]
		if _by.has(k) and _keys[k] == key:
			continue
		var born := now
		if _by.has(k):
			if _keys[k][1] == key[1]:
				born = int((_by[k] as Button).get_meta("born"))
			_drop(k)
		else:
			_at[k] = _place_for(k, now)
		var b: Button = (e[3] as Callable).call()
		b.custom_minimum_size = Vector2(W, H)
		b.set_meta("slot", _at[k])
		b.set_meta("deed", e[0])
		guard(b, born)
		add_child(b)
		_by[k] = b
		_keys[k] = key
		_fit(b)
	var order := 0
	for e: Array in l:   # (the first offered is the first child: what a key does)
		move_child(_by[_slot_name(e[0])], order)
		order += 1
	if _corner != Vector2.INF:
		seat(_corner)

## All of it against this corner, and at once: in no picture do the buttons stand anywhere else.
func seat(corner: Vector2) -> void:
	_corner = corner
	update_minimum_size()
	size = _get_minimum_size()
	position = corner - size
	_lay()

func _drop(k: String) -> void:
	var b: Variant = _by[k]
	_by.erase(k)
	_keys.erase(k)
	if is_instance_valid(b):   # (somebody else may have cleared the row)
		if b.get_parent() == self:
			remove_child(b)
		b.queue_free()

## All of them gone, and where they were forgotten: another walk begins.
func clear() -> void:
	for k: String in _by.keys():
		_drop(k)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_at.clear()
	_left.clear()

## What one is doing has changed: the next offers are laid out anew, in the places they had.
func turn() -> void:
	_left.clear()

func _place_for(k: String, now: int) -> int:
	if k == "eyes":
		return 0
	var taken := {0: true, 1: true}
	for o: String in _by:
		taken[_at[o]] = true
	if k in SECOND and not _by.keys().any(func(o: String) -> bool: return _at[o] == 1):
		return 1
	if _at.has(k) and not taken.has(_at[k]):
		return _at[k]
	var s := 2
	while taken.has(s) or (_left.has(s) and now - int(_left[s]) < COOL * 1000.0):
		s += 1
	return s

## A button that has come under the finger at this moment (ms) does not take a press yet. (For others, too: Meet.)
static func guard(b: Button, born: int) -> void:
	b.set_meta("born", born)
	b.button_down.connect(func() -> void:   # (the press is taken back at once: letting go of it does nothing)
		if young(b):
			b.disabled = true
			b.set_deferred("disabled", false))

## Too new to be meant.
static func young(b: Button) -> bool:
	return b.has_meta("born") and Luck.ms() - int(b.get_meta("born")) < DEAF * 1000.0

## Words that are too long for the place are smaller.
func _fit(b: Button) -> void:
	var px := b.get_theme_font_size("font_size")
	var f := b.get_theme_font("font")
	while px > 12 and f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > W - 16.0:
		px -= 1
	b.add_theme_font_size_override("font_size", px)
	b.clip_text = true

func _process(_dt: float) -> void:
	for b: Variant in _by.values():   # a new one comes up softly while it does not take a press yet
		if not is_instance_valid(b):   # (somebody else has cleared the row)
			continue
		var k := clampf((Luck.ms() - int(b.get_meta("born"))) / (DEAF * 1000.0), 0.0, 1.0)
		b.modulate.a = 0.35 + 0.65 * k

# ---------- where they stand ----------

func _slots() -> Dictionary:
	var out := {}
	var used := {}
	for c: Node in get_children():
		if c is Control and not c.is_queued_for_deletion() and c.has_meta("slot"):
			out[c] = int(c.get_meta("slot"))
			used[out[c]] = true
	var s := 0
	for c: Node in get_children():
		if c is Control and not c.is_queued_for_deletion() and not out.has(c):
			while used.has(s):
				s += 1
			out[c] = s
			used[s] = true
	return out

func _get_minimum_size() -> Vector2:
	var most := -1
	var wide := 0
	var all := _slots()
	for c: Control in all:
		most = maxi(most, all[c])
		wide = maxi(wide, all[c] % columns + 1)
	if most < 0:
		return Vector2.ZERO
	@warning_ignore("integer_division")
	var rows := most / columns + 1
	return Vector2(wide * (W + GAP) - GAP, rows * (H + GAP) - GAP)

func _lay() -> void:
	var all := _slots()
	for c: Control in all:
		var s: int = all[c]
		@warning_ignore("integer_division")
		var up := s / columns
		fit_child_in_rect(c, Rect2(size.x - (s % columns + 1) * (W + GAP) + GAP, size.y - (up + 1) * (H + GAP) + GAP, W, H))
