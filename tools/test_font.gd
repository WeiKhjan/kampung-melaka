extends SceneTree
## The interface font holds only the characters the game uses (tools/make_font.py trims it), and the browser has no
## other font to fall back on: a character that is not in it would show as an empty box there. This checks that
## every character written in the game's scripts is in the font, and that every place has its painted picture.
## Run from the repository root with godot --headless --path game --script ../tools/test_font.gd

## What the engine measures to align Chinese text to the pixel grid (HINTS in tools/make_font.py).
const HINTS := "他们你到和地对就席我时来能舰说这军同已愿既星是景民照现理用置要那配里雷露面顾个为人以大有主些因它想意生看着者自著过还进道田"

var failures := 0

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)

func _initialize() -> void:
	var font: FontFile = load("res://assets/fonts/ui.ttf")
	var seen := {}
	var files := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"):
			continue
		files += 1
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		for k in text.length():
			var c := text.unicode_at(k)
			if c > 32 and not seen.has(c):
				seen[c] = f
	var missing := ""
	for c: int in seen:
		if not font.has_char(c):
			missing += "%s (U+%04X, %s)  " % [String.chr(c), c, seen[c]]
	_check(files > 50 and seen.size() > 1500, "the scripts were read (%d files, %d different characters)" % [files, seen.size()])
	_check(missing == "", "not in the font: %s- add them with python3 tools/make_font.py <LXGWWenKai-Regular.ttf>" % missing)
	var hints := ""
	for c in HINTS:
		if not font.has_char(c.unicode_at(0)):
			hints += c
	_check(hints == "", "the font has lost characters that keep small Chinese text drawn as it was: %s" % hints)
	for s: Dictionary in Terrain.SITES:
		var pic := UI.site_picture(str(s["id"]))
		_check(pic != null and pic.get_width() == 600 and pic.get_height() == 430, "the picture of %s (600 x 430)" % s["id"])
	print("%d characters in %d scripts, %d places" % [seen.size(), files, Terrain.SITES.size()])
	print("Font checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
