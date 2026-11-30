class_name OptionsPanel
extends PanelContainer

signal closed

const CHANNELS: Array[Array] = [[&"master", "Master volume"], [&"music", "Music"], [&"sfx", "Effects"]]

var _first: Control


func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.96)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	add_theme_stylebox_override(&"panel", style)
	custom_minimum_size = Vector2(420.0, 0.0)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	add_child(column)

	var title := Label.new()
	title.text = "Options"
	title.add_theme_font_size_override(&"font_size", 28)
	column.add_child(title)

	for channel in CHANNELS:
		column.add_child(_volume_row(channel[0], channel[1]))

	var fullscreen := CheckBox.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = Settings.fullscreen
	fullscreen.toggled.connect(Settings.set_fullscreen)
	column.add_child(fullscreen)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(close)
	column.add_child(back)


func open() -> void:
	show()
	if _first:
		_first.grab_focus.call_deferred()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _volume_row(channel: StringName, label_text: String) -> Control:
	var row := VBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.get_volume(channel)
	slider.value_changed.connect(func(value: float) -> void: Settings.set_volume(channel, value))
	row.add_child(slider)
	if _first == null:
		_first = slider
	return row
