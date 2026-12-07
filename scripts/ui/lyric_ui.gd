extends RefCounted

# 从 main.gd 整块搬出（2026-12-06），逻辑原样，不改行为。

static func build(host) -> void:
	host.little_win = Window.new()
	host.little_win.title = "桌面歌词"
	host.little_win.size = host.lyr_size
	host.little_win.min_size = Vector2i(host.LYR_MIN_W, host.LYR_MIN_H)
	host.little_win.unresizable = true
	host.little_win.borderless = true
	host.little_win.transparent = true
	host.little_win.always_on_top = true
	host.little_win.unfocusable = true   # 歌词窗永远不抢键盘焦点（拖动自己按鼠标位置算，不靠它收事件）
	host.little_win.visible = false
	host.little_win.close_requested.connect(func(): host._toggle_lyrics(false))
	host.add_child(host.little_win)

	# 整块透明接收层：只有文字，没有面板；按住可以拖着走
	host.lyr_root = Control.new()
	host.lyr_root.mouse_filter = Control.MOUSE_FILTER_STOP
	host.lyr_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.lyr_root.gui_input.connect(host._on_lyric_input)
	host.lyr_root.mouse_entered.connect(func(): host.lyr_hover = true)
	host.lyr_root.mouse_exited.connect(func(): host.lyr_hover = false)
	host.little_win.add_child(host.lyr_root)

	# 磨砂玻璃底：抓歌词背后的桌面画面，压暗去饱和，再套圆角+细白边
	host.lyr_glass = TextureRect.new()
	host.lyr_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.lyr_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.lyr_glass.stretch_mode = TextureRect.STRETCH_SCALE
	host.lyr_glass.visible = false
	var gsh := Shader.new()
	gsh.code = """
shader_type canvas_item;
uniform float rad = 40.0;
uniform vec2 sz = vec2(600.0, 150.0);
uniform vec4 mix_col : source_color = vec4(0.062, 0.072, 0.100, 1.0);
uniform float mix_amt = 0.26;
uniform float glass_a = 0.50;
void fragment() {
	vec2 p = UV * sz;
	vec2 q = abs(p - sz * 0.5) - (sz * 0.5 - vec2(rad));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - rad;
	float mask = smoothstep(1.4, -1.4, d);
	vec3 c = texture(TEXTURE, UV).rgb;
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(lum), 0.18);
	c = mix(c, mix_col.rgb, mix_amt);
	COLOR = vec4(c, mask * glass_a);
}
"""
	var gmat := ShaderMaterial.new()
	gmat.shader = gsh
	host.lyr_glass.material = gmat
	host.lyr_root.add_child(host.lyr_glass)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.lyr_root.add_child(v)

	host.lyr_prev = host._lyr_line(host.LYR_SIZE_NEAR, Color(1, 1, 1, 0.58))
	host.lyr_next = host._lyr_line(host.LYR_SIZE_NEAR, Color(1, 1, 1, 0.58))
	v.add_child(host.lyr_prev)

	# 当前句分两层：下层是纯黑投影（贴任何壁纸都读得清），上层是逐字点亮
	host.cur_box = Control.new()
	host.cur_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.cur_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.cur_box.custom_minimum_size = Vector2(0, int(host.LYR_SIZE_CUR * 1.5))
	v.add_child(host.cur_box)

	host.lyr_shadow = host._lyr_line(host.LYR_SIZE_CUR, Color(0, 0, 0, 0.62), false)
	host.lyr_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.lyr_shadow.offset_top += 3
	host.lyr_shadow.offset_bottom += 3
	host.cur_box.add_child(host.lyr_shadow)

	host.lyr_cur = host._lyr_line(host.LYR_SIZE_CUR, Color(1, 1, 1, 1.0), false)
	host.lyr_cur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.cur_box.add_child(host.lyr_cur)
	v.add_child(host.lyr_next)

	# 当前句「从左往右点亮」，跟 QQ 音乐桌面歌词一个意思
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float cut_x = -1.0;
uniform vec4 col_done : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 col_todo : source_color = vec4(0.70, 0.74, 0.84, 0.46);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec4 c = mix(col_todo, col_done, step(VERTEX.x, cut_x));
	COLOR = vec4(c.rgb, t.a * c.a);
}
"""
	host.lyr_mat = ShaderMaterial.new()
	host.lyr_mat.shader = sh
	host.lyr_cur.material = host.lyr_mat

	# 右下角缩放手柄：和 QQ 音乐桌面歌词一样，拖右下角改大小。
	host.lyr_resize_grip = Label.new()
	host.lyr_resize_grip.text = "◢"
	host.lyr_resize_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.lyr_resize_grip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.lyr_resize_grip.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	host.lyr_resize_grip.add_theme_font_override("font", host.ui_font)
	host.lyr_resize_grip.add_theme_font_size_override("font_size", 18)
	host.lyr_resize_grip.add_theme_color_override("font_color", Color(1, 1, 1, 0.78))
	host.lyr_resize_grip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	host.lyr_resize_grip.add_theme_constant_override("shadow_offset_x", 1)
	host.lyr_resize_grip.add_theme_constant_override("shadow_offset_y", 1)
	host.lyr_resize_grip.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host.lyr_resize_grip.size = Vector2(24, 24)
	host.lyr_root.add_child(host.lyr_resize_grip)

	# 锁定按钮：小圆钮，锁住后不能拖动/缩放；再点一下解锁。
	host.lyr_lock_btn = Button.new()
	host.lyr_lock_btn.text = "🔓"
	host.lyr_lock_btn.focus_mode = Control.FOCUS_NONE
	host.lyr_lock_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	host.lyr_lock_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	host.lyr_lock_btn.add_theme_font_override("font", host.ui_font)
	host.lyr_lock_btn.add_theme_font_size_override("font_size", 13)
	host.lyr_lock_btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	host.lyr_lock_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var lbs := StyleBoxFlat.new()
	lbs.bg_color = Color(0.05, 0.06, 0.09, 0.54)
	lbs.set_corner_radius_all(15)
	lbs.set_border_width_all(0)
	host.lyr_lock_btn.add_theme_stylebox_override("normal", lbs)
	var lbh := lbs.duplicate() as StyleBoxFlat
	lbh.bg_color = Color(0.12, 0.13, 0.18, 0.78)
	host.lyr_lock_btn.add_theme_stylebox_override("hover", lbh)
	host.lyr_lock_btn.add_theme_stylebox_override("pressed", lbh)
	host.lyr_lock_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	host.lyr_lock_btn.size = Vector2(28, 28)
	host.lyr_lock_btn.pressed.connect(host._toggle_lyric_lock)
	host.lyr_root.add_child(host.lyr_lock_btn)

	host._apply_lyric_scale()
	host._sync_lyric_lock_ui()
	host._apply_lyric_through()

