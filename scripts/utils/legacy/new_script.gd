extends Node3D

@export var speed := 2.0 # 移动速度
@export var wander_radius := 2.0 # 漫游范围（改小一点，免得走出窗口）
var target_position: Vector3

func _ready():
	pick_new_target()

func _process(delta):
	var distance = global_position.distance_to(target_position)
	
	if distance > 0.1:
		# 朝目标移动
		var direction = (target_position - global_position).normalized()
		global_position += direction * speed * delta
		
		# 让牛牛面朝移动方向
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 5.0 * delta)
	else:
		# 到了目标点，停下休息 1-3 秒
		await get_tree().create_timer(randf_range(1.0, 3.0)).timeout
		pick_new_target()

func pick_new_target():
	# 在随机位置选一个新目标
	var random_x = randf_range(-wander_radius, wander_radius)
	var random_z = randf_range(-wander_radius, wander_radius)
	target_position = Vector3(random_x, global_position.y, random_z)
