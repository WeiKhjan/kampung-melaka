class_name QualityTurn
extends RefCounted
## From one picture quality to the other in the middle of the game. Fine and Saver are drawn by other small programs of the graphics
## driver. They were all made in the one picture that came after the click: it stood still for five to ten seconds without a word, the system
## took the window for dead, and a second click, kept until the end, turned the setting back again.
##
## So now the loading screen with the kite comes up at once, the programs are made behind it a few at a time (Warm.once), and it swallows
## what is clicked meanwhile. That is once for each quality while the game is open: going back is at once.
## It is the same when the game itself goes over to Saver (Main._speed_check).

static var _seen := {}        # the qualities that have been drawn since the game was opened
static var busy := false
static var turns := 0         # so many times the screen came up for it (checks)

static func seen(low: bool) -> void:
	_seen[low] = true

## False when it cannot be just now (another loading screen has not quite gone): then nothing is changed.
static func to(main: Node, low: bool) -> bool:
	if busy or Loading.up() or low == Prefs.low:
		return false
	busy = true
	Prefs.low = low
	Prefs.save_all()
	var tree := main.get_tree()
	if not _seen.has(low) and Loading.cover(tree, "quality", "%s: %s" % [L.t("quality"), L.t("low" if low else "high")]):
		turns += 1
		for k in 3:   # (it is put into the tree, and then it is on the glass)
			await tree.process_frame
		main.apply_quality()
		main.sky.apply(0.0)   # (whether lamps bloom is another program too, and the sky settles it picture by picture)
		if OS.has_feature("web"):   # (no thread, and no reading back in between: in one piece, but with the words up)
			await Warm.up(main, main.get_viewport().get_camera_3d(), main.terrain)
		else:
			await Warm.once(main, main.get_viewport().get_camera_3d(), main.terrain, true)
		Loading.done()
	else:
		main.apply_quality()
	busy = false
	return true
