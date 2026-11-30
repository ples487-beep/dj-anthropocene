extends Node

signal changed

const PATH := "user://settings.cfg"
const BUSES: Dictionary[StringName, StringName] = {&"master": &"Master", &"music": &"Music", &"sfx": &"SFX"}

var volumes: Dictionary[StringName, float] = {&"master": 1.0, &"music": 0.8, &"sfx": 1.0}
var fullscreen: bool = false


func _ready() -> void:
	load_settings()
	apply()


func get_volume(channel: StringName) -> float:
	return volumes.get(channel, 1.0)


func set_volume(channel: StringName, value: float) -> void:
	if not volumes.has(channel):
		return
	volumes[channel] = clampf(value, 0.0, 1.0)
	_apply_volume(channel)
	save_settings()
	changed.emit()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_window()
	save_settings()
	changed.emit()


func apply() -> void:
	for channel in volumes:
		_apply_volume(channel)
	_apply_window()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for channel in volumes:
		volumes[channel] = clampf(float(config.get_value("audio", channel, volumes[channel])), 0.0, 1.0)
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))


func save_settings() -> void:
	var config := ConfigFile.new()
	for channel in volumes:
		config.set_value("audio", channel, volumes[channel])
	config.set_value("display", "fullscreen", fullscreen)
	config.save(PATH)


func _apply_volume(channel: StringName) -> void:
	var bus := AudioServer.get_bus_index(BUSES[channel])
	if bus < 0:
		return
	var value := volumes[channel]
	AudioServer.set_bus_mute(bus, value <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value, 0.0001)))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
