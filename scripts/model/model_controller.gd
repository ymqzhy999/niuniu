extends RefCounted
## 牛牛被子模型的创建与睡姿摆放。
## 主脚本只负责把它挂到 Rig 下，具体模型、兜底材质和变换都在这里。

const NiuModelMaterial = preload("res://scripts/model/model_material.gd")

const QUILT_POS := Vector3(0, -0.49, 0.82)
const QUILT_ROT := Vector3(85, 0, 0)
const QUILT_SCALE := Vector3(0.68, 0.18, 0.45)

# 被子模型是折叠毯，平放时下摆和上沿一样宽，看起来像一块板。
# 这里只把网格顶点沿 X 做很轻的 A 字收放：上沿 0.88、下摆 1.12。
# 不碰 UV / 材质，所以白色包边会跟着顶点一起走，不会被裁掉。
const QUILT_LOCAL_Z_MIN := -0.951696
const QUILT_LOCAL_Z_MAX := 0.951696
const QUILT_TOP_W := 0.88
const QUILT_BOTTOM_W := 1.12

static func create_quilt() -> Node3D:
	var q: Node3D = null
	var packed := load("res://assets/quilt.glb") as PackedScene
	if packed != null:
		q = packed.instantiate() as Node3D
	if q == null:
		var cm := SphereMesh.new()
		cm.radius = 0.80
		cm.height = 1.60
		cm.radial_segments = 48
		cm.rings = 24
		var fallback := MeshInstance3D.new()
		fallback.mesh = cm
		fallback.material_override = NiuModelMaterial.fallback_quilt_material()
		q = fallback
	else:
		_flare_quilt_meshes(q)
	q.name = "QuiltModel"
	q.position = QUILT_POS
	q.rotation_degrees = QUILT_ROT
	q.scale = QUILT_SCALE
	q.visible = false
	NiuModelMaterial.disable_mesh_shadows(q)
	return q

static func _flare_quilt_meshes(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.mesh = _flare_mesh(mi.mesh)

static func _flare_mesh(src: Mesh) -> Mesh:
	var out := ArrayMesh.new()
	var count := src.get_surface_count()
	for s in count:
		var arrays: Array = src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			var v := verts[i]
			var t := clampf((v.z - QUILT_LOCAL_Z_MIN) / (QUILT_LOCAL_Z_MAX - QUILT_LOCAL_Z_MIN), 0.0, 1.0)
			var w := lerpf(QUILT_TOP_W, QUILT_BOTTOM_W, t)
			v.x *= w
			verts[i] = v
		arrays[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, src.surface_get_material(s))
	return out

static func apply_sleep(q: Node3D, lie: float) -> void:
	if q == null:
		return
	q.visible = lie > 0.25
	q.position = Vector3(QUILT_POS.x, QUILT_POS.y - 0.012 * lie, QUILT_POS.z + 0.03 * lie)
	q.rotation_degrees = Vector3(QUILT_ROT.x + 0.8 * lie, QUILT_ROT.y, QUILT_ROT.z)
	q.scale = QUILT_SCALE
