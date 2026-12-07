class_name Computer
extends StaticBody3D

signal screen_closed
signal power_changed(powered: bool)

const DESKTOP_SCENE := preload("res://desktop.tscn")

@export var url: String = "res://sites/apocapedia/apocapedia/login.html"
@export var power_on_prompt: String = "Turn on computer"
@export var screen_mesh: MeshInstance3D
@export var screen_surface: int = 0

var powered: bool = true
var desktop: Desktop

var _viewport: SubViewport
var _screen: ComputerScreen
var _monitor: StandardMaterial3D
var _use_prompt: String

@onready var _interactable: Interactable = $InteractionArea


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = ComputerScreen.RESOLUTION
	_viewport.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_viewport)

	desktop = DESKTOP_SCENE.instantiate()
	desktop.home_url = url
	_viewport.add_child(desktop)

	_screen = ComputerScreen.new(_viewport)
	add_child(_screen)
	_screen.closed.connect(_interactable.disengage)
	_screen.closed.connect(screen_closed.emit)
	_interactable.engaged.connect(_on_engaged)
	_use_prompt = _interactable.prompt
	_interactable.logged = false  # logged as returnpc/leavepc instead
	add_to_group(&"computer")

	_monitor = StandardMaterial3D.new()
	_monitor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if screen_mesh:
		screen_mesh.set_surface_override_material(screen_surface, _monitor)
		$Screen.hide()
	else:
		$Screen.material_override = _monitor
	_apply_power()


func set_powered(value: bool) -> void:
	powered = value
	_interactable.prompt = _use_prompt if value else power_on_prompt
	if not value:
		desktop.shut_down()
		close_screen()
	_apply_power()
	power_changed.emit(value)


func is_screen_open() -> bool:
	return _screen.visible


func close_screen() -> void:
	_screen.close()
	_interactable.disengage()


func _apply_power() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if powered else SubViewport.UPDATE_DISABLED
	_monitor.albedo_texture = _viewport.get_texture() if powered else null
	_monitor.albedo_color = Color.WHITE if powered else Color(0.02, 0.02, 0.03)


func _on_engaged() -> void:
	if _interactable.shot:
		await get_tree().create_timer(_interactable.shot.blend_time).timeout
	if not _interactable.is_engaged():
		return
	if not powered:
		Playtest.restart_pc()
		set_powered(true)
		await get_tree().create_timer(0.6).timeout
	if _interactable.is_engaged() and powered:
		_screen.open()
