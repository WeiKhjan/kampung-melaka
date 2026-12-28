extends SceneTree
## The browser has no font to fall back on: a character that is not in the interface font would show as an empty
## box there. This checks that every character in the texts of the game's scripts (what stands between quote
## marks; comments are not looked at) is in the font (tools/make_font.py adds new ones), and that every place has
## its painted picture.
## Run from the repository root with godot --headless --path game --script ../tools/test_font.gd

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
		for line in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
			var quote := 0   # the quote mark of the text we are inside, 0 outside
			var k := 0
			while k < line.length():
				var c := line.unicode_at(k)
				if quote == 0 and c == 35:   # '#': the rest is a comment, which nobody sees in the game
					break
				if quote != 0 and c == 92:   # a backslash: the next character is part of the text
					k += 1
				elif c == 34 or c == 39:
					quote = c if quote == 0 else (0 if quote == c else quote)
				elif quote != 0 and c > 32 and not seen.has(c):
					seen[c] = f
				k += 1
	var missing := ""
	for c: int in seen:
		if not font.has_char(c):
			missing += "%s (U+%04X, %s)  " % [String.chr(c), c, seen[c]]
	_check(files > 50 and seen.size() > 1500 and seen.has(0x6751), "the scripts were read (%d files, %d different characters)" % [files, seen.size()])
	_check(missing == "", "not in the font: %s- add them with python3 tools/make_font.py <LXGWWenKai-Regular.ttf>" % missing)
	for s: Dictionary in Terrain.SITES:
		var pic := UI.site_picture(str(s["id"]))
		_check(pic != null and pic.get_width() == 600 and pic.get_height() == 430, "the picture of %s (600 x 430)" % s["id"])
	print("%d characters in %d scripts, %d places" % [seen.size(), files, Terrain.SITES.size()])
	print("Font checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
