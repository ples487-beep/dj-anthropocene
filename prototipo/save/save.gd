extends Node

signal saved
signal loaded

const PATH := "user://save.json"
const VERSION := 1
const DEFAULT_SCENE := "res://room/room.tscn"
const MENU_SCENE := "res://menu/menu.tscn"

var autosave: bool = true

var _pending: bool = false
var _loading: bool = false


func _ready() -> void:
	Story.flag_changed.connect(func(_flag: StringName, _value: bool) -> void: _queue_save())
	Story.act_changed.connect(func(_act: int) -> void: _queue_save())
	Items.changed.connect(func(_id: StringName, _owned: bool) -> void: _queue_save())
	Chat.message_added.connect(func(_contact: String, _message: Dictionary) -> void: _queue_save())


func has_save() -> bool:
	return FileAccess.file_exists(PATH)


func save_game() -> void:
	var scene := Scenes.current_path()
	if scene.is_empty() or scene == MENU_SCENE:
		return
	var data := {
		"version": VERSION,
		"scene": scene,
		"story": Story.to_dict(),
		"items": Items.to_list(),
		"chat": Chat.to_dict(),
	}
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_error("Save: cannot write %s (%s)" % [PATH, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(data, "\t"))
	saved.emit()


func load_game() -> bool:
	if not has_save():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or int(data.get("version", 0)) != VERSION:
		push_error("Save: %s is unreadable or from another version" % PATH)
		return false
	_loading = true
	Story.from_dict(data.get("story", {}))
	Items.from_list(data.get("items", []))
	Chat.from_dict(data.get("chat", {}))
	var scene: String = data.get("scene", "")
	if scene.is_empty() or scene == MENU_SCENE or not ResourceLoader.exists(scene):
		scene = DEFAULT_SCENE
	await Scenes.change_to(scene)
	_loading = false
	save_game()
	loaded.emit()
	return true


func new_game(scene: String) -> void:
	_loading = true
	Story.reset()
	Items.reset()
	Chat.reset()
	delete_save()
	await Scenes.change_to(scene)
	_loading = false
	save_game()


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _queue_save() -> void:
	if not autosave or _loading or _pending:
		return
	_pending = true
	_flush.call_deferred()


func _flush() -> void:
	_pending = false
	if not _loading:
		save_game()
