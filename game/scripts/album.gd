class_name Album
extends RefCounted
## The kampung's album: small photographs of its special moments, which the game takes by itself (AlbumWatch says of what
## and when, AlbumEye how). Game owns one (g.album). In the save there are only words: for each picture the name of its
## file, the day, the era, its line as a key and its words (so that it changes with the language), whether it is kept,
## and how big it is. The pictures themselves are small JPEG files beside the save, in a folder of the kampung's own:
##   user://album/<the kampung's kid>/<name>.jpg
## A fixed cap in number and in bytes: when it is reached the oldest picture that is not kept goes. A kampung that is
## deleted takes its folder along, one that is copied gets a copy (Main), one that waits on the shelf leaves its folder
## where it is. A file that is not there (a kampung fetched from the cloud onto another device) is an empty frame.
## Nothing here ever touches a file that is not a picture of an album: see _ok and files.
## Nothing here throws the kampung's dice, and a save without an album is as it always was.

const DIR := "user://album"
const MOST := 120                    # pictures...
const BYTES := 12 * 1024 * 1024      # ...and bytes of them
const MOST_WEB := 72                 # a browser reads all of user:// into memory at the start (IndexedDB): less there
const BYTES_WEB := 5 * 1024 * 1024

const FILE := 0      # what the entries of `pics` hold, in this order
const DAY := 1
const ERA := 2
const WHAT := 3      # the kind of moment (AlbumWatch)
const LINE := 4      # [key of the language table, word or number, ...] as in the chronicle (Story.word)
const KEPT := 5
const SIZE := 6

var g: Game
var pics: Array = []         # the oldest first
var had := {}                # moments that come only once, by a word of their own ("ship:ming", "storm")
var fresh := 0               # pictures the player has not looked at yet
var most := MOST_WEB if OS.has_feature("web") else MOST
var most_bytes := BYTES_WEB if OS.has_feature("web") else BYTES
var _gone: PackedStringArray = []   # files whose picture is out of the album: they go once the save no longer names them
var _saved := false

func _init(game: Game) -> void:
	g = game

func clear() -> void:
	pics = []
	had = {}
	fresh = 0
	_gone = []
	_saved = false

# ---------- in the save ----------

func empty() -> bool:
	return pics.is_empty() and had.is_empty()

func to_save() -> Dictionary:
	return {"pics": pics, "had": had.keys(), "fresh": fresh}

## The save as it is now lies on the disk (Game.save_game).
func saved() -> void:
	_saved = true

func load_from(d: Variant) -> void:
	clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var l: Variant = (d as Dictionary).get("pics")
	for e: Variant in (l if typeof(l) == TYPE_ARRAY else []):
		var ok := entry(e)
		if not ok.is_empty():
			pics.append(ok)
	var once: Variant = (d as Dictionary).get("had")
	for k: Variant in (once if typeof(once) == TYPE_ARRAY else []):
		had[str(k)] = true
	var n: Variant = (d as Dictionary).get("fresh", 0)
	fresh = clampi(int(n), 0, pics.size()) if typeof(n) in [TYPE_INT, TYPE_FLOAT] else 0

## A line of the save as a picture of the album, [] when it is none. (Saves travel: nothing in them is believed.)
static func entry(e: Variant) -> Array:
	if typeof(e) != TYPE_ARRAY or (e as Array).size() < 7:
		return []
	var l: Array = e
	if typeof(l[FILE]) != TYPE_STRING or not _ok(l[FILE]) or typeof(l[WHAT]) != TYPE_STRING or typeof(l[LINE]) != TYPE_ARRAY or (l[LINE] as Array).is_empty() or typeof(l[LINE][0]) != TYPE_STRING:
		return []
	for k: int in [DAY, ERA, KEPT, SIZE]:
		if not typeof(l[k]) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
			return []
	return [l[FILE], int(l[DAY]), int(l[ERA]), l[WHAT], l[LINE], 1 if l[KEPT] else 0, int(l[SIZE])]

# ---------- the words ----------

## The line under a picture, in the player's language.
func text(p: Array) -> String:
	var line: Array = p[LINE]
	if not L.T.has(line[0]):
		return ""
	var args: Array = []
	for k in range(1, line.size()):
		args.append(int(line[k]) if typeof(line[k]) in [TYPE_INT, TYPE_FLOAT] else g.story.word(line[k]))
	var s: String = (L.T[line[0]] as Array)[L.lang]
	if s.count("%s") + s.count("%d") != args.size():
		return s.replace("%s", "…").replace("%d", "…")
	return s % args

## "Day 13 · Sultanate".
func when(p: Array) -> String:
	return "%s · %s" % [L.t("day", [p[DAY]]), L.t("era%d" % clampi(p[ERA], 1, 5))]

# ---------- pictures come and go ----------

func bytes() -> int:
	var n := 0
	for p: Array in pics:
		n += int(p[SIZE])
	return n

## A new picture: written into the kampung's folder and put at the end of the album. False when there is no room (every
## picture is kept) or it could not be written: nothing has changed then.
func add(jpg: PackedByteArray, what: String, line: Array) -> bool:
	if jpg.is_empty() or folder() == "" or not _room(jpg.size()):
		return false
	var file := _name()
	var dir := folder()
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return false
	var f := FileAccess.open(dir.path_join(file), FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(jpg)
	var err := f.get_error()
	f.close()
	if err != OK:
		_remove(dir, file)
		return false
	pics.append([file, g.day, g.istana_lvl(), what, line, 0, jpg.size()])
	fresh = mini(fresh + 1, pics.size())
	return true

## Makes room for one more of so many bytes: the oldest that are not kept go.
func _room(size: int) -> bool:
	var n := pics.size() + 1
	var all := bytes() + size
	var out: Array[int] = []
	for k in pics.size():
		if n <= most and all <= most_bytes:
			break
		if not pics[k][KEPT]:
			out.append(k)
			n -= 1
			all -= int(pics[k][SIZE])
	if n > most or all > most_bytes:
		return false
	for q in range(out.size() - 1, -1, -1):
		_gone.append(pics[out[q]][FILE])
		pics.remove_at(out[q])
	return true

func keep(p: Array, yes: bool) -> void:
	p[KEPT] = 1 if yes else 0

func drop(p: Array) -> void:
	var k := pics.find(p)
	if k < 0:
		return
	_gone.append(p[FILE])
	pics.remove_at(k)
	fresh = mini(fresh, pics.size())

## Now and then (Main): the files of pictures that have left the album go, but only once a save without them is on the
## disk: stopped before that, the kampung comes back with its album whole.
func tidy() -> void:
	if not _saved:
		return
	_saved = false
	if _gone.is_empty() or Game.SAVE_OFF:
		return
	for f in _gone:
		_remove(folder(), f)
	_gone = []

## A name no other picture has, here or on another device that plays a copy of this kampung.
func _name() -> String:
	var n := int(Luck.date() * 10.0)
	while true:
		var f := "%x.jpg" % n
		if not FileAccess.file_exists(folder().path_join(f)) and not pics.any(func(p: Array) -> bool: return p[FILE] == f):
			return f
		n += 1
	return ""

## The picture itself; null when its file is not there or cannot be read.
func picture(p: Array) -> Image:
	return read(folder().path_join(p[FILE])) if folder() != "" else null

static func read(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 4 or b[0] != 0xFF or b[1] != 0xD8 or b[b.size() - 2] != 0xFF or b[b.size() - 1] != 0xD9:   # (cut short: do not trouble the reader with it)
		return null
	var im := Image.new()
	return im if im.load_jpg_from_buffer(b) == OK and not im.is_empty() else null

# ---------- the folders ----------

## Is this a name such as this script gives a picture? Only such files are ever written, read or deleted.
static func _ok(file: String) -> bool:
	return file.ends_with(".jpg") and _hex(file.trim_suffix(".jpg"))

static func _hex(s: String) -> bool:
	if s == "" or s.length() > 40:
		return false
	for c in s:
		if not c in "0123456789abcdef":
			return false
	return true

## The folder of a kampung's pictures; "" for a kid that is none (it comes from a save).
static func folder_of(kid: String) -> String:
	return DIR.path_join(kid) if _hex(kid) else ""

func folder() -> String:
	return folder_of(g.kid)

## The pictures that lie in a kampung's folder.
static func files(kid: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(folder_of(kid)) if folder_of(kid) != "" and DirAccess.dir_exists_absolute(folder_of(kid)) else null
	if dir != null:
		for f in dir.get_files():
			if _ok(f):
				out.append(f)
	return out

static func _remove(dir: String, file: String) -> void:
	if dir.begins_with(DIR + "/") and _ok(file) and FileAccess.file_exists(dir.path_join(file)):
		DirAccess.remove_absolute(dir.path_join(file))

## A kampung is no more: its pictures go, and its folder if nothing else is in it. Not while another copy of the same
## kampung is on this device (`still`: the one being played).
static func forget(kid: String, still := "") -> void:
	if folder_of(kid) == "" or kid == still:
		return
	for e: Dictionary in Shelf.list():
		if not e["bad"] and e["kid"] == kid:
			return
	for f in files(kid):
		_remove(folder_of(kid), f)
	DirAccess.remove_absolute(folder_of(kid))   # (does nothing while there is still something in it)

## A copy of a kampung gets a copy of its pictures.
static func copy(from: String, to: String) -> void:
	if folder_of(from) == "" or folder_of(to) == "" or from == to or files(from).is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder_of(to))
	for f in files(from):
		DirAccess.copy_absolute(folder_of(from).path_join(f), folder_of(to).path_join(f))

## After a kampung is read: pictures in its folder that its album does not know (taken just before the game was stopped)
## go, and so do the folders of kampungs that are not on this device any more. Not when a backup had to be read, nor
## while something on the shelf cannot be read: they may be its.
func sweep() -> void:
	if Game.SAVE_OFF or SaveFile.slot != "" or SaveFile.trouble != "" or not DirAccess.dir_exists_absolute(DIR):
		return
	var others := {}
	for e: Dictionary in Shelf.list():
		if e["bad"]:
			return
		others[e["kid"]] = true
	for kid in DirAccess.get_directories_at(DIR):
		if folder_of(kid) != "" and kid != g.kid and not others.has(kid):
			forget(kid)
	if others.has(g.kid):
		return
	var mine := {}
	for p: Array in pics:
		mine[p[FILE]] = true
	for f in files(g.kid):
		if not mine.has(f):
			_remove(folder(), f)
