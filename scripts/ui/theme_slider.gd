extends Control
## 主题滑动条：从左到右连续混合「草莓 → 奶油 → 黄昏 → 深夜」
signal value_changed(v: float)

var value := 0.0
var dragging := false
const BAR_H := 12.0
const PAD := 10.0
const KNOB_R := 10.0

func _ready() -> void:
	custom_minimum_size = Vector2(330, 32)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func set_value(v: float, notify := false) -> void:
	value = clampf(v, 0.0, 1.0)
	queue_redraw()
	if notify:
		value_changed.emit(value)

func _track_color(t: float) -> Color:
	if t < 0.48:
		return Color("ffb4ca").lerp(Color("f6ddc2"), t / 0.48)
	if t < 0.60:
		return Color("f6ddc2").lerp(Color("f4c3b0"), (t - 0.48) / 0.12)
	if t < 0.78:
		return Color("f4c3b0").lerp(Color("8c6f80"), (t - 0.60) / 0.18)
	return Color("8c6f80").lerp(Color("2b3240"), (t - 0.78) / 0.22)

func _draw() -> void:
	var cy := size.y * 0.5
	var bar := Rect2(PAD, cy - BAR_H * 0.5, maxf(1.0, size.x - PAD * 2.0), BAR_H)
	var n := 72
	var step := bar.size.x / float(n)
	for i in n:
		var t := float(i) / float(n - 1)
		draw_rect(Rect2(bar.position.x + step * i, bar.position.y, step + 1.0, bar.size.y), _track_color(t))
	draw_circle(Vector2(bar.position.x, cy), BAR_H * 0.5, _track_color(0.0))
	draw_circle(Vector2(bar.end.x, cy), BAR_H * 0.5, _track_color(1.0))
	# 细细的高光，让滑轨像糖果玻璃
	draw_rect(Rect2(bar.position.x + 2.0, bar.position.y + 1.5, bar.size.x - 4.0, 2.0), Color(1, 1, 1, 0.30))
	for stop in [0.0, 0.48, 0.60, 0.78, 1.0]:
		var sx := bar.position.x + 4.0 + float(stop) * (bar.size.x - 8.0)
		draw_circle(Vector2(sx, cy), 1.8, Color(1, 1, 1, 0.55))
	var kx := bar.position.x + 4.0 + value * (bar.size.x - 8.0)
	draw_circle(Vector2(kx, cy + 2.0), KNOB_R + 2.0, Color(0.35, 0.20, 0.28, 0.22))
	draw_circle(Vector2(kx, cy), KNOB_R, Color(1, 1, 1, 0.98))
	draw_circle(Vector2(kx, cy), KNOB_R - 4.0, _track_color(value))
	draw_circle(Vector2(kx - 3.0, cy - 3.0), 2.4, Color(1, 1, 1, 0.88))

func _update_from_x(x: float) -> void:
	var left := PAD + 4.0
	var right := size.x - PAD - 4.0
	value = clampf((x - left) / maxf(1.0, right - left), 0.0, 1.0)
	queue_redraw()
	value_changed.emit(value)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			_update_from_x(event.position.x)
			accept_event()
		else:
			dragging = false
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		_update_from_x(event.position.x)
		accept_event()
