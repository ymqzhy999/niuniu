extends RefCounted
## 模型材质/阴影的纯配置。

static func fallback_quilt_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.80)
	mat.roughness = 0.96
	mat.metallic = 0.0
	return mat

static func disable_mesh_shadows(root: Node) -> void:
	if root == null:
		return
	for c in root.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
