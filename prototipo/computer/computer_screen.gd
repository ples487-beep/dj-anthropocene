class_name ComputerScreen
extends CanvasLayer

signal closed

const MARGIN := 40
const RESOLUTION := Vector2i(1280, 720)

var viewport: SubViewport

var _display: TextureRect
var _hint: Label


func _init(source: SubViewport) -> void:
	viewport = source
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.85)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var frame := AspectRatioContainer.new()
	frame.ratio = float(RESOLUTION.x) / RESOLUTION.y
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	_display = TextureRect.new()
	_display.texture = viewport.get_texture()
	_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_display.stretch_mode = TextureRect.STRETCH_SCALE
	_display.gui_input.connect(_forward_mouse)
	frame.add_child(_display)

	_hint = Label.new()
	_hint.text = "Esc - close"
	_hint.position = Vector2(MARGIN, 10)
	add_child(_hint)


func _ready() -> void:
	_set_open(false)


func open() -> void:
	if visible:
		return
	_set_open(true)
	Playtest.return_pc()


func close() -> void:
	if visible:
		_set_open(false)
		Playtest.leave_pc()
		closed.emit()


func _process(_delta: float) -> void:
	_hint.visible = not Web.close_locked
	if visible and not Web.close_locked and Input.is_action_just_pressed(&"ui_cancel"):
		close()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey:
		viewport.push_input(event)
		get_viewport().set_input_as_handled()


func _forward_mouse(event: InputEvent) -> void:
	if not event is InputEventMouse or _display.size.x <= 0.0 or _display.size.y <= 0.0:
		return
	var scale := Vector2(viewport.size) / _display.size
	viewport.push_input(event.xformed_by(Transform2D.IDENTITY.scaled(scale)), true)
	_display.accept_event()


func _set_open(value: bool) -> void:
	visible = value
	get_tree().paused = value
