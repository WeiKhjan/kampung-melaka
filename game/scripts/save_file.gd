class_name SaveFile
extends RefCounted
## The kampung's file on this device. A save never writes over the only good copy: the text goes to a new file, is read
## back, and only then takes the place of the old one, which stays as the backup. A file that cannot be read is put
## aside, never deleted, so it can still be looked at or mended.

const PATH := "user://kampung.json"
const BACKUP := "user://kampung.bak.json"            ## the save before the present one
const FRESH := "user://kampung.new.json"             ## a save being written
const ASIDE := "user://kampung.damaged.json"         ## files that could not be read
const ASIDE_BACKUP := "user://kampung.damaged.bak.json"

## Which save is meant: "" the player's own kampung, "run" the short run being played (Cabaran), which has files of its
## own beside it (run.json and so on) so that neither can harm the other.
static var slot := ""

## The file of the present slot that stands for one of the paths above.
static func at(path: String) -> String:
	return path if slot == "" else path.replace("kampung", slot)

## What happened when the kampung was read: "" all well (or nothing there), "backup" the file was damaged and the backup
## was used, "damaged" neither could be used.
static var trouble := ""

## True for data that has everything a kampung cannot stand without. Saves of every age pass; other things may be missing.
static func sound(d) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k: String in ["res", "heroes", "stats"]:
		if typeof(d.get(k)) != TYPE_DICTIONARY:
			return false
	for k: String in ["pop", "quest"]:
		if not typeof(d.get(k)) in [TYPE_FLOAT, TYPE_INT]:
			return false
	if typeof(d.get("blds")) != TYPE_ARRAY:
		return false
	var palace := false
	for e in d["blds"]:
		if typeof(e) != TYPE_ARRAY or (e as Array).size() < 6:
			return false
		palace = palace or str(e[0]) == "istana"
	return palace

## The kampung in a file; empty when there is none or it is damaged.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j := JSON.new()   # (JSON.parse_string would put an error in the log for something that is dealt with here)
	if j.parse(FileAccess.get_file_as_string(path)) != OK or not sound(j.data):
		return {}
	return j.data

## The newest kampung that can be read.
static func newest() -> Dictionary:
	var d := read(at(PATH))
	return d if not d.is_empty() else read(at(BACKUP))

static func exists() -> bool:
	return FileAccess.file_exists(at(PATH)) or FileAccess.file_exists(at(BACKUP))

## Saves the text. False when it could not be written whole (no room left, say): the save before it is then untouched.
static func write(text: String) -> bool:
	var f := FileAccess.open(at(FRESH), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	var err := f.get_error()
	f.close()
	if err != OK or FileAccess.get_file_as_string(at(FRESH)) != text:
		return false
	var dir := DirAccess.open("user://")
	if dir == null or (dir.file_exists(at(PATH)) and dir.rename(at(PATH), at(BACKUP)) != OK):
		return false
	return dir.rename(at(FRESH), at(PATH)) == OK   # (stopped between the two renames, the backup is there to load)

## Another kampung takes the place of this one, so the backup must not be the old one's.
static func replace(text: String) -> bool:
	if not write(text):
		return false
	DirAccess.open("user://").copy(at(PATH), at(BACKUP))
	return true

## Puts files that could not be read out of the way of the next save.
static func set_aside(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.open("user://").rename(path, at(ASIDE) if path == at(PATH) else at(ASIDE_BACKUP))

static func clear() -> void:
	for p: String in [at(BACKUP), at(PATH), at(FRESH)]:
		if FileAccess.file_exists(p):
			DirAccess.open("user://").remove(p)
