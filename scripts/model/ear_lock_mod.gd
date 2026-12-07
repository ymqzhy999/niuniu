extends SkeletonModifier3D
## 耳朵锁定：在骨骼动画之后执行，把耳朵固定在一个自然姿态。
## 不重置 bind pose —— 直接 reset 会把耳朵拧成竖直的；这里用 Idle 首帧的旋转。

var bone_l := -1
var bone_r := -1
var _fixed_l := Quaternion.IDENTITY
var _fixed_r := Quaternion.IDENTITY
var _captured := false
var _first_frame := -1

## 用 Idle 动画第一帧的耳朵姿态做锁定基准，而不是抓启动时正在播的 Wave。
## 启动时 Wave 会把耳朵甩到折叠/穿头的角度，直接抓第一帧会把那个坏姿势冻住。
func lock_to_animation(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	var anim: Animation = ap.get_animation("Idle")
	if anim == null:
		return
	var got_l := false
	var got_r := false
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		if anim.track_get_key_count(i) <= 0:
			continue
		var p := str(anim.track_get_path(i))
		if p.ends_with("ear.L"):
			_fixed_l = anim.track_get_key_value(i, 0)
			got_l = true
		elif p.ends_with("ear.R"):
			_fixed_r = anim.track_get_key_value(i, 0)
			got_r = true
	if got_l and got_r:
		_captured = true


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if not _captured:
		# 等两帧，确保 AnimationPlayer 已经把首帧姿态写进骨骼，避免抓到 bind pose。
		if _first_frame < 0:
			_first_frame = Engine.get_process_frames()
		if Engine.get_process_frames() - _first_frame < 2:
			return
		if bone_l >= 0:
			_fixed_l = sk.get_bone_pose_rotation(bone_l)
		if bone_r >= 0:
			_fixed_r = sk.get_bone_pose_rotation(bone_r)
		_captured = true
	if bone_l >= 0:
		sk.set_bone_pose_rotation(bone_l, _fixed_l)
	if bone_r >= 0:
		sk.set_bone_pose_rotation(bone_r, _fixed_r)
