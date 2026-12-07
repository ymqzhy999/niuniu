extends SkeletonModifier3D
## 唱歌时让牛牛轻轻摇头：在骨骼动画【之后】叠加，所以动画轨不会把它顶掉。
## 用法：挂到 Skeleton3D 下，bone 指到 neck，主程序每帧更新 phase / strength。

var bone := -1
var strength := 0.0        # 0 = 不动，1 = 正常幅度
var phase := 0.0
var amp_side := 3.6        # 左右歪头（度）
var amp_nod := 1.8         # 点头（度）

var _last := Quaternion.IDENTITY

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or bone < 0:
		return
	# 先把上一帧加的这点转回去，拿到"动画原本的姿势"
	var base := sk.get_bone_pose_rotation(bone) * _last.inverse()
	if strength <= 0.001:
		_last = Quaternion.IDENTITY
		sk.set_bone_pose_rotation(bone, base)
		return
	var s := sin(phase) * strength
	var q := Quaternion(Vector3(0, 0, 1), deg_to_rad(amp_side * s))
	q = q * Quaternion(Vector3(1, 0, 0), deg_to_rad(amp_nod * sin(phase * 2.0) * strength))
	_last = q
	sk.set_bone_pose_rotation(bone, base * q)
