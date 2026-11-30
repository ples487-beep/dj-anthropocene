class_name GameData
extends RefCounted

const TEXT_PATH := "res://data/text.json"
const ITEMS_PATH := "res://data/items.json"
const CHATS_DIR := "res://data/chats/"

static var _cache: Dictionary[String, Variant] = {}


static func json(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	if not FileAccess.file_exists(path):
		push_error("GameData: missing %s" % path)
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("GameData: %s line %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return null
	_cache[path] = parser.data
	return parser.data


static func text(key: StringName) -> PackedStringArray:
	var table: Variant = json(TEXT_PATH)
	if not table is Dictionary or not table.has(key):
		push_error("GameData: no text for '%s'" % key)
		return PackedStringArray()
	var entry: Variant = table[key]
	if entry is String:
		return PackedStringArray([entry])
	return PackedStringArray(entry)


static func item(id: StringName) -> Dictionary:
	var table: Variant = json(ITEMS_PATH)
	if table is Dictionary and table.has(id):
		return table[id]
	return {"name": String(id), "description": ""}


static func chat(id: StringName) -> Dictionary:
	var data: Variant = json(CHATS_DIR + String(id) + ".json")
	return data if data is Dictionary else {}


static func clear_cache() -> void:
	_cache.clear()
