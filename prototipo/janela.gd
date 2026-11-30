class_name Janela
extends Panel

signal closed
signal minimised

const KEEP_VISIBLE := Vector2(80.0, 32.0)

var closable: bool = true:
	set(value):
		closable = value
		if is_node_ready():
			_close_button.disabled = not value
			_minimise_button.disabled = not value

var _dragging: bool = false

@onready var content: Control = $Content
@onready var _titlebar: ColorRect = $Titlebar
@onready var _title: Label = $Titlebar/Title
@onready var _minimise_button: Button = $Titlebar/Minimise
@onready var _close_button: Button = $Titlebar/Close


func _ready() -> void:
	_titlebar.gui_input.connect(_on_titlebar_input)
	_minimise_button.pressed.connect(minimise)
	_close_button.pressed.connect(close)
	closable = closable


func set_title(text: String) -> void:
	_title.text = text


func set_content(node: Control) -> void:
	content.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func is_on_top() -> bool:
	return get_index() == get_parent().get_child_count() - 1


func restore() -> void:
	show()
	move_to_front()


func minimise() -> void:
	if not closable:
		return
	_dragging = false
	hide()
	minimised.emit()


func close(force: bool = false) -> void:
	if not closable and not force:
		return
	closed.emit()
	queue_free()


func _on_titlebar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		position += event.relative
		keep_inside()


func keep_inside() -> void:
	var bounds := get_parent_area_size()
	position = position.clamp(
		Vector2(KEEP_VISIBLE.x - size.x, 0.0),
		Vector2(bounds.x - KEEP_VISIBLE.x, bounds.y - KEEP_VISIBLE.y)
	)
