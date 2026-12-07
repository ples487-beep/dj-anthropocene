class_name Desktop
extends Control

signal browser_opened(browser: CefTexture)
signal browser_closed

const WINDOW_SCENE := preload("res://janela.tscn")
const BROWSER := &"browser"
const BROWSER_SIZE := Vector2(940.0, 560.0)
const APP_SIZE := Vector2(420.0, 300.0)
const CASCADE := Vector2(28.0, 28.0)
const DATES: Dictionary[int, String] = {1: "12/05/2029", 2: "13/05/2029"}
const APPS: Dictionary[StringName, Dictionary] = {
	&"my_pc": {"title": "My pc", "items": ["Local Disk (C:)", "Documents", "Downloads", "Pictures"]},
	&"trash": {"title": "Trash", "items": ["The trash is empty."]},
	&"messenger": {"title": "Messenger", "script": "res://apps/messenger.gd", "size": Vector2(640.0, 420.0)},
}

@export var home_url: String = "res://sites/apocapedia/apocapedia/login.html"

var browser: CefTexture

var _boot: ColorRect
var _boot_bar: ProgressBar

var _windows: Dictionary[StringName, Janela] = {}
var _task_buttons: Dictionary[StringName, Button] = {}

@onready var _window_layer: Control = $Windows
@onready var _tasks: HBoxContainer = $Taskbar/Tasks
@onready var _clock: Label = $Taskbar/Clock


func _ready() -> void:
	add_to_group(&"desktop")
	$Icons/Explorer.pressed.connect(open_browser)
	$Icons/MyPc.pressed.connect(open_app.bind(&"my_pc"))
	$Icons/Trash.pressed.connect(open_app.bind(&"trash"))
	$Icons/Messenger.pressed.connect(open_app.bind(&"messenger"))
	Chat.unread_changed.connect(_on_unread_changed)
	_on_unread_changed(Chat.unread)
	_build_boot_screen()


func _process(_delta: float) -> void:
	_clock.text = "%s   %s" % [Time.get_time_string_from_system().left(5), DATES.get(Story.act, DATES[2])]
	if _windows.has(BROWSER):
		_windows[BROWSER].closable = not Web.close_locked


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	for index in range(_window_layer.get_child_count() - 1, -1, -1):
		var window := _window_layer.get_child(index) as Janela
		if window and window.visible and window.get_global_rect().has_point(event.position):
			window.move_to_front()
			return


func is_booting() -> bool:
	return _boot.visible


func set_boot_progress(value: float) -> void:
	_boot_bar.value = clampf(value, 0.0, 1.0)
	_boot.visible = value < 1.0


func _build_boot_screen() -> void:
	_boot = ColorRect.new()
	_boot.color = Color(0.02, 0.03, 0.06)
	_boot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boot.hide()
	add_child(_boot)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boot.add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	center.add_child(column)

	var label := Label.new()
	label.text = "Starting up..."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 28)
	column.add_child(label)

	_boot_bar = ProgressBar.new()
	_boot_bar.max_value = 1.0
	_boot_bar.show_percentage = false
	_boot_bar.custom_minimum_size = Vector2(360.0, 14.0)
	column.add_child(_boot_bar)


func open_browser(url: String = "") -> CefTexture:
	var target := home_url if url.is_empty() else url
	if browser:
		if not url.is_empty():
			browser.url = target
		_windows[BROWSER].restore()
		return browser

	browser = CefTexture.new()
	browser.enable_accelerated_osr = false
	browser.focus_mode = Control.FOCUS_ALL
	Web.attach(browser)
	browser.url = target

	var window := _spawn(BROWSER, "Explorer", BROWSER_SIZE)
	window.set_content(browser)
	browser.grab_focus()
	browser_opened.emit(browser)
	return browser


func open_app(id: StringName) -> Control:
	if _windows.has(id):
		_windows[id].restore()
		return _windows[id].content.get_child(0)
	var app: Dictionary = APPS[id]
	var content: Control
	if app.has("script"):
		content = load(app["script"]).new()
	else:
		var list := ItemList.new()
		for item: String in app.get("items", []):
			list.add_item(item)
		content = list
	return open_window(id, app["title"], content, app.get("size", APP_SIZE))


func open_window(id: StringName, title: String, content: Control, window_size: Vector2 = APP_SIZE) -> Control:
	if _windows.has(id):
		content.queue_free()
		_windows[id].restore()
		return _windows[id].content.get_child(0)
	_spawn(id, title, window_size).set_content(content)
	return content


func has_window(id: StringName) -> bool:
	return _windows.has(id)


func close_window(id: StringName, force: bool = false) -> void:
	if _windows.has(id):
		_windows[id].close(force)


func shut_down() -> void:
	for id in _windows.keys():
		close_window(id, true)


func _spawn(id: StringName, title: String, window_size: Vector2) -> Janela:
	var window: Janela = WINDOW_SCENE.instantiate()
	_window_layer.add_child(window)
	window.set_title(title)
	var bounds := _window_layer.size
	window.size = window_size.min(bounds)
	window.position = ((bounds - window.size) * 0.5 + CASCADE * (_window_layer.get_child_count() - 1)).max(Vector2.ZERO)
	window.keep_inside()
	window.closed.connect(_on_window_closed.bind(id))
	_windows[id] = window

	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(140.0, 0.0)
	button.pressed.connect(_on_task_pressed.bind(id))
	_tasks.add_child(button)
	_task_buttons[id] = button
	return window


func _on_unread_changed(count: int) -> void:
	$Icons/Messenger.text = "Messenger (%d)" % count if count > 0 else "Messenger"
	if _task_buttons.has(&"messenger"):
		_task_buttons[&"messenger"].text = $Icons/Messenger.text


func _on_task_pressed(id: StringName) -> void:
	var window := _windows[id]
	if not window.visible or not window.is_on_top():
		window.restore()
	else:
		window.minimise()


func _on_window_closed(id: StringName) -> void:
	_windows.erase(id)
	_task_buttons[id].queue_free()
	_task_buttons.erase(id)
	if id == BROWSER:
		Web.detach(browser)
		browser = null
		browser_closed.emit()


func _exit_tree() -> void:
	if browser:
		Web.detach(browser)
