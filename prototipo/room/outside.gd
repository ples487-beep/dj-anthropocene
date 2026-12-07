extends MeshInstance3D

func _ready():
	var vp: SubViewport = $windowvideo
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	material_override = mat
