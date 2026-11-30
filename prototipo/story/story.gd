extends Node

signal flag_changed(flag: StringName, value: bool)
signal act_changed(act: int)

var act: int = 1:
	set(value):
		if value != act:
			act = value
			act_changed.emit(act)

var _flags: Dictionary[StringName, bool] = {}


func has_flag(flag: StringName) -> bool:
	return _flags.has(flag)


func set_flag(flag: StringName, value: bool = true) -> void:
	if has_flag(flag) == value:
		return
	if value:
		_flags[flag] = true
	else:
		_flags.erase(flag)
	flag_changed.emit(flag, value)


func clear_flag(flag: StringName) -> void:
	set_flag(flag, false)


func flags() -> Array[StringName]:
	return _flags.keys()


func reset() -> void:
	for flag in flags():
		clear_flag(flag)
	act = 1


func wait_for(flag: StringName) -> void:
	while not has_flag(flag):
		await flag_changed


func wait_for_any(wanted: Array[StringName]) -> StringName:
	while true:
		for flag in wanted:
			if has_flag(flag):
				return flag
		await flag_changed
	return &""


func to_dict() -> Dictionary:
	var names: Array[String] = []
	for flag in flags():
		names.append(String(flag))
	return {"act": act, "flags": names}


func from_dict(data: Dictionary) -> void:
	_flags.clear()
	for flag in data.get("flags", []):
		_flags[StringName(str(flag))] = true
	act = int(data.get("act", 1))
