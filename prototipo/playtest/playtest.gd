extends Node

## Playtest logger for GD A8 (GQM). One CSV per run in user://playtests/:
##   PlayTestAt_YYYYMMDDhhmmss.csv
## Each line:
##   <test#>, <where>, <visit>, <page>, <pcon>, <pkg>, <t>, <datetime>, <kind>, <typeof>, <payload>
## kind is action (player input), event (game beat) or state (one of the five
## state variables changed; the line already carries the new values).
##
## Logging is OFF by default. Turn it on from the command line (after `--`):
##   godot --path . -- --playtest-log [--test=N]
## or set ENABLED_BY_DEFAULT to true for a playtest build. --test=N sets the test
## number (otherwise a counter in user://playtests/ is used).

const DIR := "user://playtests"
const COUNTER_PATH := DIR + "/test_counter.txt"
const SEPARATOR := ", "
const ENABLED_BY_DEFAULT := true 

## Story flags the logger reacts to. Set them from the scenes/cutscenes that
## implement each beat.
const FLAG_PACKAGE := &"package_noticed"
const FLAG_HACKED := &"pc_hacked"
const FLAG_NEW_ENTRY := &"sana_online"

const STATE_KEYS: Array[String] = ["where", "visit", "page", "pcon", "pkg"]

var test_number: int = 0
var path: String = ""

var _file: FileAccess
var _start_msec: int = 0
var _visit: int = 0
var _state: Dictionary[String, String] = {
	"where": "room", "visit": "0", "page": "none", "pcon": "1", "pkg": "0",
}
var _last_beat: String = "runstart"
var _unlocked: Dictionary[String, bool] = {}
var _ended: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var args := _user_args()
	if not (ENABLED_BY_DEFAULT or args.has("playtest-log")):
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	test_number = int(args["test"]) if args.has("test") else _next_test_number()
	path = "%s/PlayTestAt_%s.csv" % [DIR, _datetime()]
	_file = FileAccess.open(path, FileAccess.WRITE)
	if not _file:
		push_error("Playtest: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return
	_start_msec = Time.get_ticks_msec()
	print("Playtest log: ", ProjectSettings.globalize_path(path))
	Story.flag_changed.connect(_on_flag_changed)
	var build := str(ProjectSettings.get_setting("application/config/version", ""))
	event("runstart", [build if not build.is_empty() else "dev"])


func is_logging() -> bool:
	return _file != null and not _ended


# --- generic -----------------------------------------------------------------

func action(type: String, payload: Array = []) -> void:
	_record("action", type, payload)


func event(type: String, payload: Array = []) -> void:
	_record("event", type, payload)


# --- actions -----------------------------------------------------------------

func open_page(page_id: String, from_page: String) -> void:
	action("openpage", [page_id, from_page])


func click_link(link_id: String, target_page: String) -> void:
	action("clicklink", [link_id, target_page])


func leave_pc() -> void:
	if not is_logging():
		return
	_write("action", "leavepc", [_visit + 1])
	_visit += 1
	_last_beat = "leavepc%d" % _visit
	_sync_state()


func return_pc() -> void:
	_last_beat = "returnpc%d" % _visit
	action("returnpc", [_visit])


func interact(object_id: String) -> void:
	action("interact", [object_id])


func set_gift_aside() -> void:
	_last_beat = "setgiftaside"
	action("setgiftaside")


func restart_pc() -> void:
	_last_beat = "restartpc"
	action("restartpc")


# --- events ------------------------------------------------------------------

func page_locked(page_id: String) -> void:
	_last_beat = "pagelocked"
	event("pagelocked", [page_id])


func hack() -> void:
	_last_beat = "hack"
	event("hack")


func object_unlocked(object_id: String) -> void:
	event("objunlock", [object_id])


## Call with started = true when an NPC conversation begins and false when it ends.
func npc_talk(talk_id: String, started: bool) -> void:
	_last_beat = "%s_%s" % [talk_id, "start" if started else "end"]
	event("npctalk", [talk_id, "start" if started else "end"])


func kojima_types(entry_id: String) -> void:
	_last_beat = "kojimatypes"
	event("kojimatypes", [entry_id])


## The new Venus entry is the end of the demo: logs newentry and ends the run.
func new_entry(entry_id: String) -> void:
	_last_beat = "newentry"
	event("newentry", [entry_id])
	end_run("newentry")


func end_run(reason: String) -> void:
	if not is_logging():
		return
	_write("event", "runend", [reason])
	_ended = true
	_file.close()


# --- internals ---------------------------------------------------------------

func _process(_delta: float) -> void:
	if is_logging():
		_scan_unlocks()
		_sync_state()


func _input(input: InputEvent) -> void:
	var click := input as InputEventMouseButton
	if click and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		action("mouseclick", [int(click.position.x), int(click.position.y)])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()


func _exit_tree() -> void:
	_quit()


func _quit() -> void:
	if not is_logging():
		return
	_write("action", "quit", [_last_beat])
	end_run("quit")


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if not value:
		return
	match flag:
		FLAG_HACKED:
			hack()
		FLAG_PACKAGE:
			_last_beat = "package"
		FLAG_NEW_ENTRY:
			new_entry(String(flag))


func _record(kind: String, type: String, payload: Array) -> void:
	if not is_logging():
		return
	_write(kind, type, payload)
	_sync_state()


## Writes one line using the last known state (so an action shows the state it
## happened in; the state lines that follow show what it changed).
func _write(kind: String, type: String, payload: Array) -> void:
	var fields: Array[String] = [str(test_number)]
	for key in STATE_KEYS:
		fields.append(_state[key])
	fields.append("%.1f" % ((Time.get_ticks_msec() - _start_msec) / 1000.0))
	fields.append(_datetime())
	fields.append(kind)
	fields.append(type)
	for value in payload:
		fields.append(_word(value))
	_file.store_line(SEPARATOR.join(fields))
	_file.flush()


func _sync_state() -> void:
	var computer := get_tree().get_first_node_in_group(&"computer") as Computer
	var at_pc := computer != null and computer.is_screen_open()
	var live: Dictionary[String, String] = {
		"where": "pc" if at_pc else "room",
		"visit": str(_visit),
		"page": _word(Web.page_id) if at_pc else "none",
		"pcon": "0" if computer and not computer.powered else "1",
		"pkg": "1" if Story.has_flag(FLAG_PACKAGE) else "0",
	}
	var changed: Array[String] = []
	for key in STATE_KEYS:
		if live[key] != _state[key]:
			changed.append(key)
	if changed.is_empty():
		return
	_state = live
	for key in changed:
		_write("state", key, [live[key]])


func _scan_unlocks() -> void:
	for node in get_tree().get_nodes_in_group(&"interactable"):
		var interactable := node as Interactable
		if not interactable or not interactable.logged:
			continue
		var id := interactable.get_log_id()
		var available := interactable.is_available()
		if available and not _unlocked.get(id, false):
			object_unlocked(id)
		_unlocked[id] = available


func _next_test_number() -> int:
	var last := 0
	if FileAccess.file_exists(COUNTER_PATH):
		last = FileAccess.get_file_as_string(COUNTER_PATH).strip_edges().to_int()
	var counter := FileAccess.open(COUNTER_PATH, FileAccess.WRITE)
	if counter:
		counter.store_string(str(last + 1))
	return last + 1


func _datetime() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d%02d%02d%02d%02d%02d" % [now.year, now.month, now.day, now.hour, now.minute, now.second]


## Payload values are single words: no commas or spaces, decimals with a dot.
func _word(value: Variant) -> String:
	var text := ("%.1f" % value) if value is float else str(value)
	text = text.strip_edges().replace(",", "_").replace(" ", "_")
	return text if not text.is_empty() else "none"


func _user_args() -> Dictionary[String, String]:
	var args: Dictionary[String, String] = {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() == 2 else ""
	return args
