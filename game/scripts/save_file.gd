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
	if dir.rename(at(FRESH), at(PATH)) != OK:   # (stopped between the two renames, the backup is there to load)
		return false
	if page_left:
		leave_in_page(text)
	else:
		_drop_in_page()
	return true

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
	_drop_in_page()

# --- a browser's page that is left ---
# In a browser the engine brings what was written here to the browser's store with its next frame (also after
# JavaScriptBridge.force_fs_sync), and a page that is hidden, reloaded or closed gets no next frame. So the last save is
# handed to the page itself, in two ways, for each fails where the other holds: localStorage is written at once, but
# reaches the disk only seconds later (a phone's browser swiped away right after it was hidden); the store is on the
# disk in no time, but a page that is going does not get so far. What lies in localStorage is taken from there when the
# game starts; it lies there only as long as nothing was saved after it.

## True in a browser that keeps files. (Without its store nothing may touch the saves that are perhaps there.)
static func in_page() -> bool:
	return OS.has_feature("web") and OS.is_userfs_persistent()

## The page is hidden or going. One frame may still come then, and with it a save that was due: that one is left too.
static var page_left := false

static func leave_in_page(text: String) -> void:
	if in_page():
		JavaScriptBridge.eval(LEAVE % [JSON.stringify(text), at(PATH).get_file(), JSON.stringify(ProjectSettings.globalize_path(at(PATH)))], true)

## The store as the engine keeps it: /userfs, a file under its path. Only a file that is there already is written again
## (one without its folder would keep the engine from reading any).
const LEAVE := """(function (text, name, path) {
	try { localStorage.setItem('km_' + name, text); } catch (e) {}
	try {
		const q = indexedDB.open('/userfs');
		q.onupgradeneeded = () => q.transaction.abort();
		q.onsuccess = () => {
			const db = q.result;
			try {
				const t = db.transaction('FILE_DATA', 'readwrite');
				const files = t.objectStore('FILE_DATA');
				files.get(path).onsuccess = (e) => {
					const was = e.target.result;
					if (was) files.put({ timestamp: new Date(), mode: was.mode, contents: new TextEncoder().encode(text) }, path);
				};
				t.oncomplete = t.onabort = () => db.close();
			} catch (e) { db.close(); }
		};
	} catch (e) {}
})(%s, '%s', %s)"""

static func _drop_in_page() -> void:
	if in_page():
		JavaScriptBridge.eval("try { localStorage.removeItem('km_%s'); } catch (e) {}" % at(PATH).get_file(), true)

static func take_from_page() -> void:
	if not in_page():
		return
	var was := slot
	for s: String in ["", "run"]:
		slot = s
		var text := str(JavaScriptBridge.eval("(function () { try { return localStorage.getItem('km_%s') || ''; } catch (e) { return ''; } })()" % at(PATH).get_file(), true))
		if worth_taking(text):
			write(text)
	slot = was

## What the page kept is taken when it is whole and not older than the save there is. (That it was cleared away reaches the
## disk late as well: a browser killed just then would bring back an older kampung.)
static func worth_taking(text: String) -> bool:
	var j := JSON.new()
	if text == "" or j.parse(text) != OK or not sound(j.data):
		return false
	return float((j.data as Dictionary).get("time", 0.0)) >= float(newest().get("time", 0.0))
