class_name FlagVisibility
extends Node

@export var target: Node3D
@export var flag: StringName
@export var visible_when_set: bool = false
@export var wait_for_disengage: bool = true


func _ready() -> void:
	if target:
		target.visible = _wanted()


func _process(_delta: float) -> void:
	if not target or target.visible == _wanted():
		return
	if wait_for_disengage and Interactable.current:
		return
	target.visible = _wanted()


func _wanted() -> bool:
	return Story.has_flag(flag) == visible_when_set
