extends Control

## 轻量矢量图标：不依赖第三方插件，用 _draw 画统一笔触的线性图标。
## 所有图标按 24×24 网格设计，尺寸由控件大小缩放。

var kind := "home"
var color := Color("#1E2925")
var stroke := 2.0
var fill_alpha := 0.0


func setup(icon_kind: String, icon_color: Color, icon_stroke := 2.0) -> void:
	kind = icon_kind
	color = icon_color
	stroke = icon_stroke
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 1.0:
		side = 24.0
	var u := side / 24.0
	var ox := (size.x - side) * 0.5
	var oy := (size.y - side) * 0.5
	var c := Vector2(ox + 12.0 * u, oy + 12.0 * u)
	var line := maxf(1.0, stroke * u / 2.0)

	match kind:
		"home":
			var pts := PackedVector2Array([
				Vector2(ox + 3.5 * u, oy + 10.5 * u),
				Vector2(ox + 12 * u, oy + 3.5 * u),
				Vector2(ox + 20.5 * u, oy + 10.5 * u),
				Vector2(ox + 19 * u, oy + 20.5 * u),
				Vector2(ox + 5 * u, oy + 20.5 * u),
				Vector2(ox + 3.5 * u, oy + 10.5 * u),
			])
			draw_polyline(pts, color, line, true)
			draw_line(Vector2(ox + 9 * u, oy + 20.5 * u), Vector2(ox + 9 * u, oy + 14 * u), color, line, true)
			draw_line(Vector2(ox + 15 * u, oy + 20.5 * u), Vector2(ox + 15 * u, oy + 14 * u), color, line, true)
		"chat":
			var r := Rect2(ox + 3.5 * u, oy + 4.5 * u, 17 * u, 12 * u)
			draw_rect(r, color, false, line)
			draw_polyline(PackedVector2Array([
				Vector2(ox + 8 * u, oy + 16.5 * u),
				Vector2(ox + 7 * u, oy + 21 * u),
				Vector2(ox + 13 * u, oy + 16.5 * u),
			]), color, line, true)
			draw_line(Vector2(ox + 7 * u, oy + 9.5 * u), Vector2(ox + 17 * u, oy + 9.5 * u), color, line * 0.8, true)
		"record":
			draw_rect(Rect2(ox + 4 * u, oy + 4 * u, 16 * u, 16 * u), color, false, line)
			draw_line(Vector2(ox + 7 * u, oy + 9 * u), Vector2(ox + 17 * u, oy + 9 * u), color, line * 0.8, true)
			draw_line(Vector2(ox + 7 * u, oy + 13 * u), Vector2(ox + 17 * u, oy + 13 * u), color, line * 0.8, true)
			draw_line(Vector2(ox + 7 * u, oy + 17 * u), Vector2(ox + 14 * u, oy + 17 * u), color, line * 0.8, true)
		"user":
			draw_circle(Vector2(ox + 12 * u, oy + 8 * u), 3.8 * u, color, false, line)
			draw_arc(Vector2(ox + 12 * u, oy + 20 * u), 7.0 * u, PI, TAU, 24, color, line, true)
		"heart":
			var pts2 := PackedVector2Array([
				Vector2(ox + 12 * u, oy + 20 * u),
				Vector2(ox + 4.5 * u, oy + 12 * u),
				Vector2(ox + 5.5 * u, oy + 7 * u),
				Vector2(ox + 9 * u, oy + 5.5 * u),
				Vector2(ox + 12 * u, oy + 8 * u),
				Vector2(ox + 15 * u, oy + 5.5 * u),
				Vector2(ox + 18.5 * u, oy + 7 * u),
				Vector2(ox + 19.5 * u, oy + 12 * u),
				Vector2(ox + 12 * u, oy + 20 * u),
			])
			draw_polyline(pts2, color, line, true)
			if fill_alpha > 0.0:
				var fc := color
				fc.a = fill_alpha
				draw_colored_polygon(pts2, fc)
		"settings":
			for i in range(3):
				var yy := (7.0 + float(i) * 5.0) * u
				draw_line(Vector2(3.5 * u, yy), Vector2(20.5 * u, yy), color, line, true)
			draw_circle(Vector2(15.0 * u, 7.0 * u), 2.0 * u, color)
			draw_circle(Vector2(8.5 * u, 12.0 * u), 2.0 * u, color)
			draw_circle(Vector2(16.0 * u, 17.0 * u), 2.0 * u, color)
		"search":
			draw_arc(c + Vector2(-1.5, -1.5) * u, 5.0 * u, 0.0, TAU, 24, color, line, true)
			draw_line(c + Vector2(2.5, 2.5) * u, c + Vector2(8.0, 8.0) * u, color, line, true)
		"play":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-4.5, -7.0) * u,
				c + Vector2(-4.5, 7.0) * u,
				c + Vector2(7.0, 0.0) * u,
			]), color)
		"pause":
			draw_rect(Rect2(c + Vector2(-6, -7) * u, Vector2(3.6, 14) * u), color)
			draw_rect(Rect2(c + Vector2(2.4, -7) * u, Vector2(3.6, 14) * u), color)
		"back":
			draw_polyline(PackedVector2Array([
				c + Vector2(3.5, -7.5) * u,
				c + Vector2(-4.5, 0) * u,
				c + Vector2(3.5, 7.5) * u,
			]), color, line + 0.4 * u, true)
		"send":
			draw_line(c + Vector2(-8, 7) * u, c + Vector2(8, -7) * u, color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(8, -7) * u,
				c + Vector2(3.5, -7.5) * u,
				c + Vector2(7, -2) * u,
			]), color, line, true)
		"music":
			draw_line(c + Vector2(5.5, -8) * u, c + Vector2(5.5, 5.5) * u, color, line, true)
			draw_line(c + Vector2(5.5, -8) * u, c + Vector2(9.5, -6.5) * u, color, line, true)
			draw_circle(c + Vector2(2.0, 6.5) * u, 2.8 * u, color, false, line)
		"sparkle":
			draw_polyline(PackedVector2Array([
				c + Vector2(0, -9) * u,
				c + Vector2(2.5, -2.5) * u,
				c + Vector2(9, 0) * u,
				c + Vector2(2.5, 2.5) * u,
				c + Vector2(0, 9) * u,
				c + Vector2(-2.5, 2.5) * u,
				c + Vector2(-9, 0) * u,
				c + Vector2(-2.5, -2.5) * u,
				c + Vector2(0, -9) * u,
			]), color, line, true)
		"hand":
			draw_arc(c + Vector2(0, 1) * u, 6.0 * u, -PI * 0.2, PI * 1.2, 18, color, line, true)
			draw_line(c + Vector2(-6, 4) * u, c + Vector2(-8, -2) * u, color, line, true)
			draw_line(c + Vector2(-3, 1) * u, c + Vector2(-4, -7) * u, color, line, true)
			draw_line(c + Vector2(0, 0) * u, c + Vector2(0, -8.5) * u, color, line, true)
			draw_line(c + Vector2(3, 1) * u, c + Vector2(4, -6) * u, color, line, true)
		"leaf":
			draw_polyline(PackedVector2Array([
				c + Vector2(-7, 7) * u,
				c + Vector2(-2, -7) * u,
				c + Vector2(6, -4) * u,
				c + Vector2(2, 5) * u,
				c + Vector2(-7, 7) * u,
			]), color, line, true)
			draw_line(c + Vector2(-7, 7) * u, c + Vector2(5, -2) * u, color, line, true)
		"moon":
			draw_arc(c + Vector2(1, 0) * u, 8.0 * u, -PI * 0.55, PI * 0.55, 22, color, line, true)
			draw_line(c + Vector2(-4, -7) * u, c + Vector2(-4, 7) * u, color, line, true)
		"plus":
			draw_line(c + Vector2(-8, 0) * u, c + Vector2(8, 0) * u, color, line, true)
			draw_line(c + Vector2(0, -8) * u, c + Vector2(0, 8) * u, color, line, true)
		"more":
			for i in range(3):
				draw_circle(c + Vector2(-6 + i * 6, 0) * u, 1.2 * u, color)
		"chevron":
			draw_polyline(PackedVector2Array([
				c + Vector2(-3, -6) * u,
				c + Vector2(3, 0) * u,
				c + Vector2(-3, 6) * u,
			]), color, line, true)
		"mic":
			draw_rect(Rect2(c + Vector2(-3.5, -9) * u, Vector2(7, 11) * u), color, false, line)
			draw_arc(c + Vector2(0, 1) * u, 5.5 * u, 0.0, PI, 18, color, line, true)
			draw_line(c + Vector2(0, 6.5) * u, c + Vector2(0, 9.5) * u, color, line, true)
		"bell":
			draw_arc(c + Vector2(0, -1) * u, 5.0 * u, PI, TAU, 18, color, line, true)
			draw_line(c + Vector2(-5, -1) * u, c + Vector2(-6, 5) * u, color, line, true)
			draw_line(c + Vector2(5, -1) * u, c + Vector2(6, 5) * u, color, line, true)
			draw_line(c + Vector2(-6, 5) * u, c + Vector2(6, 5) * u, color, line, true)
			draw_circle(c + Vector2(0, 7) * u, 1.2 * u, color)
		"lock":
			draw_rect(Rect2(c + Vector2(-6, -1) * u, Vector2(12, 9) * u), color, false, line)
			draw_arc(c + Vector2(0, -1) * u, 4.0 * u, PI, TAU, 16, color, line, true)
			draw_circle(c + Vector2(0, 3.5) * u, 1.2 * u, color)
		"arrow":
			draw_line(c + Vector2(-6, 0) * u, c + Vector2(6, 0) * u, color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(3, -3) * u,
				c + Vector2(6, 0) * u,
				c + Vector2(3, 3) * u,
			]), color, line, true)
		"close":
			draw_line(c + Vector2(-6, -6) * u, c + Vector2(6, 6) * u, color, line, true)
			draw_line(c + Vector2(6, -6) * u, c + Vector2(-6, 6) * u, color, line, true)
		"shop":
			draw_polyline(PackedVector2Array([
				c + Vector2(-8, 2) * u, c + Vector2(-6, 8) * u,
				c + Vector2(6, 8) * u, c + Vector2(8, 2) * u,
			]), color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-8, 2) * u, c + Vector2(-5, -6) * u,
				c + Vector2(5, -6) * u, c + Vector2(8, 2) * u,
			]), color, line, true)
			draw_line(c + Vector2(-4, 2) * u, c + Vector2(-4, 8) * u, color, line * 0.8, true)
			draw_line(c + Vector2(4, 2) * u, c + Vector2(4, 8) * u, color, line * 0.8, true)
		"coin":
			draw_circle(c, 8.0 * u, color, false, line)
			draw_circle(c, 5.6 * u, color, false, line * 0.65)
			draw_line(c + Vector2(-2, -3) * u, c + Vector2(2, -3) * u, color, line * 0.8, true)
			draw_line(c + Vector2(0, -3) * u, c + Vector2(0, 3) * u, color, line * 0.8, true)
			draw_line(c + Vector2(-2, 3) * u, c + Vector2(2, 3) * u, color, line * 0.8, true)
		"calendar":
			draw_rect(Rect2(c + Vector2(-7, -5) * u, Vector2(14, 12) * u), color, false, line)
			draw_line(c + Vector2(-7, -1) * u, c + Vector2(7, -1) * u, color, line * 0.8, true)
			for i in range(3):
				draw_line(c + Vector2(-3 + i * 3, 2) * u, c + Vector2(-3 + i * 3, 6) * u, color, line * 0.65, true)
			draw_line(c + Vector2(-4, -8) * u, c + Vector2(-4, -5) * u, color, line, true)
			draw_line(c + Vector2(4, -8) * u, c + Vector2(4, -5) * u, color, line, true)
		"medal":
			draw_circle(c + Vector2(0, -3) * u, 6.0 * u, color, false, line)
			draw_line(c + Vector2(-4, 3) * u, c + Vector2(-7, 9) * u, color, line, true)
			draw_line(c + Vector2(4, 3) * u, c + Vector2(7, 9) * u, color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-4, 3) * u, c + Vector2(0, 6) * u, c + Vector2(4, 3) * u,
			]), color, line * 0.8, true)
		"image":
			draw_rect(Rect2(c + Vector2(-8, -7) * u, Vector2(16, 14) * u), color, false, line)
			draw_circle(c + Vector2(-3, -3) * u, 1.5 * u, color)
			draw_polyline(PackedVector2Array([
				c + Vector2(-7, 6) * u, c + Vector2(-1, 0) * u,
				c + Vector2(3, 3) * u, c + Vector2(7, -2) * u, c + Vector2(7, 6) * u,
			]), color, line, true)
		"dice":
			draw_rect(Rect2(c + Vector2(-7, -7) * u, Vector2(14, 14) * u), color, false, line)
			for p in [Vector2(-4, -4), Vector2(0, 0), Vector2(4, 4), Vector2(-4, 4), Vector2(4, -4)]:
				draw_circle(c + p * u, 1.2 * u, color)
		"download":
			draw_line(c + Vector2(0, -8) * u, c + Vector2(0, 3) * u, color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-4, 0) * u, c + Vector2(0, 4) * u, c + Vector2(4, 0) * u,
			]), color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-8, 7) * u, c + Vector2(-8, 9) * u,
				c + Vector2(8, 9) * u, c + Vector2(8, 7) * u,
			]), color, line, true)
		"queue":
			for i in range(3):
				draw_line(c + Vector2(-6, -5 + i * 5) * u, c + Vector2(2, -5 + i * 5) * u, color, line, true)
				draw_circle(c + Vector2(6, -5 + i * 5) * u, 1.3 * u, color)
		"camera":
			draw_rect(Rect2(c + Vector2(-8, -5) * u, Vector2(16, 11) * u), color, false, line)
			draw_rect(Rect2(c + Vector2(-3, -8) * u, Vector2(6, 3) * u), color, false, line)
			draw_circle(c + Vector2(0, 0) * u, 3.8 * u, color, false, line)
		"diary":
			draw_rect(Rect2(c + Vector2(-6, -8) * u, Vector2(13, 16) * u), color, false, line)
			draw_line(c + Vector2(-6, -6) * u, c + Vector2(-8, -6) * u, color, line, true)
			draw_line(c + Vector2(-6, 5) * u, c + Vector2(-8, 5) * u, color, line, true)
			for i in range(3):
				draw_line(c + Vector2(-3, 1 + i * 4) * u, c + Vector2(4, 1 + i * 4) * u, color, line * 0.7, true)
		"tag":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-8, -2) * u, c + Vector2(-3, -8) * u,
				c + Vector2(8, -8) * u, c + Vector2(8, 2) * u,
				c + Vector2(1, 8) * u, c + Vector2(-8, 2) * u,
			]), Color(color.r, color.g, color.b, 0.15))
			draw_polyline(PackedVector2Array([
				c + Vector2(-8, -2) * u, c + Vector2(-3, -8) * u,
				c + Vector2(8, -8) * u, c + Vector2(8, 2) * u,
				c + Vector2(1, 8) * u, c + Vector2(-8, 2) * u,
			]), color, line, true)
			draw_circle(c + Vector2(4, -4) * u, 1.4 * u, color)
		"volume":
			draw_polyline(PackedVector2Array([
				c + Vector2(-7, -3) * u, c + Vector2(-3, -3) * u,
				c + Vector2(2, -7) * u, c + Vector2(2, 7) * u, c + Vector2(-3, 3) * u, c + Vector2(-7, 3) * u,
			]), color, line, true)
			draw_arc(c + Vector2(2, 0) * u, 5.0 * u, -PI * 0.45, PI * 0.45, 12, color, line * 0.8, true)
			draw_arc(c + Vector2(2, 0) * u, 8.0 * u, -PI * 0.45, PI * 0.45, 14, color, line * 0.7, true)
		"check":
			draw_polyline(PackedVector2Array([
				c + Vector2(-7, 0) * u, c + Vector2(-2, 5) * u, c + Vector2(7, -6) * u,
			]), color, line + 0.3 * u, true)
		"refresh":
			draw_arc(c, 7.0 * u, -PI * 0.2, PI * 1.25, 18, color, line, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(5, -8) * u, c + Vector2(7, -4) * u, c + Vector2(3, -3) * u,
			]), color, line, true)


func set_color(icon_color: Color) -> void:
	color = icon_color
	queue_redraw()
