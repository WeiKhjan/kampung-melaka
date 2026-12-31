class_name Later
## The scripts of the drawing (models*, anims*, props, chars and what they stand on: data, mb, smoke, solid, pusara ...) must not name
## one of the game itself (terrain, fx, festival, moving, sky ...). While one names the other in both directions the engine has to hold the
## parsed text of all of them at once, and a phone has no room for that (see boot.gd). What the drawing needs from the game it
## asks for here, at the moment it draws:   Later.of("terrain").N
## tools/test_start.gd measures how much the reading takes, and fails when the two are tied together again.

static var _got := {}

static func of(id: String) -> Variant:
	if not _got.has(id):
		_got[id] = load("res://scripts/%s.gd" % id)
	return _got[id]
