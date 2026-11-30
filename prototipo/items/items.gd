extends Node

signal changed(id: StringName, owned: bool)

var _owned: Array[StringName] = []


func has(id: StringName) -> bool:
	return _owned.has(id)


func add(id: StringName) -> void:
	if has(id):
		return
	_owned.append(id)
	changed.emit(id, true)


func remove(id: StringName) -> void:
	if not has(id):
		return
	_owned.erase(id)
	changed.emit(id, false)


func list() -> Array[StringName]:
	return _owned.duplicate()


func info(id: StringName) -> Dictionary:
	return GameData.item(id)


func to_list() -> Array[String]:
	var result: Array[String] = []
	for id in _owned:
		result.append(String(id))
	return result


func from_list(ids: Array) -> void:
	_owned.clear()
	for id in ids:
		_owned.append(StringName(str(id)))


func reset() -> void:
	for id in list():
		remove(id)
