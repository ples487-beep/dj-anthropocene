extends CanvasLayer

const MENU_SCENE := "res://menu/menu.tscn"

var _open: bool = false
var _list: VBoxContainer
var _options: OptionsPanel


func _init() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS

	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 10)
	center.add_child(_list)

	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 36)
	_list.add_child(title)

	_add_button("Resume", close)
	_add_button("Options", _on_options)
	_add_button("Quit to menu", _on_quit_to_menu)

	_options = OptionsPanel.new()
	_options.hide()
	_options.closed.connect(_on_options_closed)
	center.add_child(_options)

	hide()


func is_open() -> bool:
	return _open


func can_open() -> bool:
	if _open or get_tree().paused or Scenes.is_changing():
		return false
	if Dialogue.is_active() or Cutscene.is_playing() or Interactable.current:
		return false
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path != MENU_SCENE


func open() -> void:
	if not can_open():
		return
	_open = true
	get_tree().paused = true
	_options.hide()
	_list.show()
	show()
	(_list.get_child(1) as Button).grab_focus.call_deferred()


func close() -> void:
	if not _open:
		return
	_open = false
	hide()
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _open:
		get_viewport().set_input_as_handled()
		close()
	elif can_open():
		get_viewport().set_input_as_handled()
		open()


func _add_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(240.0, 44.0)
	button.add_theme_font_size_override(&"font_size", 20)
	button.pressed.connect(action)
	_list.add_child(button)


func _on_options() -> void:
	_list.hide()
	_options.open()


func _on_options_closed() -> void:
	_list.show()
	(_list.get_child(2) as Button).grab_focus.call_deferred()


func _on_quit_to_menu() -> void:
	Save.save_game()
	close()
	Scenes.change_to(MENU_SCENE)
