extends RefCounted
## Android, played, for the checks of a start that did not get to its end (scripts/stumble.gd): what it says about the runs that are over.
## It is asked through the same names as the real one (_java): an Activity, its ActivityManager, a list of ApplicationExitInfo.
##   say("10,0,100")   the run that wrote user://start.json ended for that reason, with that status and importance, a moment ago
##   say("none")       it has no note
##   --phone=10,0,100  (the game started in a check: the same)

## One note. A whole number that is asked for is a whole number here too, as Java's are.
class End extends RefCounted:
	var reason := 5
	var status := 11
	var importance := 100
	var pid := 0
	var at := 0             # msec
	var what := "crash"
	var lacks := ""
	func has_java_method(m: String) -> bool: return m != lacks
	func getReason() -> int: return reason
	func getStatus() -> int: return status
	func getImportance() -> int: return importance
	func getPid() -> int: return pid
	func getTimestamp() -> int: return at
	func getPss() -> int: return 812000
	func getDescription() -> Variant: return what
	func getTraceInputStream() -> Variant: return self
	func readAllBytes() -> PackedByteArray: return "libGLESv2_adreno.so".to_ascii_buffer() + PackedByteArray([0])

class Ends extends RefCounted:
	var all: Array = []
	func toArray() -> Array: return all

var all: Array = []         # the newest first
var lacks := ""             # what this Android does not know yet
var asked := 0              # how often it was asked for its notes

func has_java_method(what: String) -> bool: return what != lacks
func getActivity() -> Variant: return self
func getPackageName() -> String: return "my.kampung.malaysia"
func getSystemService(_what: String) -> Variant: return self

func getHistoricalProcessExitReasons(_app: String, pid: int, most: int) -> Variant:
	asked += 1
	var out := Ends.new()
	out.all = all.filter(func(e: End) -> bool: return pid == 0 or e.pid == pid).slice(0, most)
	return out

## The last run ended so, just now. `pid` -1: the one that start.json names.
func add(reason: int, status := 0, importance := 100, pid := -1, late := 0) -> End:
	var e := End.new()
	e.reason = reason
	e.status = status
	e.importance = importance
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://start.json")) if FileAccess.file_exists("user://start.json") else null
	e.pid = pid if pid >= 0 else int((was as Dictionary).get("pid", 0) if was is Dictionary else 0)
	e.at = int(Time.get_unix_time_from_system() * 1000.0) + late
	e.what = "[REMOVE TASK] remove task" if reason == 10 else "played"
	all.push_front(e)
	return e

static func say(words: String) -> Object:
	var p: Object = load(ProjectSettings.globalize_path("res://").path_join("../tools/phone.gd")).new()
	if words != "none":
		var n := words.split_floats(",")
		p.add(int(n[0]), int(n[1]), int(n[2]))
	return p
