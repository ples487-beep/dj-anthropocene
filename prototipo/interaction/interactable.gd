class_name Interactable
extends Area3D

signal engaged
signal disengaged

static var current: Interactable

@export var prompt: String = "Interact"
@export var back_prompt: String = "Back"
@export var shot: CameraShot
@export var hold: bool = true
@export_multiline var lines: PackedStringArray
@export var requires_flag: StringName
@export var hidden_by_flag: StringName
@export var sets_flag: StringName
## Id used in the playtest log; defaults to the node name in lowercase.
@export var log_id: StringName
@export var logged: bool = true
@export var text_key: StringName
@export var gives_item: StringName
@export var requires_item: StringName


func _init() -> void:
	collision_layer = 0
	collision_mask = 2


func _ready() -> void:
	add_to_group(&"interactable")


func _exit_tree() -> void:
	if current == self:
		current = null


func is_available() -> bool:
	if not requires_flag.is_empty() and not Story.has_flag(requires_flag):
		return false
	if not hidden_by_flag.is_empty() and Story.has_flag(hidden_by_flag):
		return false
	if not requires_item.is_empty() and not Items.has(requires_item):
		return false
	return true


func get_lines() -> PackedStringArray:
	return lines if text_key.is_empty() else GameData.text(text_key)


func in_range() -> bool:
	return monitoring and is_available() and has_overlapping_bodies()


func is_engaged() -> bool:
	return current == self


func get_log_id() -> String:
	return String(log_id) if not log_id.is_empty() else String(name).to_lower()


func engage() -> void:
	if logged:
		Playtest.interact(get_log_id())
	if not sets_flag.is_empty():
		Story.set_flag(sets_flag)
	if not gives_item.is_empty():
		Items.add(gives_item)
	if not hold:
		engaged.emit()
		await Dialogue.say_lines(get_lines())
		return
	if current:
		current.disengage()
	current = self
	var camera := _camera()
	if camera and shot:
		camera.request(shot)
	get_tree().call_group(&"player", &"set_input_lock", &"interaction", true)
	engaged.emit()
	var text := get_lines()
	if text.is_empty():
		return
	if shot:
		await get_tree().create_timer(shot.blend_time).timeout
	if is_engaged():
		await Dialogue.say_lines(text)


func disengage() -> void:
	if current != self:
		return
	current = null
	var camera := _camera()
	if camera and shot:
		camera.release(shot)
	get_tree().call_group(&"player", &"set_input_lock", &"interaction", false)
	disengaged.emit()


func _camera() -> RoomCamera:
	return get_viewport().get_camera_3d() as RoomCamera
