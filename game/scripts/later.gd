class_name Later
## The scripts of the game are read in PARTS, and this is what lets them be told apart. While scripts name each other in a
## circle the engine has to hold the parsed text of all of them at once, and a phone has no room for that (see boot.gd). So
## wherever a circle would close, one side does not name the other but asks for it here, at the moment it needs it:
##     Later.of("terrain").N      Later.of("court").new(self)
##
## Four rules keep the reading small. tools/test_start.gd measures it, and fails when they are forgotten:
##   1  The scripts of the drawing (models*, anims*, props, chars and what they stand on: data, mb, smoke, solid, pusara ...) do
##      not name one of the game itself (terrain, fx, festival, moving, sky ...).
##   2  Two scripts do not both declare each other as the kind of a member or a parameter: in Game, Agents, Festival and UI the
##      members that hold a helper have no kind ("var piles = ..."), the helper has ("var g: Game").
##   3  A class that a script elsewhere builds on ("class Day" in weddings.gd, "extends Weddings.Day"; or a whole script, "extends Court")
##      does not call its own file or a class of its own file by name: the engine (4.6) never lets go of what it read for that.
##      It asks here, or the small class moves out (court_book.gd). Nor does a script name one that is built on it.
##   4  Whatever is asked for here is named in the_rest.gd, which boot.gd reads behind the loading screen. What is missing there
##      would be read in the middle of the game, and the picture would stop.
## And two for what stays small: whoever names a class makes the engine read all of its file again, once for each part. So what many name stands
## in a small file, and the bulk of it in one that is asked for here (DecorList and ModelsDecor, Models and ModelsKampung).

## What boot.gd reads before main.tscn, in this order. More and smaller parts would need a little less room but more time: the
## engine reads what two parts share once for each (these: 432 MB at the most and 13 s, 439 MB with the loading screen; when "agents" named
## something of "ui" by a detour, and both were read in one go: 520 MB, and no faster).
const PARTS: Array[String] = ["models_kampung", "agents", "ui", "the_rest"]
## ...and before those on a phone, which reads on the thread that draws: the longest time that the picture stands still is a little more
## than half of what it would be, and all of it takes an eighth longer (3.7 s of 15.0 here, not 6.5 of 13.3). Elsewhere the picture moves meanwhile, and it would only cost.
const BEFORE: Array[String] = ["chars", "the_first"]
## How much of the reading is done after each, in hundredths, for the words on the screen.
const DONE := {"chars": 12, "the_first": 38, "models_kampung": 40, "agents": 56, "ui": 74, "the_rest": 94}

static var _got := {}
static var whole := false          # all of PARTS has been read (boot.gd)

static func of(id: String) -> Variant:
	if not _got.has(id):
		var path := "res://scripts/%s.gd" % id
		if whole and not ResourceLoader.has_cached(path):
			printerr("DIAG later: %s is read in the middle of the game" % id)
		_got[id] = load(path)
	return _got[id]
