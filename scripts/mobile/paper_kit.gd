class_name PaperKit
extends RefCounted
## 折纸组件库（纯 GDScript 绘制，不依赖任何贴图）
## 关键点：折角是“露出底纸 + 翻起的纸背 + 折痕线”三层几何，
## 不是右上角贴一个三角形；其余控件都沿用同一组纸色。

const DESK := Color("EFE8DA")
const SHEET := Color("F6F1E7")
const CARD := Color("FFFCF4")
const CREASE := Color("DED2BC")
const EDGE := Color("CFC0A6")
const INK := Color("3A332A")
const INK_2 := Color("6F6555")
const CLAY := Color("C97B4A")
const APRICOT := Color("E8B98A")
const SAGE := Color("A8C5A2")
const MIST := Color("93AFC4")
const ROSE := Color("D9A5A0")


## 纸张底样式：1px 纸边 + 下投影；所有卡片/纸片共用，避免一片一个样。
static func paper_style(bg: Color = CARD, radius: int = 18, shadow: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(1)
	sb.border_color = EDGE
	sb.corner_detail = 6
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	if shadow > 0:
		sb.shadow_color = Color(0.23, 0.18, 0.11, 0.13)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


## 纸卡：Panel（不是 PanelContainer），这样折角可以自由挂在右上角。
## 内容加到 body_of(card) 里。
static func card(bg: Color = CARD, radius: int = 18, shadow: int = 10) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", paper_style(bg, radius, shadow))
	var body := MarginContainer.new()
	body.name = "Body"
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_constant_override("margin_left", 16)
	body.add_theme_constant_override("margin_right", 16)
	body.add_theme_constant_override("margin_top", 14)
	body.add_theme_constant_override("margin_bottom", 14)
	p.add_child(body)
	return p


static func body_of(p: Panel) -> MarginContainer:
	return p.get_node("Body") as MarginContainer


## 整页纸底：桌面色 + 颗粒层；页面内容叠在它上面。
static func page(bg: Color = SHEET) -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := ColorRect.new()
	r.color = bg
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	p.add_child(grain())
	return p


static func grain(strength := 0.05) -> ColorRect:
	var g := ColorRect.new()
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.color = Color(1, 1, 1, 1)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = GRAIN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("strength", strength)
	g.material = m
	return g


## 折角：贴到任意非容器 Control（Panel / Control）的右上角。
## host 必须是 Panel 或 Control；PanelContainer 会重排子节点，不能用。
static func fold(host: Control, s := 22.0) -> Control:
	var f := Fold.new(s)
	f.name = "Fold"
	f.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	f.offset_left = -s
	f.offset_top = 0.0
	f.offset_right = 0.0
	f.offset_bottom = s
	host.add_child(f)
	return f


## 纸胶带：旋转 -3° 左右，压在卡片角上。
static func tape(host: Control, w := 104.0, h := 26.0, angle := -4.0) -> Control:
	var t := Tape.new(w, h, angle)
	host.add_child(t)
	return t


## 印章：圆角双线小章，转 -6°，用来盖日期/第 N 天。
static func stamp(text: String, color: Color = CLAY, angle := -6.0) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color, 0.10)
	sb.border_color = color
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.rotation_degrees = angle
	p.resized.connect(func(): p.pivot_offset = p.size * 0.5)
	return p


## 书签导航：底部一个纸书签，选中时“抽出”2px。
static func bookmark(text: String) -> Button:
	var b := Bookmark.new(text)
	return b


class Fold extends Control:
	var s := 22.0
	var under := Color("E7DCC7")
	var face := Color("FFFDF7")

	func _init(size_px := 22.0) -> void:
		s = size_px
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(s, s)

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var d := minf(s, minf(w, h))
		if d < 6.0:
			return
		# 1. 折下去后露出的底纸（桌面色）
		draw_colored_polygon(
			PackedVector2Array([Vector2(w - d, 0), Vector2(w, 0), Vector2(w, d)]),
			under
		)
		# 2. 翻起来的纸背：左亮右暗，形成折面
		draw_polygon(
			PackedVector2Array([Vector2(w - d, 0), Vector2(w, d), Vector2(w - d, d)]),
			PackedColorArray([
				face.lightened(0.10),
				face.darkened(0.16),
				face.darkened(0.03),
			])
		)
		# 3. 折痕 + 左缘细高光
		draw_line(Vector2(w - d, 0), Vector2(w, d), Color(0.36, 0.29, 0.20, 0.30), 1.2, true)
		draw_line(Vector2(w - d, 0), Vector2(w - d, d), Color(0.36, 0.29, 0.20, 0.10), 1.0, true)


class Tape extends Control:
	var angle_deg := -4.0
	var strip := Color(0.98, 0.95, 0.88, 0.62)
	var w := 104.0
	var h := 26.0

	func _init(width := 104.0, height := 26.0, angle := -4.0) -> void:
		w = width
		h = height
		angle_deg = angle
		custom_minimum_size = Vector2(w, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		pivot_offset = Vector2(w * 0.5, h * 0.5)
		rotation_degrees = angle

	func _draw() -> void:
		var teeth := 5
		var pts := PackedVector2Array()
		# 上边
		for i in teeth + 1:
			pts.append(Vector2(w * float(i) / float(teeth), 0.0))
		# 右边撕口
		for i in 3:
			pts.append(Vector2(w - (3.0 if i % 2 == 0 else 0.0), h * float(i + 1) / 3.0))
		# 下边
		for i in teeth + 1:
			pts.append(Vector2(w - w * float(i) / float(teeth), h))
		# 左边撕口
		for i in 3:
			pts.append(Vector2(3.0 if i % 2 == 0 else 0.0, h - h * float(i + 1) / 3.0))
		draw_colored_polygon(pts, strip)
		draw_line(Vector2(2, 1.5), Vector2(w - 2, 1.5), Color(1, 1, 1, 0.55), 1.0)
		draw_line(Vector2(2, h - 1.0), Vector2(w - 2, h - 1.0), Color(0, 0, 0, 0.05), 1.0)


class Bookmark extends Button:
	var active := false
	var label: Label
	var paper := PaperKit.SHEET

	func _init(txt := "") -> void:
		text = ""
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for k in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(k, StyleBoxEmpty.new())
		label = Label.new()
		label.text = txt
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.offset_top = -4.0
		add_child(label)
		pressed.connect(queue_redraw)

	func set_active(v: bool) -> void:
		active = v
		label.add_theme_color_override("font_color", PaperKit.INK if v else PaperKit.INK_2)
		offset_top = -2.0 if v else 0.0
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var tip := 9.0
		var pts := PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w, h - tip),
			Vector2(w * 0.5, h), Vector2(0, h - tip),
		])
		draw_colored_polygon(pts, paper if active else paper.darkened(0.04))
		draw_line(Vector2(0, 1), Vector2(w, 1), Color(1, 1, 1, 0.55), 1.0)
		var outline := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[0]])
		draw_polyline(outline, Color(0.42, 0.34, 0.24, 0.20), 1.0, true)
		if active:
			draw_line(Vector2(10, 3), Vector2(w - 10, 3), PaperKit.CLAY, 2.0)


## 撕边纸片：挂一个 ColorRect，用这个 shader 把底边裁成锯齿，
## 并在撕口提亮，看起来像纸纤维。放在内容后面即可。
static func torn(paper_color: Color = SHEET, teeth := 30.0, depth := 0.05) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = TORN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("paper", paper_color)
	m.set_shader_parameter("teeth", teeth)
	m.set_shader_parameter("depth", depth)
	r.material = m
	return r


const GRAIN_SHADER := """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 0.2) = 0.05;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float n = h(floor(UV * vec2(1080.0, 1920.0)));
	COLOR.rgb *= 1.0 - strength * n;
}
"""


const TORN_SHADER := """
shader_type canvas_item;
uniform vec4 paper : source_color = vec4(0.965, 0.945, 0.906, 1.0);
uniform float teeth = 30.0;
uniform float depth = 0.05;
uniform float seed = 7.0;
float h(float x) { return fract(sin(x * 12.9898 + seed) * 43758.5453); }
void fragment() {
	float n = h(floor(UV.x * teeth));
	float edge = 1.0 - depth * (0.25 + 0.75 * n);
	float a = step(UV.y, edge);
	vec4 c = paper;
	float d = edge - UV.y;
	if (d < 0.012) {
		c.rgb = mix(c.rgb, vec3(1.0), 0.5);
	}
	COLOR = vec4(c.rgb, c.a * a);
}
"""
