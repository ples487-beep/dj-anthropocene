class_name FlagTexture
extends Node

@export var target: GeometryInstance3D
@export var base: Texture2D
@export var flags: Array[StringName]
@export var textures: Array[Texture2D]


func _ready() -> void:
	Story.flag_changed.connect(func(_flag: StringName, _value: bool) -> void: _apply())
	_apply()


func _apply() -> void:
	var material := target.material_override as StandardMaterial3D if target else null
	if not material:
		return
	var texture := base
	for index in mini(flags.size(), textures.size()):
		if Story.has_flag(flags[index]):
			texture = textures[index]
	material.albedo_texture = texture
