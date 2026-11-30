class_name FollowShot
extends CameraShot

@export var target_group: StringName = &"player"
@export var offset: Vector3 = Vector3(0.0, 2.3, -2.9)
@export var look_offset: Vector3 = Vector3(0.0, 0.5, 0.9)
@export var bounds_min: Vector3 = Vector3(-1.3, 1.5, -2.85)
@export var bounds_max: Vector3 = Vector3(3.4, 4.2, 4.1)
@export_range(0.1, 20.0, 0.1) var follow_speed: float = 3.0
@export_range(0.1, 20.0, 0.1) var look_speed: float = 5.0

var _focus: Vector3


func _ready() -> void:
	snap.call_deferred()


func snap() -> void:
	var target := _target()
	if not target:
		return
	global_position = _desired_position(target)
	_focus = target.global_position + look_offset
	_aim()


func _process(delta: float) -> void:
	var target := _target()
	if not target:
		return
	global_position = global_position.lerp(_desired_position(target), 1.0 - exp(-follow_speed * delta))
	_focus = _focus.lerp(target.global_position + look_offset, 1.0 - exp(-look_speed * delta))
	_aim()


func _desired_position(target: Node3D) -> Vector3:
	return (target.global_position + offset).clamp(bounds_min, bounds_max)


func _aim() -> void:
	if not global_position.is_equal_approx(_focus):
		look_at(_focus, Vector3.UP)


func _target() -> Node3D:
	return get_tree().get_first_node_in_group(target_group) as Node3D
