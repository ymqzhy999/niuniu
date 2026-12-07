extends RefCounted
## 主窗口被编辑器内嵌（Game Embed）时，移动/缩放/置顶都会刷红字。
## 用"移动后回读"探测：_setup_window 设完位置、等一帧后比较实际位置，
## 不一致就说明窗口被嵌进编辑器、移动不生效，此后跳过所有主窗口 set_*。

static var embedded := false
static var detected := false
static var pending_target := Vector2i.ZERO

static func set_position(p: Vector2i) -> void:
	if not detected:
		pending_target = p
	if embedded:
		return
	DisplayServer.window_set_position(p)

static func set_size(s: Vector2i) -> void:
	if embedded:
		return
	DisplayServer.window_set_size(s)

static func set_flag(flag: int, on: bool) -> void:
	if embedded:
		return
	DisplayServer.window_set_flag(flag, on)

## _setup_window 之后等一帧调用一次，判定是否为内嵌运行
static func settle() -> void:
	if detected:
		return
	detected = true
	embedded = DisplayServer.window_get_position() != pending_target
	print("[窗口] 运行模式：", "内嵌（静态预览，跳过主窗口移动/缩放/置顶）" if embedded else "普通窗口")
