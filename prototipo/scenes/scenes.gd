extends Node

signal changing(path: String)
signal changed(scene: Node)

const FADE := 0.4

var _changing: bool = false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_changing() -> bool:
	return _changing


func current() -> Node:
	return get_tree().current_scene


func current_path() -> String:
	var scene := current()
	return scene.scene_file_path if scene else ""


func preload_scene(path: String) -> void:
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path)


func change_to(path: String, fade: float = FADE, color: Color = Color.BLACK) -> void:
	if _changing:
		return
	_changing = true
	changing.emit(path)
	preload_scene(path)
	if fade > 0.0:
		await Fx.fade_out(fade, color)

	var packed := await _finish_loading(path)
	if packed == null:
		push_error("Scenes: could not load %s" % path)
		if fade > 0.0:
			await Fx.fade_in(fade)
		_changing = false
		return

	var tree := get_tree()
	tree.paused = false
	tree.change_scene_to_packed(packed)
	await tree.scene_changed
	if fade > 0.0:
		await Fx.fade_in(fade)
	_changing = false
	changed.emit(tree.current_scene)


func reload(fade: float = FADE) -> void:
	var path := current_path()
	if not path.is_empty():
		await change_to(path, fade)


func _finish_loading(path: String) -> PackedScene:
	var tree := get_tree()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		return null
	return ResourceLoader.load_threaded_get(path) as PackedScene


func _input(_event: InputEvent) -> void:
	if _changing:
		get_viewport().set_input_as_handled()
