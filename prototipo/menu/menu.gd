extends Control

const GAME_SCENE := "res://room/room.tscn"
const BACKGROUND := preload("res://assets/menu.webp")

var _buttons: VBoxContainer
var _continue: Button
var _options: OptionsPanel


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Scenes.preload_scene(GAME_SCENE)

	var background := TextureRect.new()
	background.texture = BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = load("res://menu/menu_theme.tres")
	var vazio := StyleBoxEmpty.new()
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		theme.set_stylebox(estado, "Button", vazio)
	add_child(background)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override(&"margin_left", 90)
	margem.add_theme_constant_override(&"margin_top", 120)
	add_child(margem)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 28)
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margem.add_child(column)

	var title := Label.new()
	title.text = "apocapedia"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override(&"font_size", 64)
	title.add_theme_color_override(&"font_outline_color", Color.BLACK)
	title.add_theme_constant_override(&"outline_size", 8)
	column.add_child(title)

	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override(&"separation", 10)
	column.add_child(_buttons)

	_add_button("New game", _on_new_game)
	_continue = _add_button("Continue", _on_continue)
	_continue.disabled = not Save.has_save()
	_add_button("Options", _on_options)
	_add_button("Quit", get_tree().quit)

	_options = OptionsPanel.new()
	_options.hide()
	_options.closed.connect(_on_options_closed)
	center.add_child(_options)

	_focus_first()


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(260.0, 48.0)
	button.add_theme_font_size_override(&"font_size", 28)
	button.add_theme_color_override(&"font_color", Color("C9D6D9"))
	button.add_theme_color_override(&"font_hover_color", Color("FFFFFF"))
	button.add_theme_color_override(&"font_focus_color", Color("FFFFFF"))
	button.add_theme_color_override(&"font_pressed_color", Color("9FE8FF"))
	button.pressed.connect(action)
	_buttons.add_child(button)
	return button


func _focus_first() -> void:
	var target: Button = _continue if not _continue.disabled else _buttons.get_child(0)
	target.grab_focus.call_deferred()


func _on_new_game() -> void:
	Save.new_game(GAME_SCENE)


func _on_continue() -> void:
	if not await Save.load_game():
		_continue.disabled = true
		_focus_first()


func _on_options() -> void:
	_buttons.get_parent().hide()
	_options.open()


func _on_options_closed() -> void:
	_buttons.get_parent().show()
	_focus_first()
