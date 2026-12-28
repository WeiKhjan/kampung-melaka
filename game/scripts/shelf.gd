class_name Shelf
extends RefCounted
## The player's other kampungs. The one being played lives in SaveFile's file, as it always has; the others wait here,
## each in a file of its own (user://kampungs/<id>.json), until the player goes back to one of them (Main.open_kampung).
## Beginning a new kampung puts the present one here instead of deleting it (Main.found).
##
## A file holds the save exactly as Game.save_game wrote it, as one piece of text, with a few words about it beside it
## (name, place, day, people) so that the list can be shown without reading every kampung through, and the kampung's
## cloud code, which goes wherever the kampung goes.

const DIR := "user://kampungs"
const ROOM := 12          ## how many may wait here beside the one being played

static func _path(id: String) -> String:
	return "%s/%s.json" % [DIR, id]

## A name for a kampung or a file that no other has.
static func new_id() -> String:
	return "%x%08x" % [int(Time.get_unix_time_from_system()), randi()]

## The names of the files here, readable or not.
static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for f: String in dir.get_files():
		if f.ends_with(".json") and not f.ends_with(".new.json"):
			out.append(f.trim_suffix(".json"))
	return out

static func count() -> int:
	return ids().size()

static func full() -> bool:
	return count() >= ROOM

## A save as data; empty when it is not one that can be played.
static func parse(text: String) -> Dictionary:
	var j := JSON.new()
	if text == "" or j.parse(text) != OK or not SaveFile.sound(j.data):
		return {}
	return j.data

## What the list says of a kampung, from its save.
static func about(d: Dictionary) -> Dictionary:
	var st = d.get("story")
	return {"kid": str(d.get("kid", "")), "name": str((st as Dictionary).get("name", "")) if typeof(st) == TYPE_DICTIONARY else "",
		"site": int(d.get("site", 0)), "day": int(d.get("day", 1)), "pop": int(d["pop"]), "time": float(d.get("time", 0.0))}

## Puts a kampung here. `cloud` is what Cloud.mine() says of it. Its name here, or "" when the text is no kampung or could
## not be written whole: nothing is left behind then.
static func put(text: String, cloud: Array = ["", 0, false]) -> String:
	var d := parse(text)
	if d.is_empty():
		return ""
	var e := about(d)
	e["v"] = 1
	e["code"] = str(cloud[0])
	e["rev"] = int(cloud[1])
	e["newer"] = bool(cloud[2])
	e["sent"] = cloud[3] if cloud.size() > 3 else []
	e["save"] = text
	DirAccess.make_dir_recursive_absolute(DIR)
	var id := new_id()
	while FileAccess.file_exists(_path(id)):
		id = new_id()
	var whole := JSON.stringify(e)
	var fresh := "%s/%s.new.json" % [DIR, id]
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(whole)
	var err := f.get_error()
	f.close()
	var dir := DirAccess.open(DIR)
	if err != OK or FileAccess.get_file_as_string(fresh) != whole or dir.rename(fresh, _path(id)) != OK:
		dir.remove(fresh.get_file())
		return ""
	return id

## One kampung here with its save ("save") and what is said about it; empty when the file cannot be read.
static func entry(id: String) -> Dictionary:
	if id == "" or not FileAccess.file_exists(_path(id)):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(_path(id))) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	var e: Dictionary = j.data
	if typeof(e.get("save")) != TYPE_STRING or not typeof(e.get("pop")) in [TYPE_FLOAT, TYPE_INT]:
		return {}
	e["id"] = id
	for k: String in ["site", "day", "pop", "rev"]:
		e[k] = int(e.get(k, 0))
	for k: String in ["kid", "name", "code"]:
		e[k] = str(e.get(k, ""))
	e["time"] = float(e.get("time", 0.0))
	e["newer"] = bool(e.get("newer", false))
	e["sent"] = (e["sent"] as Array).filter(func(t: Variant) -> bool: return t is float) if typeof(e.get("sent")) == TYPE_ARRAY else []
	if e["site"] < 0 or e["site"] >= Terrain.SITES.size():
		return {}
	return e

## All of them, the one played last first, without their saves. A file that cannot be read is listed as
## {"id", "bad": true}, so that the player can at least throw it away.
static func list() -> Array:
	var out: Array = []
	for id: String in ids():
		var e := entry(id)
		if e.is_empty():
			out.append({"id": id, "bad": true, "time": -1.0})
		else:
			e.erase("save")
			e["bad"] = false
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] > b["time"] if a["time"] != b["time"] else str(a["id"]) < str(b["id"]))
	return out

static func remove(id: String) -> bool:
	if id == "" or not FileAccess.file_exists(_path(id)):
		return false
	return DirAccess.open(DIR).remove(id + ".json") == OK

## Throws away copies of the kampung that is being played: one is left here when the game is stopped in the middle
## of going over to it. A copy that is newer than what is played is another matter, and stays.
## Returns the place in the cloud (as Cloud.mine) that a copy thrown away knew of, [] when none did.
static func tidy(kid: String, time: float) -> Array:
	var cloud: Array = []
	if kid == "":
		return cloud
	for e: Dictionary in list():
		if not e["bad"] and e["kid"] == kid and e["time"] <= time:
			if e["code"] != "" and (cloud.is_empty() or e["rev"] > cloud[1]):
				cloud = in_cloud(e)
			remove(e["id"])
	return cloud

## The place in the cloud of a kampung here, for Cloud.resume.
static func in_cloud(e: Dictionary) -> Array:
	return [e["code"], e["rev"], e["newer"], e["sent"]]

## What the kampung is called in the list: the name the player gave it, or else its place.
static func title(e: Dictionary) -> String:
	return str(e["name"]) if str(e.get("name", "")) != "" else place(e)

static func place(e: Dictionary) -> String:
	return L.t("s_" + str(Terrain.SITES[clampi(int(e["site"]), 0, Terrain.SITES.size() - 1)]["id"]))

## The day it was last played, as people here write it (28/12/2026).
static func date(time: float) -> String:
	if time <= 0.0:
		return ""
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var t := Time.get_datetime_dict_from_unix_time(int(time) + bias)
	return "%d/%d/%d" % [t["day"], t["month"], t["year"]]
