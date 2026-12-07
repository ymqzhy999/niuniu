extends CanvasLayer

## 牛牛 · Android 伴生版 v4「折纸牛牛」
## 纸感底、纸片卡、折角、纸胶带色；3D 模型始终由主场景持有，UI 只是覆盖层。
## 业务继续走 host / EventBus / 聊天 / 日记 / 表情 / 音乐 / 设置模块。

const NiuIcon = preload("res://scripts/mobile/ui_icon.gd")
const Tiers = preload("res://scripts/mobile/character_tiers.gd")
const StickerPrompts = preload("res://scripts/mobile/sticker_prompts.gd")

const PaperTheme = preload("res://scripts/mobile/paper_theme.gd")
# 所有纸片、墨色与折角颜色只从 PaperTheme 取，避免各页面各自定义色值。
# 小字号辅助文字按 WCAG AA 收紧：MUTED 5.7:1、SOFT 5.1:1、ACCENT 4.7:1（对纸白卡）。
const PAPER := PaperTheme.PAPER
const PAPER_DEEP := PaperTheme.PAPER_DEEP
const CARD := PaperTheme.CARD
const CARD_ALT := PaperTheme.CARD_ALT
const INK := PaperTheme.INK
const MUTED := PaperTheme.MUTED
const SOFT := PaperTheme.SOFT
const LINE := PaperTheme.LINE
const TAPE := PaperTheme.TAPE
const SAGE := PaperTheme.SAGE
const SAGE_DEEP := PaperTheme.SAGE_DEEP
const BLUE := PaperTheme.BLUE
const CLAY := PaperTheme.CLAY
const ACCENT := PaperTheme.ACCENT
const ACCENT_DEEP := PaperTheme.ACCENT_DEEP
const DANGER := PaperTheme.DANGER
const NIGHT := PaperTheme.NIGHT
const NIGHT_CARD := PaperTheme.NIGHT_CARD
const CREAM := PaperTheme.CREAM
const PAPER_BLUE := PaperTheme.PAPER_BLUE
const PAPER_SAGE := PaperTheme.PAPER_SAGE
const PAPER_CLAY := PaperTheme.PAPER_CLAY
const FOLD_BACK := PaperTheme.FOLD_BACK
const FOLD_FACE := PaperTheme.FOLD_FACE

const NAV_H := 66
const NAV_BOTTOM := 13
const SAFE_TOP := 30

var host
var root: Control
var font: Font
var font_bold: Font
var font_black: Font
var icon_tex: Texture2D

var affection: Node
var growth: Node
var shop: Node
var poke: Node
var make_diary: Node
var gallery: Node

var home_page: Control
var home_header: Control
var home_bottom: VBoxContainer
var home_status_label: Label
var home_mood_label: Label
var home_tier_label: Label
var home_coin_label: Label
var home_thought_label: Label
var home_relation_bar: ProgressBar
var home_satiety_bar: ProgressBar
var home_mood_bar: ProgressBar
var mini_player: PanelContainer
var mini_title: Label
var mini_sub: Label
var mini_play_btn: Button
var mini_play_icon: Control

var nav_panel: PanelContainer
var nav_items: Dictionary = {}
var nav_visible := true

var chat_page: Control
var chat_status: Label
var chat_box: VBoxContainer
var chat_scroll: ScrollContainer
var chat_input: LineEdit
var chat_send: Button
var chat_composer: PanelContainer
var chat_empty_note: Control
var chat_pic_row: HBoxContainer
var chat_pic_tex: TextureRect
var chat_pic_label: Label
var chat_sticker_panel: Panel
var chat_sticker_grid: GridContainer
var chat_sticker_status: Label
var chat_sticker_scroll_host: Control
var chat_sticker_busy := false
var chat_sticker_tiles: Dictionary = {}

var records_page: Control
var records_tabs_box: PanelContainer
var record_tab_buttons: Dictionary = {}
var diary_view: Control
var sticker_view: Control
var diary_list: VBoxContainer
var diary_status: Label
var sticker_grid: GridContainer
var sticker_prompt: LineEdit
var sticker_status: Label
var sticker_tiles: Dictionary = {}
var active_record_tab := "diary"

var profile_page: Control
var profile_scroll: ScrollContainer
var profile_stats_box: VBoxContainer
var profile_axes_box: VBoxContainer
var profile_stage_label: Label
var profile_trait_label: Label
var profile_ready_label: Label
var profile_mood_label: Label
var profile_days_label: Label
var set_model_now: Label
var set_status: Label
var set_api_key: LineEdit
var set_api_model: LineEdit
var set_agnes_key: LineEdit
var set_agnes_base: LineEdit
var set_agnes_text: LineEdit
var set_agnes_image: LineEdit
var set_log: RichTextLabel
var api_fields: VBoxContainer
var profile_volume: HSlider
var profile_music_status: Label
var notify_check: CheckButton
var poke_freq_box: HBoxContainer

var music_page: Control
var music_return_to := ""
var music_title: Label
var music_sub: Label
var music_status: Label
var music_progress: ProgressBar
var music_progress_track: Control
var music_progress_knob: Polygon2D
var music_cur: Label
var music_total: Label
var music_volume: HSlider
var music_search: LineEdit
var music_results: VBoxContainer
var music_results_scroll: ScrollContainer
var music_results_section: VBoxContainer
var music_queue_section: VBoxContainer
var music_local_section: VBoxContainer
var music_queue: VBoxContainer
var music_local: VBoxContainer
var music_tab := "results"
var music_tab_buttons: Dictionary = {}
var music_toggle_btn: Button
var music_toggle_icon: Control
var music_album_art: TextureRect
var music_needle: Line2D
var music_spin_tween: Tween
var music_favs: Dictionary = {}
var music_anim_name := ""
var music_anim_src := ""
var music_downloads: Dictionary = {}
var _music_dl_redraw := 0

var shop_page: Control
var shop_grid: GridContainer
var shop_balance: Label
var shop_hint: Label
var shop_cat_row: HBoxContainer
var shop_selected_detail: Label
var shop_feed_btn: Button
var shop_selected := ""
var shop_category := "全部"
var shop_feed_log: VBoxContainer
var shop_feed_log_box: PanelContainer

var signin_page: Control
var signin_grid: GridContainer
var signin_month: Label
var signin_streak: Label
var signin_status: Label
var signin_claim_btn: Button

var achievements_page: Control
var achievements_box: VBoxContainer

var diary_page: Control
var diary_page_list: VBoxContainer
var diary_page_status: Label
var diary_page_more_btn: Button
var diary_page_keys: Dictionary = {}
var diary_page_shown := 0

var gallery_page: Control
var gallery_grid: GridContainer
var gallery_status: Label
var gallery_mode := "view"
var gallery_selected := ""
var gallery_selected_actions: PanelContainer
var gallery_more_btn: Button
var gallery_tiles: Dictionary = {}
var gallery_shown := 0
var gallery_import_busy := false
var file_dlg: FileDialog

var toast_center: CenterContainer
var toast_panel: PanelContainer
var toast_label: Label
var toast_tween: Tween

var poke_banner: PanelContainer
var poke_label: Label

var preview_overlay: Control
var preview_tex: TextureRect
var preview_gallery_bar: PanelContainer
var preview_sticker_bar: PanelContainer
var preview_path := ""

var page_open := false
var current_page := ""
var page_stack: Array = []
var _last_back_ms := 0
var _last_keyboard_h := 0.0
var _last_home_thought := 0.0
var _last_profile_refresh := 0.0
var _last_shop_refresh := 0.0
var _shop_ui_cat := ""
var _shop_ui_selected := ""
var shop_scroll: ScrollContainer
var _shop_build_queue: Array = []
var _shop_build_cursor := 0
var _shop_build_gen := 0
var _shop_drag_y := 0.0
var _shop_drag_moved := false
var _last_diary_refresh := 0.0
var _ui_tick_acc := 0.0
var camera_tween: Tween
var _drag_last := Vector2.ZERO
var _drag_total := 0.0
var _drag_active := false
var _model_rest_tween: Tween
var _music_search_busy := false
var _music_results_data: Array = []
var _music_seen_keys: Dictionary = {}
var _music_build_queue: Array = []
var _music_build_cursor := 0
var _music_build_gen := 0
var _music_dl_rows: Dictionary = {}
var _sb_cache: Dictionary = {}
var _tex_cache: Dictionary = {}
var _sticker_recent: Array = []
var gallery_show_limit := 48
var diary_page_limit := 20


func setup(owner) -> void:
	host = owner
	layer = 20
	_build_fonts()
	icon_tex = load("res://assets/paper/app_icon.png") if ResourceLoader.exists("res://assets/paper/app_icon.png") else null
	_build_root()
	_ensure_modules()
	_build_home()
	_build_nav()
	_build_toast()
	_build_poke()
	_build_preview()

	host.chat_mode = "chat"
	host.chat_open = false
	host.chat_wanted_open = false
	# Android 上绝对不能让桌面 chat_win 露出来；它没有手机 UI，只剩顶部 X。
	if host.chat_win:
		host.chat_win.visible = false
	host.locked = true
	host.follow_mouse = false
	host.peek_on = false
	host.chat_font = font
	if OS.has_feature("mobile"):
		get_tree().quit_on_go_back = false
	if not EventBus.show_bubble.is_connected(show_toast):
		EventBus.show_bubble.connect(show_toast)
	if host.music:
		if not host.music.track_changed.is_connected(_on_music_track):
			host.music.track_changed.connect(_on_music_track)
		if not host.music.state_changed.is_connected(_on_music_state):
			host.music.state_changed.connect(_on_music_state)
		_on_music_track(host.music.cur_title, host.music.cur_artist)
		_on_music_state(host.music.is_playing())
	_show_home(false)
	_focus_camera("home")
	_update_home_copy()
	# 其余页面改为首次访问时再建：启动只付首页、导航和浮层的成本。
	# 不再每天自动生成一篇流水账；AI 日记改为手动「现在写一篇」。
	_stop_auto_diary()
	var preview_path_arg := ""
	var preview_wait := 2.8
	var preview_search := ""
	var preview_action := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mobile-open="):
			open_page(a.substr(14))
		elif a.begins_with("--mobile-shot="):
			preview_path_arg = a.substr(14)
		elif a.begins_with("--mobile-wait="):
			preview_wait = maxf(0.5, float(a.substr(14)))
		elif a.begins_with("--mobile-search="):
			preview_search = a.substr(16)
		elif a.begins_with("--mobile-action="):
			preview_action = a.substr(16)
	if preview_search != "":
		_music_quick_search.call_deferred(preview_search)
	if preview_action == "growth_report":
		_show_growth_report.call_deferred()
	elif preview_action == "music_queue":
		_music_switch_tab.call_deferred("queue")
	if preview_path_arg != "" and not OS.has_feature("mobile"):
		_preview_shot.call_deferred(preview_path_arg, preview_wait)


func _preview_shot(path: String, wait_s := 2.8) -> void:
	await get_tree().create_timer(wait_s).timeout
	var vp_img := get_viewport().get_texture().get_image()
	if vp_img != null and not vp_img.is_empty():
		vp_img.save_png(path)
		print("[移动端] 截图 ", path)
	get_tree().quit()


func _ensure_modules() -> void:
	affection = host.get_node_or_null("Affection")
	if affection == null:
		affection = load("res://scripts/mobile/affection.gd").new()
		affection.name = "Affection"
		host.add_child(affection)
	growth = host.get_node_or_null("Growth")
	if growth == null:
		growth = load("res://scripts/mobile/growth.gd").new()
		growth.name = "Growth"
		host.add_child(growth)
	shop = host.get_node_or_null("NiuShop")
	if shop == null:
		shop = load("res://scripts/mobile/shop.gd").new()
		shop.name = "NiuShop"
		host.add_child(shop)
	poke = host.get_node_or_null("NiuPoke")
	if poke == null:
		poke = load("res://scripts/mobile/poke.gd").new()
		poke.name = "NiuPoke"
		host.add_child(poke)
	make_diary = host.get_node_or_null("NiuDiary")
	if make_diary == null:
		make_diary = load("res://scripts/mobile/niuniu_diary.gd").new()
		make_diary.name = "NiuDiary"
		host.add_child(make_diary)
	gallery = host.get_node_or_null("NiuGallery")
	if gallery == null:
		gallery = load("res://scripts/mobile/gallery.gd").new()
		gallery.name = "NiuGallery"
		host.add_child(gallery)
	growth.setup(host)
	shop.setup(host)
	poke.setup(host)
	make_diary.setup(host)
	gallery.setup(host)
	affection.sync_host()
	if not poke.poke_event.is_connected(_on_poke):
		poke.poke_event.connect(_on_poke)


func sync_from_cfg() -> void:
	if set_api_key:
		set_api_key.text = host.api_key
	if set_api_model:
		set_api_model.text = host.api_model
	if set_agnes_key:
		set_agnes_key.text = host.agnes_key
	if set_agnes_base:
		set_agnes_base.text = host.agnes_base
	if set_agnes_text:
		set_agnes_text.text = host.agnes_text_model
	if set_agnes_image:
		set_agnes_image.text = host.agnes_image_model
	if set_model_now:
		set_model_now.text = _model_now_text()
	if profile_ready_label:
		var has_ag: bool = host.agnes_key.strip_edges() != ""
		var has_ds: bool = host.api_key.strip_edges() != ""
		var ready: bool = has_ag or has_ds
		profile_ready_label.text = ("已就绪 · Agnes 优先" if has_ag else "已就绪 · DeepSeek") if ready else "待配置"
		profile_ready_label.add_theme_color_override("font_color", SAGE_DEEP if ready else ACCENT)
	if profile_mood_label:
		profile_mood_label.text = _mood_text()
	if profile_days_label:
		profile_days_label.text = "第 %d 天" % maxi(1, host.buddy_days)
	_refresh_profile_stats()
	_refresh_profile_axes()
	_update_home_copy()
	_update_shop_copy()
	_update_signin_copy()
	if host.music:
		if music_volume:
			_style_slider(music_volume, true)
			music_volume.set_value_no_signal(host.music.volume)
		if profile_volume:
			_style_slider(profile_volume, false)
			profile_volume.set_value_no_signal(host.music.volume)
		_update_profile_music()


func _build_fonts() -> void:
	var names := PackedStringArray(["Noto Sans CJK SC", "Noto Sans SC", "Noto Sans", "Droid Sans Fallback", "Microsoft YaHei UI"])
	font = SystemFont.new()
	font.font_names = names
	font.font_weight = 400
	font_bold = SystemFont.new()
	font_bold.font_names = names
	font_bold.font_weight = 700
	font_black = SystemFont.new()
	font_black.font_names = names
	font_black.font_weight = 800


func _build_root() -> void:
	root = Control.new()
	root.name = "MobileRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 15
	root.theme = theme
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ── 纸感基础组件 ─────────────────────────────────────────

class PaperGrain extends Control:
	var tint := Color(0.34, 0.27, 0.19, 0.055)
	func _draw() -> void:
		var w := size.x
		var h := size.y
		# 纸纤维：长短不一的横向细线，不追求均匀，避免像贴图。
		for i in range(64):
			var x := fmod(float(i * 137.0), maxf(1.0, w))
			var y := fmod(float(i * 241.0 + i * i * 3.0), maxf(1.0, h))
			var ln := 10.0 + float(i % 5) * 3.0
			var c := tint if i % 3 != 0 else Color(0.55, 0.47, 0.34, 0.045)
			draw_line(Vector2(x, y), Vector2(x + ln, y), c, 1.0, true)
		# 纤维结/纸屑
		for i in range(24):
			var x := fmod(float(i * 311.0), maxf(1.0, w))
			var y := fmod(float(i * 97.0), maxf(1.0, h))
			draw_circle(Vector2(x, y), 1.0 + float(i % 2), Color(0.30, 0.24, 0.18, 0.045))
		# 两道很淡的压痕，让整页像被压过而不是纯色块。
		draw_line(Vector2(-h * 0.2, h * 0.25), Vector2(w * 1.1, -h * 0.12), Color(0.48, 0.39, 0.27, 0.032), 1.0, true)
		draw_line(Vector2(-h * 0.3, h * 0.7), Vector2(w * 1.1, h * 0.38), Color(0.55, 0.47, 0.34, 0.024), 1.0, true)


class PaperTape extends Control:
	# 一小截纸胶带：两端不齐、带一点透光和压纹，用来把“纸片”真的粘在页面上。
	var tint := Color(0.91, 0.73, 0.54, 1.0)
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 2.0 or h <= 2.0:
			return
		var body := PackedVector2Array([
			Vector2(0, 3), Vector2(3, 0), Vector2(w - 4, 1), Vector2(w, 5),
			Vector2(w, h - 4), Vector2(w - 5, h), Vector2(2, h - 1), Vector2(0, h - 5)
		])
		var shadow := PackedVector2Array()
		for v in body:
			shadow.append(v + Vector2(2, 3))
		draw_colored_polygon(shadow, Color(0.20, 0.14, 0.08, 0.16))
		draw_colored_polygon(body, Color(tint.r, tint.g, tint.b, 0.76))
		draw_line(Vector2(4, 2), Vector2(w - 6, 3), Color(1, 1, 1, 0.34), 1.0, true)
		draw_line(Vector2(3, h - 3), Vector2(w - 5, h - 2), Color(0.38, 0.25, 0.14, 0.18), 1.0, true)
		var i := 8.0
		while i < w - 4.0:
			draw_line(Vector2(i, 2), Vector2(i - 2, h - 2), Color(1, 1, 1, 0.10), 0.7)
			i += 7.0


func _paper_page(bg: Color) -> Control:
	var p := Control.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rect := ColorRect.new()
	rect.color = bg
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rect)
	var grain := PaperGrain.new()
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(grain)
	root.add_child(p)
	return p


func _style(bg: Color, radius := 16, border := LINE, border_w := 1, shadow := 0) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d|%d" % [bg.to_html(true), radius, border.to_html(true), border_w, shadow]
	if _sb_cache.has(key):
		return _sb_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.corner_detail = 5
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.anti_aliasing = true
	if shadow > 0:
		sb.shadow_color = Color(0.24, 0.18, 0.11, 0.17)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 5)
	_sb_cache[key] = sb
	return sb


func _paper_panel(bg := CARD, radius := 16, shadow := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg, radius, LINE, 1, shadow))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


func _add_fold(p: Control, second := false) -> void:
	# 折角不是一个半透明三角：背面纸色 + 折面高光 + 折痕线 + 纸背阴影。
	# 尺寸随卡片短边变化，大卡片再补一个左下小折，避免每张纸长得一模一样。
	p.resized.connect(func(): p.queue_redraw())
	p.draw.connect(func():
		var w: float = p.size.x
		var h: float = p.size.y
		if w <= 30.0 or h <= 30.0:
			return
		var f := clampf(minf(w, h) * 0.16, 22.0, 38.0)
		# 先画折角投在纸面上的影子，折角才会“翘起来”，不再像贴了一个三角。
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w - f - 5, 7), Vector2(w + 2, f + 10), Vector2(w - f + 2, f + 5)
		]), Color(0.20, 0.14, 0.08, 0.13))
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w, 1), Vector2(w + 2, f + 4), Vector2(w - f + 1, 1)
		]), Color(0.24, 0.18, 0.11, 0.22))
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w, 0), Vector2(w, f), Vector2(w - f, 0)
		]), FOLD_BACK.darkened(0.06))
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w, 0), Vector2(w - 10, 0), Vector2(w, f - 10)
		]), FOLD_FACE.lightened(0.12))
		p.draw_line(Vector2(w - f + 1, 0), Vector2(w, f - 1), Color(1, 1, 1, 0.86), 1.4, true)
		p.draw_line(Vector2(w - f + 2, 0), Vector2(w, f), Color(0.32, 0.23, 0.14, 0.42), 1.2, true)
		p.draw_line(Vector2(w - f + 5, 1), Vector2(w - 4, f - 4), Color(0.55, 0.43, 0.28, 0.18), 1.0, true)
		if second and w > 240.0 and h > 44.0:
			var f2 := clampf(minf(w, h) * 0.07, 12.0, 20.0)
			p.draw_colored_polygon(PackedVector2Array([
				Vector2(1, h), Vector2(f2 + 2, h + 1), Vector2(1, h - f2 + 2)
			]), Color(0.24, 0.18, 0.11, 0.10))
			p.draw_colored_polygon(PackedVector2Array([
				Vector2(0, h), Vector2(f2, h), Vector2(0, h - f2)
			]), FOLD_BACK)
			p.draw_colored_polygon(PackedVector2Array([
				Vector2(0, h), Vector2(6, h), Vector2(0, h - 6)
			]), FOLD_FACE)
			p.draw_line(Vector2(0, h - f2 + 1), Vector2(f2 - 1, h - 1), Color(1, 1, 1, 0.45), 1.0, true)
			p.draw_line(Vector2(0, h - f2 + 2), Vector2(f2, h), Color(0.36, 0.27, 0.17, 0.22), 1.0, true)
	)


func _tape(width := 70.0, height := 17.0, tint := TAPE, rot := 0.12) -> PaperTape:
	var t := PaperTape.new()
	t.tint = tint
	t.custom_minimum_size = Vector2(width, height)
	t.size = Vector2(width, height)
	t.rotation = rot
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _tape_on_button(b: Button, width := 66.0, tint := TAPE, rot := 0.12) -> void:
	var t := _tape(width, 16.0, tint, rot)
	b.add_child(t)
	t.anchor_left = 1.0
	t.anchor_right = 1.0
	t.anchor_top = 0.0
	t.anchor_bottom = 0.0
	t.offset_left = -width - 8.0
	t.offset_right = -8.0
	t.offset_top = -7.0
	t.offset_bottom = 9.0


func _label(text: String, size := 15, color := INK, bold := false, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_bold if bold else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", 5)
	return l


func _icon(kind: String, size := 20, color := INK, stroke := 1.7) -> Control:
	var ic = NiuIcon.new()
	ic.custom_minimum_size = Vector2(size, size)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.setup(kind, color, stroke)
	return ic


func _icon_btn(kind: String, size := 38, bg := Color(0, 0, 0, 0), fg := INK, radius := 999) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(size, size)
	b.add_theme_stylebox_override("normal", _style(bg, radius, Color(0, 0, 0, 0) if bg.a <= 0.01 else LINE, 0 if bg.a <= 0.01 else 1))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.06), radius, LINE, 1, 4))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.06), radius, LINE, 1, 0))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := _icon(kind, int(size * 0.46), fg)
	center.add_child(ic)
	b.add_child(center)
	b.set_meta("icon_control", ic)
	return b


func _text_button(text: String, primary := false, height := 48) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", CREAM if primary else INK)
	b.add_theme_color_override("font_hover_color", CREAM if primary else INK)
	b.add_theme_color_override("font_pressed_color", CREAM if primary else INK)
	b.add_theme_color_override("font_disabled_color", SOFT)
	if primary:
		b.add_theme_stylebox_override("normal", _style(ACCENT, 18, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("hover", _style(ACCENT_DEEP, 18, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("pressed", _style(ACCENT_DEEP, 18, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("disabled", _style(Color("#D6C6B2"), 18, Color(0, 0, 0, 0), 0, 0))
	else:
		b.add_theme_stylebox_override("normal", _style(CARD, 18, LINE, 1, 0))
		b.add_theme_stylebox_override("hover", _style(CARD_ALT, 18, LINE, 1, 3))
		b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 18, LINE, 1, 0))
		b.add_theme_stylebox_override("disabled", _style(Color("#EAE1D2"), 18, LINE, 1, 0))
	return b


func _action_button(text: String, icon_kind: String, primary := false, height := 52) -> Button:
	var b := Button.new()
	b.text = ""
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		b.add_theme_stylebox_override("normal", _style(ACCENT, 20, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("hover", _style(ACCENT_DEEP, 20, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("pressed", _style(ACCENT_DEEP, 20, Color(0, 0, 0, 0), 0, 0))
	else:
		b.add_theme_stylebox_override("normal", _style(CARD, 20, LINE, 1, 0))
		b.add_theme_stylebox_override("hover", _style(CARD_ALT, 20, LINE, 1, 3))
		b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 20, LINE, 1, 0))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon(icon_kind, 18, CREAM if primary else INK))
	row.add_child(_label(text, 14, CREAM if primary else INK, true))
	b.add_child(row)
	return b


func _line_edit(placeholder: String, value := "", dark := false, secret := false) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = placeholder
	le.text = value
	le.secret = secret
	le.custom_minimum_size = Vector2(0, 44)
	le.add_theme_font_override("font", font)
	le.add_theme_font_size_override("font_size", 14)
	le.add_theme_color_override("font_color", CREAM if dark else INK)
	le.add_theme_color_override("font_placeholder_color", Color(0.95, 0.92, 0.84, 0.44) if dark else SOFT)
	# Godot 默认光标在米白输入框上几乎看不见；直接固定成深色、常亮，别再靠闪烁碰运气。
	le.add_theme_color_override("caret_color", CREAM if dark else ACCENT_DEEP)
	le.add_theme_color_override("selection_color", Color(0.78, 0.48, 0.32, 0.35) if not dark else Color(1, 1, 1, 0.22))
	le.caret_blink = false
	if dark:
		le.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.08), 14, Color(1, 1, 1, 0.16), 1))
		le.add_theme_stylebox_override("focus", _style(Color(1, 1, 1, 0.13), 14, TAPE, 1))
	else:
		le.add_theme_stylebox_override("normal", _style(Color("#FFFDF7"), 14, LINE, 1))
		le.add_theme_stylebox_override("focus", _style(Color("#FFFFFF"), 14, ACCENT, 1))
	return le


func _style_slider(s: HSlider, dark := false) -> void:
	s.add_theme_stylebox_override("slider", _style(Color("#E3D7C5") if not dark else Color(1, 1, 1, 0.12), 999, Color(0, 0, 0, 0), 0))
	s.add_theme_stylebox_override("grabber_area", _style(ACCENT, 999, Color(0, 0, 0, 0), 0))
	s.add_theme_stylebox_override("grabber_area_highlight", _style(ACCENT_DEEP, 999, Color(0, 0, 0, 0), 0))
	s.add_theme_icon_override("grabber", _circle_grabber(14, ACCENT if not dark else TAPE))
	s.add_theme_icon_override("grabber_highlight", _circle_grabber(16, ACCENT_DEEP if not dark else CREAM))


func _circle_grabber(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := size * 0.5 - 1.0
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) - size * 0.5, float(y) - size * 0.5).length()
			if d <= r:
				img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)


func _thin_scroll(s: ScrollContainer, dark := false) -> void:
	s.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var bar: VScrollBar = s.get_v_scroll_bar()
	bar.custom_minimum_size = Vector2(4, 0)
	bar.add_theme_stylebox_override("scroll", _style(Color(0, 0, 0, 0), 2, Color(0, 0, 0, 0), 0))
	bar.add_theme_stylebox_override("grabber", _style(Color(0.55, 0.49, 0.40, 0.42), 2, Color(0, 0, 0, 0), 0))
	bar.add_theme_stylebox_override("grabber_highlight", _style(Color(0.55, 0.49, 0.40, 0.60), 2, Color(0, 0, 0, 0), 0))


func _vspace(h := 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _rule(text := "") -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(r)
	if text != "":
		v.add_child(_label(text, 10, SOFT))
	return v


func _safe_top() -> float:
	# 模拟器和无刘海屏用 30 的设计留白；真机有状态栏/挖孔时按系统安全区换算。
	if OS.has_feature("mobile") and root and root.size.y > 1.0:
		var win := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if win.y > 0 and safe.position.y > 0:
			return maxf(SAFE_TOP, float(safe.position.y) * root.size.y / float(win.y))
	return SAFE_TOP


func _safe_bottom() -> float:
	# 顶部和底部都按系统安全区换算；手势导航/三键导航由 Android 回报。
	if OS.has_feature("mobile") and root and root.size.y > 1.0:
		var win := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if win.y > 0:
			var inset := win.y - (safe.position.y + safe.size.y)
			if inset > 0:
				return maxf(float(NAV_BOTTOM), float(inset) * root.size.y / float(win.y))
	return float(NAV_BOTTOM)


func _page_bottom() -> float:
	return -(_safe_bottom() + NAV_H + 14)


func _texture(path: String, size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _texture_from_path(path, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _load_bounded_image(path: String, max_side := 1600) -> Image:
	if path == "":
		return null
	var img: Image = null
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			img = tex.get_image()
	elif gallery != null and gallery.has_method("load_image_path"):
		img = gallery.load_image_path(path, max_side)
	else:
		img = Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	if max_side > 0 and maxi(img.get_width(), img.get_height()) > max_side:
		var k := float(max_side) / float(maxi(img.get_width(), img.get_height()))
		img.resize(maxi(1, int(round(img.get_width() * k))), maxi(1, int(round(img.get_height() * k))), Image.INTERPOLATE_BILINEAR)
	return img


func _texture_from_path(path: String, size: Vector2) -> Texture2D:
	if path == "":
		return null
	var key := "%s|%d|%d" % [path, int(size.x), int(size.y)]
	if _tex_cache.has(key):
		return _tex_cache[key]
	if ResourceLoader.exists(path):
		var res: Texture2D = load(path)
		_tex_cache[key] = res
		return res
	if not FileAccess.file_exists(path):
		return null
	# 相册收藏拷到 user:// 后是普通绝对路径，ResourceLoader 不认，直接读图片。
	var max_side := 0
	if size.x > 0.0 or size.y > 0.0:
		max_side = maxi(1, int(maxf(size.x, size.y) * 2.0))
	var img := _load_bounded_image(path, max_side)
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	if _tex_cache.size() > 200:
		# 超阈值只淘汰最早的四分之一，避免整屏缩略图同时失效后重新 I/O + 缩放。
		var old_keys := _tex_cache.keys()
		var drop := maxi(1, int(old_keys.size() * 0.25))
		for i in range(drop):
			_tex_cache.erase(old_keys[i])
		_tex_cache[key] = tex
	return tex


func _chip(text: String, icon_kind := "", tint := PAPER_DEEP) -> PanelContainer:
	var p := _paper_panel(tint, 12, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	p.add_child(row)
	if icon_kind != "":
		row.add_child(_icon(icon_kind, 13, MUTED, 1.5))
	row.add_child(_label(text, 11, MUTED, false))
	return p


func _bar(value: float, color: Color, height := 7) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 100.0
	b.value = clampf(value, 0.0, 100.0)
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	var bg: StyleBoxFlat = _style(Color("#E8DECE"), 999, Color(0, 0, 0, 0), 0).duplicate()
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	var fg: StyleBoxFlat = _style(color, 999, Color(0, 0, 0, 0), 0).duplicate()
	fg.content_margin_top = 0
	fg.content_margin_bottom = 0
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func _stat_row(title: String, icon_kind: String, value: float, color: Color, suffix := "") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_icon(icon_kind, 14, color, 1.5))
	row.add_child(_label(title, 11, MUTED, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_label(suffix if suffix != "" else "%d" % int(value), 11, MUTED))
	v.add_child(row)
	v.add_child(_bar(value, color))
	return v


func _section_title(title: String, sub := "") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(_label(title, 13, INK, true))
	if sub != "":
		v.add_child(_label(sub, 10, MUTED))
	return v


func _back_button(cb: Callable) -> Button:
	var b := _icon_btn("back", 38, CARD, INK)
	b.pressed.connect(cb)
	return b


func _page_header(title: String, sub := "", back := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if back:
		h.add_child(_back_button(close_page))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(_label(title, 22, INK, true))
	if sub != "":
		v.add_child(_label(sub, 10, MUTED))
	h.add_child(v)
	return h


# ── 首页 ─────────────────────────────────────────────────

func _build_home() -> void:
	home_page = Control.new()
	home_page.name = "HomePage"
	home_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(home_page)

	home_header = VBoxContainer.new()
	home_header.anchor_left = 0.0
	home_header.anchor_right = 1.0
	home_header.offset_left = 22
	home_header.offset_right = -22
	home_header.offset_top = _safe_top()
	home_header.offset_bottom = _safe_top() + 150
	home_header.add_theme_constant_override("separation", 5)
	home_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(home_header)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_header.add_child(top)
	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 0)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(_label("牛牛", 32, INK, false))
	var date := _label(_date_line(), 11, MUTED)
	date.name = "HomeDate"
	brand.add_child(date)
	top.add_child(brand)
	var coin_chip := _chip("", "coin")
	top.add_child(coin_chip)
	home_coin_label = _label("", 11, MUTED, true)
	coin_chip.get_child(0).add_child(home_coin_label)
	var gear := _icon_btn("settings", 36, CARD, INK)
	gear.pressed.connect(func(): open_page("profile"))
	top.add_child(gear)

	var greeting := _label("", 24, INK, true)
	greeting.name = "HomeGreeting"
	home_header.add_child(greeting)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 6)
	home_header.add_child(status_row)
	var dot := ColorRect.new()
	dot.color = SAGE_DEEP
	dot.custom_minimum_size = Vector2(5, 5)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(dot)
	home_status_label = _label("正在陪伴", 11, SAGE_DEEP, true)
	status_row.add_child(home_status_label)
	status_row.add_child(_label("·", 11, SOFT))
	home_mood_label = _label("心情不错", 11, MUTED)
	status_row.add_child(home_mood_label)
	status_row.add_child(_label("·", 11, SOFT))
	home_tier_label = _label("初识", 11, MUTED)
	status_row.add_child(home_tier_label)

	var thought_back2 := _paper_panel(PAPER_BLUE, 16, 0)
	thought_back2.anchor_left = 0.0
	thought_back2.anchor_right = 0.0
	thought_back2.offset_left = 14
	thought_back2.offset_top = _safe_top() + 150
	thought_back2.offset_right = 307
	thought_back2.offset_bottom = _safe_top() + 250
	thought_back2.rotation = 0.030
	thought_back2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(thought_back2)
	var thought_back := _paper_panel(PAPER_SAGE, 16, 0)
	thought_back.anchor_left = 0.0
	thought_back.anchor_right = 0.0
	thought_back.offset_left = 29
	thought_back.offset_top = _safe_top() + 160
	thought_back.offset_right = 309
	thought_back.offset_bottom = _safe_top() + 248
	thought_back.rotation = -0.018
	thought_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(thought_back)
	var thought := _paper_panel(CARD, 14, 10)
	thought.name = "HomeThought"
	thought.anchor_left = 0.0
	thought.anchor_right = 0.0
	thought.offset_left = 22
	thought.offset_top = _safe_top() + 154
	thought.offset_right = 302
	thought.offset_bottom = _safe_top() + 242
	thought.mouse_filter = Control.MOUSE_FILTER_PASS
	thought.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			open_page("diary")
	)
	home_page.add_child(thought)
	_add_fold(thought, true)
	var thought_tape := _tape(82.0, 18.0, TAPE, 0.14)
	home_page.add_child(thought_tape)
	thought_tape.anchor_left = 0.0
	thought_tape.anchor_right = 0.0
	thought_tape.anchor_top = 0.0
	thought_tape.anchor_bottom = 0.0
	thought_tape.offset_left = 196
	thought_tape.offset_right = 278
	thought_tape.offset_top = _safe_top() + 146
	thought_tape.offset_bottom = _safe_top() + 164
	# 右下角盖一枚小小的“哞”字章，像手账里盖的日期章。
	var seal := Panel.new()
	seal.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0), 4, DANGER, 2, 0))
	seal.anchor_left = 0.0
	seal.anchor_right = 0.0
	seal.anchor_top = 0.0
	seal.anchor_bottom = 0.0
	seal.offset_left = 238
	seal.offset_right = 280
	seal.offset_top = _safe_top() + 192
	seal.offset_bottom = _safe_top() + 234
	seal.rotation = 0.16
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_text := _label("哞", 13, DANGER, true)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seal.add_child(seal_text)
	home_page.add_child(seal)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 3)
	thought.add_child(tv)
	tv.add_child(_label("牛牛今天在想…", 9, MUTED, true))
	home_thought_label = _label(Tiers.thought(0, 70, {}), 12, INK, false, true)
	home_thought_label.max_lines_visible = 2
	tv.add_child(home_thought_label)

	home_bottom = VBoxContainer.new()
	home_bottom.anchor_left = 0.0
	home_bottom.anchor_right = 1.0
	home_bottom.anchor_top = 1.0
	home_bottom.anchor_bottom = 1.0
	home_bottom.offset_left = 22
	home_bottom.offset_right = -22
	home_bottom.offset_top = -318
	home_bottom.offset_bottom = -(_safe_bottom() + NAV_H - 16)
	home_bottom.add_theme_constant_override("separation", 8)
	home_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(home_bottom)

	mini_player = _paper_panel(CARD, 15, 0)
	mini_player.custom_minimum_size = Vector2(0, 56)
	mini_player.mouse_filter = Control.MOUSE_FILTER_STOP
	mini_player.gui_input.connect(_on_mini_player_input)
	home_bottom.add_child(mini_player)
	_add_fold(mini_player)
	var mini_row := HBoxContainer.new()
	mini_row.add_theme_constant_override("separation", 9)
	mini_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_player.add_child(mini_row)
	var art := _texture("res://assets/paper/app_icon.png", Vector2(38, 38))
	mini_row.add_child(art)
	var mini_copy := VBoxContainer.new()
	mini_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mini_copy.add_theme_constant_override("separation", 0)
	mini_row.add_child(mini_copy)
	mini_title = _label("", 12, INK, true)
	mini_title.clip_text = true
	mini_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mini_title.custom_minimum_size = Vector2(0, 0)
	mini_copy.add_child(mini_title)
	mini_sub = _label("", 9, MUTED)
	mini_sub.clip_text = true
	mini_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mini_sub.custom_minimum_size = Vector2(0, 0)
	mini_copy.add_child(mini_sub)
	mini_play_btn = _icon_btn("pause", 32, SAGE, SAGE_DEEP, 999)
	mini_play_btn.pressed.connect(_music_toggle)
	mini_play_icon = mini_play_btn.get_meta("icon_control")
	mini_row.add_child(mini_play_btn)

	var primary_row := HBoxContainer.new()
	primary_row.add_theme_constant_override("separation", 8)
	home_bottom.add_child(primary_row)
	var chat_btn := _action_button("和牛牛聊聊", "chat", true, 52)
	chat_btn.pressed.connect(func(): open_page("chat"))
	primary_row.add_child(chat_btn)
	_add_fold(chat_btn, true)
	var chat_tape := _tape(78.0, 16.0, TAPE, -0.10)
	chat_btn.add_child(chat_tape)
	chat_tape.anchor_left = 0.0
	chat_tape.anchor_right = 0.0
	chat_tape.anchor_top = 0.0
	chat_tape.anchor_bottom = 0.0
	chat_tape.offset_left = 18
	chat_tape.offset_right = 96
	chat_tape.offset_top = -7
	chat_tape.offset_bottom = 9

	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 8)
	home_bottom.add_child(quick)
	quick.add_child(_round_action("摸摸", "hand", _pet_action, SAGE))
	quick.add_child(_round_action("小卖部", "shop", func(): open_page("shop"), PAPER_BLUE))
	quick.add_child(_round_action("唱歌", "music", func(): open_music("home"), PAPER_CLAY))
	quick.add_child(_round_action("休息", "moon", _sleep_action, CARD_ALT))

	var hint := _label("点牛牛，摸摸它 · 拖动可以转个身", 9, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_bottom.add_child(hint)


func _round_action(text: String, icon_kind: String, cb: Callable, bg := CARD) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_stylebox_override("normal", _style(bg, 18, LINE, 1, 4))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.05), 18, LINE, 1, 7))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.04), 18, LINE, 1, 2))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_icon(icon_kind, 24, INK, 1.7))
	b.add_child(center)
	_add_fold(b)
	b.pressed.connect(cb)
	v.add_child(b)
	var l := _label(text, 9, MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v


func _on_mini_player_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		open_music("home")


func _build_chat() -> void:
	chat_page = _paper_page(PAPER)
	chat_page.name = "ChatPage"
	chat_page.visible = false

	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 46
	header.add_theme_constant_override("separation", 8)
	chat_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("和牛牛说话", 22, INK, true))
	chat_status = _label("它正在听", 10, MUTED)
	hv.add_child(chat_status)
	header.add_child(hv)
	var rec := _icon_btn("diary", 36, CARD, INK)
	rec.pressed.connect(func(): open_page("records"))
	header.add_child(rec)
	var gal := _icon_btn("image", 36, CARD, INK)
	gal.pressed.connect(func(): open_gallery("chat"))
	header.add_child(gal)

	chat_scroll = ScrollContainer.new()
	chat_scroll.anchor_left = 0.0
	chat_scroll.anchor_right = 1.0
	chat_scroll.anchor_top = 0.0
	chat_scroll.anchor_bottom = 1.0
	chat_scroll.offset_left = 16
	chat_scroll.offset_right = -16
	chat_scroll.offset_top = _safe_top() + 58
	chat_scroll.offset_bottom = -(_safe_bottom() + 82)
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(chat_scroll)
	chat_page.add_child(chat_scroll)
	chat_box = VBoxContainer.new()
	chat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_box.add_theme_constant_override("separation", 10)
	chat_scroll.add_child(chat_box)

	chat_empty_note = _paper_panel(CARD, 16, 0)
	chat_empty_note.name = "ChatEmpty"
	chat_empty_note.anchor_left = 0.0
	chat_empty_note.anchor_right = 1.0
	chat_empty_note.offset_left = 20
	chat_empty_note.offset_right = -20
	chat_empty_note.offset_top = 130
	chat_empty_note.offset_bottom = 215
	chat_empty_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_page.add_child(chat_empty_note)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	chat_empty_note.add_child(ev)
	ev.add_child(_label("纸页是空的", 13, INK, true))
	ev.add_child(_label("和牛牛说点什么，或者从图片收藏里挑一张给它看。", 11, MUTED, false, true))

	chat_composer = _paper_panel(CARD, 17, 4)
	chat_composer.name = "Composer"
	chat_composer.anchor_left = 0.0
	chat_composer.anchor_right = 1.0
	chat_composer.anchor_top = 1.0
	chat_composer.anchor_bottom = 1.0
	chat_composer.offset_left = 12
	chat_composer.offset_right = -12
	chat_composer.offset_top = -78
	chat_composer.offset_bottom = -(_safe_bottom() + 1)
	chat_composer.mouse_filter = Control.MOUSE_FILTER_STOP
	chat_page.add_child(chat_composer)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	chat_composer.add_child(cv)

	chat_pic_row = HBoxContainer.new()
	chat_pic_row.visible = false
	chat_pic_row.add_theme_constant_override("separation", 7)
	chat_pic_row.visibility_changed.connect(func():
		# 统一走键盘重算：保留当前软键盘高度，同时把输入框和消息列表一起上移。
		call_deferred("_update_chat_keyboard", true)
	)
	cv.add_child(chat_pic_row)
	chat_pic_tex = TextureRect.new()
	chat_pic_tex.custom_minimum_size = Vector2(54, 54)
	chat_pic_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chat_pic_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	chat_pic_row.add_child(chat_pic_tex)
	chat_pic_label = _label("已选择一张图", 10, MUTED)
	chat_pic_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_pic_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	chat_pic_label.custom_minimum_size = Vector2(0, 0)
	chat_pic_row.add_child(chat_pic_label)
	var clear_pic := _icon_btn("close", 26, PAPER_DEEP, MUTED)
	clear_pic.pressed.connect(func():
		host._clear_chat_pic()
		if chat_pic_tex:
			chat_pic_tex.texture = null
	)
	chat_pic_row.add_child(clear_pic)
	host.chat_pic_row = chat_pic_row
	host.chat_pic_tex = chat_pic_tex
	host.chat_pic_label = chat_pic_label

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	cv.add_child(input_row)
	var pic_btn := _icon_btn("image", 34, PAPER_DEEP, MUTED)
	pic_btn.pressed.connect(_pick_chat_image)
	input_row.add_child(pic_btn)
	var dice_btn := _icon_btn("sparkle", 34, PAPER_DEEP, MUTED)
	dice_btn.pressed.connect(_chat_sticker)
	input_row.add_child(dice_btn)
	chat_input = _line_edit("和牛牛说话…")
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.text_submitted.connect(func(_t): _do_send())
	input_row.add_child(chat_input)
	chat_send = _icon_btn("send", 40, ACCENT, CREAM, 999)
	chat_send.pressed.connect(_do_send)
	input_row.add_child(chat_send)
	host.chat_input = chat_input
	host.chat_send = chat_send
	host.chat_scroll = chat_scroll
	host.chat_box = chat_box
	host.chat_card = chat_page
	_build_chat_sticker_drawer()


func _build_chat_sticker_drawer() -> void:
	# 聊天里的表情包：微信/QQ 那种紧凑小图网格，不套大纸卡。
	# 这里用普通 Panel 而不是 PanelContainer：网格再多也不会把抽屉顶高。
	chat_sticker_panel = Panel.new()
	chat_sticker_panel.name = "ChatStickerDrawer"
	chat_sticker_panel.add_theme_stylebox_override("panel", _style(CARD, 20, LINE, 1, 8))
	chat_sticker_panel.clip_contents = true
	chat_sticker_panel.anchor_left = 0.0
	chat_sticker_panel.anchor_right = 1.0
	chat_sticker_panel.anchor_top = 1.0
	chat_sticker_panel.anchor_bottom = 1.0
	chat_sticker_panel.offset_left = 12
	chat_sticker_panel.offset_right = -12
	chat_sticker_panel.offset_top = -(_safe_bottom() + 68 + 352)
	chat_sticker_panel.offset_bottom = -(_safe_bottom() + 68)
	chat_sticker_panel.visible = false
	chat_sticker_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	chat_page.add_child(chat_sticker_panel)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 12
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 6)
	chat_sticker_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	v.add_child(head)
	head.add_child(_label("表情包", 17, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 26, PAPER_DEEP, MUTED)
	close.pressed.connect(_close_chat_sticker_drawer)
	head.add_child(close)
	chat_sticker_status = _label("点一张，直接发给牛牛", 9, MUTED, false, true)
	v.add_child(chat_sticker_status)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 5)
	v.add_child(tools)
	var upload := _text_button("＋ 上传", true, 32)
	upload.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upload.add_theme_font_size_override("font_size", 9)
	upload.pressed.connect(_pick_sticker_upload)
	tools.add_child(upload)
	var make := _text_button("照片生成", false, 32)
	make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	make.add_theme_font_size_override("font_size", 9)
	make.pressed.connect(_pick_sticker_source)
	tools.add_child(make)
	var give := _text_button("牛牛发", false, 32)
	give.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	give.add_theme_font_size_override("font_size", 9)
	give.pressed.connect(_niuniu_send_random_sticker)
	tools.add_child(give)
	var manage := _text_button("管理", false, 32)
	manage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manage.add_theme_font_size_override("font_size", 9)
	manage.pressed.connect(func():
		_close_chat_sticker_drawer()
		open_page("records")
		_switch_record_tab("stickers")
	)
	tools.add_child(manage)
	var sc_host := Control.new()
	sc_host.custom_minimum_size = Vector2(0, 89)
	sc_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc_host)
	chat_sticker_scroll_host = sc_host
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(sc)
	sc_host.add_child(sc)
	chat_sticker_grid = GridContainer.new()
	chat_sticker_grid.columns = 5
	chat_sticker_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_sticker_grid.add_theme_constant_override("h_separation", 5)
	chat_sticker_grid.add_theme_constant_override("v_separation", 5)
	sc.add_child(chat_sticker_grid)
	v.add_child(_label("点小图直接发；牛牛也会看话题，偶尔自己配一张。", 9, SOFT, false, true))


func _settle_sticker_files() -> Array:
	var out: Array = []
	var dir := ProjectSettings.globalize_path("user://data/stickers")
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.to_lower().ends_with(".png"):
			out.append(dir.path_join(f))
		f = d.get_next()
	d.list_dir_end()
	out.sort()
	out.reverse()
	return out


func _refresh_chat_stickers() -> void:
	if chat_sticker_grid == null:
		return
	for c in chat_sticker_grid.get_children():
		c.queue_free()
	chat_sticker_tiles.clear()
	var files := _settle_sticker_files()
	chat_sticker_grid.columns = 5
	var shown := mini(files.size(), 60)
	for i in range(shown):
		var p := str(files[i])
		var thumb := ""
		if gallery != null and gallery.has_method("sticker_thumb_path"):
			thumb = str(gallery.sticker_thumb_path(p))
		if thumb == "" and gallery != null:
			gallery.queue_sticker_thumb(p)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_contents = true
		b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 8, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("hover", _style(PAPER_DEEP, 8, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("pressed", _style(CARD_ALT, 8, Color(0, 0, 0, 0), 0))
		var tr := TextureRect.new()
		tr.texture = _texture_from_path(thumb, Vector2(80, 80))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 2
		tr.offset_right = -2
		tr.offset_top = 2
		tr.offset_bottom = -2
		b.add_child(tr)
		chat_sticker_tiles[p] = tr
		b.pressed.connect(func(): _send_sticker_to_chat(p))
		chat_sticker_grid.add_child(b)
	if files.is_empty():
		var empty := _label("表情包还是空的。\n点「＋ 上传」直接放一张，或「照片生成」让牛牛裁。", 10, MUTED, false, true)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chat_sticker_grid.add_child(empty)
		chat_sticker_status.text = "还没有表情 · 上传或照片生成"
	else:
		chat_sticker_status.text = "共 %d 张 · 点小图直接发给牛牛%s" % [files.size(), (" · 只显示最新 60 张" if files.size() > 60 else "")]
	var rows := 1
	if not files.is_empty():
		rows = clampi(ceili(float(shown) / 5.0), 1, 3)
	_fit_chat_sticker_drawer(rows)


func _fit_chat_sticker_drawer(rows: int) -> void:
	if chat_sticker_scroll_host == null or chat_sticker_panel == null:
		return
	var host_h := clampf(float(rows) * 89.0 + 2.0, 89.0, 220.0)
	chat_sticker_scroll_host.custom_minimum_size = Vector2(0, host_h)
	var total := 132.0 + host_h
	chat_sticker_panel.offset_top = -(_safe_bottom() + 68.0 + total)
	chat_sticker_panel.offset_bottom = -(_safe_bottom() + 68.0)


func _open_chat_sticker_drawer() -> void:
	if chat_sticker_panel == null:
		print("[表情夹] panel null")
		return
	chat_sticker_panel.visible = not chat_sticker_panel.visible
	if chat_sticker_panel.visible:
		_refresh_chat_stickers()


func _close_chat_sticker_drawer() -> void:
	if chat_sticker_panel:
		chat_sticker_panel.visible = false


func _pick_sticker_source() -> void:
	# FileDialog 属于图库页；聊天先打开时按需补建图库页，但不切过去。
	_ensure_page("gallery")
	if file_dlg == null:
		show_toast("图片选择器还没准备好")
		return
	gallery_mode = "sticker"
	file_dlg.popup_centered_ratio(0.82)


func _pick_sticker_upload() -> void:
	_ensure_page("gallery")
	if file_dlg == null:
		show_toast("图片选择器还没准备好")
		return
	gallery_mode = "sticker_upload"
	file_dlg.popup_centered_ratio(0.82)


func _sticker_context_tags() -> Array:
	if host == null or not host.has_method("_sticker_tags_from_text"):
		return ["daily"]
	var ctx := str(host.last_user_say)
	if str(host.last_niuniu_say) != "":
		ctx += " " + str(host.last_niuniu_say)
	return host._sticker_tags_from_text(ctx)


func _make_chat_sticker_from_image(src: String) -> void:
	if chat_sticker_busy or gallery == null:
		return
	chat_sticker_busy = true
	if chat_sticker_status:
		chat_sticker_status.text = "牛牛正在把这张图裁成表情…"
	gallery.submit_job("sticker_cutout", src, {"mode": "sticker_cutout", "tags": _sticker_context_tags()})


func _finish_sticker_job(path: String, meta: Dictionary) -> void:
	chat_sticker_busy = false
	if path == "":
		if chat_sticker_status:
			chat_sticker_status.text = "这张图没读出来，再换一张试试"
		show_toast("作成表情失败")
		return
	if host != null and host.has_method("_sticker_write_tags"):
		host._sticker_write_tags(path, meta.get("tags", ["daily"]))
	if affection:
		affection.register_sticker()
		affection.check_achievements()
	_refresh_chat_stickers()
	_refresh_stickers()
	if current_page == "chat":
		chat_sticker_panel.visible = true
		chat_sticker_status.text = "新表情已收好 · 点第一张发给牛牛"
	show_toast("表情已放进牛牛表情包")


func _send_sticker_to_chat(path: String) -> void:
	if path == "" or host == null:
		return
	if host.chat_busy:
		show_toast("牛牛还在回上一句，等一下再发")
		return
	if not host.chat_open:
		open_page("chat")
	if preview_overlay:
		preview_overlay.visible = false
		preview_gallery_bar.visible = false
		preview_sticker_bar.visible = false
	var img := _load_bounded_image(path, 512)
	if img == null or img.is_empty():
		show_toast("这张表情读不出来")
		return
	host._set_chat_pic(img)
	host.chat_pic_path = path
	host.chat_pic_kind = "sticker"
	_close_chat_sticker_drawer()
	host._send_chat("", false)
	show_toast("表情发给牛牛了")


func _niuniu_send_random_sticker() -> void:
	var files := _settle_sticker_files()
	if files.is_empty():
		chat_sticker_status.text = "表情夹是空的，先做一张再让牛牛发"
		return
	var p := ""
	var ctx := str(host.last_user_say)
	if str(host.last_niuniu_say) != "":
		ctx += " " + str(host.last_niuniu_say)
	if host.has_method("_pick_context_sticker"):
		p = str(host._pick_context_sticker(ctx))
	if p == "":
		p = str(files[randi() % files.size()])
	host._append_chat("牛牛", "", Color(0.86, 0.94, 0.9), p, p, "sticker")
	_close_chat_sticker_drawer()
	show_toast("牛牛发了一张表情给你")


func _build_records() -> void:
	records_page = _paper_page(PAPER)
	records_page.name = "RecordsPage"
	records_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 46
	header.add_theme_constant_override("separation", 8)
	records_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("牛牛的记录", 22, INK, true))
	diary_status = _label("心里话随时可写 · AI 日记手动生成", 10, MUTED)
	hv.add_child(diary_status)
	header.add_child(hv)
	var heart := _text_button("写心里话", false, 36)
	heart.custom_minimum_size = Vector2(86, 36)
	heart.pressed.connect(_show_heart_dialog)
	header.add_child(heart)

	records_tabs_box = _paper_panel(CARD, 14, 0)
	records_tabs_box.anchor_left = 0.0
	records_tabs_box.anchor_right = 1.0
	records_tabs_box.offset_left = 18
	records_tabs_box.offset_right = -18
	records_tabs_box.offset_top = _safe_top() + 56
	records_tabs_box.offset_bottom = _safe_top() + 108
	records_page.add_child(records_tabs_box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	records_tabs_box.add_child(tabs)
	tabs.add_child(_tab_button("日记", "diary"))
	tabs.add_child(_tab_button("表情包", "stickers"))

	diary_view = Control.new()
	diary_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diary_view.offset_top = _safe_top() + 120
	diary_view.offset_bottom = _page_bottom()
	records_page.add_child(diary_view)
	var ds := ScrollContainer.new()
	ds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ds.offset_left = 18
	ds.offset_right = -18
	diary_view.add_child(ds)
	_thin_scroll(ds)
	diary_list = VBoxContainer.new()
	diary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diary_list.add_theme_constant_override("separation", 10)
	ds.add_child(diary_list)

	sticker_view = Control.new()
	sticker_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sticker_view.offset_top = _safe_top() + 120
	sticker_view.offset_bottom = _page_bottom()
	sticker_view.visible = false
	records_page.add_child(sticker_view)
	var sv := VBoxContainer.new()
	sv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.offset_left = 18
	sv.offset_right = -18
	sv.add_theme_constant_override("separation", 8)
	sticker_view.add_child(sv)
	var sticker_tools := HBoxContainer.new()
	sticker_tools.add_theme_constant_override("separation", 6)
	sv.add_child(sticker_tools)
	sticker_prompt = _line_edit("留空，让骰子帮你想一个")
	sticker_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sticker_tools.add_child(sticker_prompt)
	var dice := _icon_btn("dice", 40, CARD, INK)
	dice.pressed.connect(_roll_sticker_prompt)
	sticker_tools.add_child(dice)
	var mk := _text_button("生成", true, 40)
	mk.custom_minimum_size = Vector2(74, 40)
	mk.pressed.connect(_make_sticker)
	sticker_tools.add_child(mk)
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 6)
	sv.add_child(quick)
	var upload_btn := _text_button("＋ 上传表情包", true, 36)
	upload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upload_btn.add_theme_font_size_override("font_size", 10)
	upload_btn.pressed.connect(_pick_sticker_upload)
	quick.add_child(upload_btn)
	var photo_btn := _text_button("从照片生成", false, 36)
	photo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo_btn.add_theme_font_size_override("font_size", 10)
	photo_btn.pressed.connect(_pick_sticker_source)
	quick.add_child(photo_btn)
	sticker_status = _label("", 10, MUTED)
	sv.add_child(sticker_status)
	var ss := ScrollContainer.new()
	ss.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(ss)
	sv.add_child(ss)
	sticker_grid = GridContainer.new()
	sticker_grid.columns = 5
	sticker_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sticker_grid.add_theme_constant_override("h_separation", 5)
	sticker_grid.add_theme_constant_override("v_separation", 5)
	ss.add_child(sticker_grid)


func _tab_button(text: String, key: String) -> Button:
	var b := _text_button(text, false, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): _switch_record_tab(key))
	record_tab_buttons[key] = b
	return b


func _build_profile() -> void:
	profile_page = _paper_page(PAPER)
	profile_page.name = "ProfilePage"
	profile_page.visible = false
	profile_scroll = ScrollContainer.new()
	profile_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile_scroll.offset_left = 18
	profile_scroll.offset_right = -18
	profile_scroll.offset_top = _safe_top()
	profile_scroll.offset_bottom = _page_bottom()
	profile_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(profile_scroll)
	profile_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	profile_page.add_child(profile_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	profile_scroll.add_child(col)

	col.add_child(_label("我的", 22, INK, true))
	col.add_child(_label("陪伴、设置和牛牛自己的一些小东西", 10, MUTED))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	var avatar := _paper_panel(CARD, 18, 0)
	avatar.custom_minimum_size = Vector2(62, 62)
	head.add_child(avatar)
	avatar.add_child(_texture("res://assets/paper/app_icon.png", Vector2(46, 46)))
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_theme_constant_override("separation", 0)
	head.add_child(who)
	who.add_child(_label("牛牛", 20, INK, true))
	profile_days_label = _label("第 1 天", 10, MUTED)
	who.add_child(profile_days_label)
	profile_ready_label = _label("待配置", 10, ACCENT, true)
	who.add_child(profile_ready_label)
	var coin := _icon_btn("coin", 36, CARD_ALT, ACCENT, 999)
	coin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	coin.pressed.connect(func(): open_page("signin"))
	head.add_child(coin)

	var identity := _paper_panel(CARD, 16, 0)
	col.add_child(identity)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	identity.add_child(iv)
	iv.add_child(_section_title("它现在", "不看数字，看它今天过得怎么样"))
	profile_mood_label = _label("", 16, INK, true, true)
	iv.add_child(profile_mood_label)
	profile_stats_box = VBoxContainer.new()
	profile_stats_box.add_theme_constant_override("separation", 7)
	iv.add_child(profile_stats_box)

	var growth_card := _paper_panel(CARD_ALT, 16, 0)
	col.add_child(growth_card)
	_add_fold(growth_card, true)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	growth_card.add_child(gv)
	gv.add_child(_section_title("牛牛的成长", "夸它、陪它、喂它，都会留下痕迹"))
	profile_stage_label = _label("", 11, ACCENT_DEEP, true, true)
	gv.add_child(profile_stage_label)
	profile_axes_box = VBoxContainer.new()
	profile_axes_box.add_theme_constant_override("separation", 6)
	gv.add_child(profile_axes_box)
	profile_trait_label = _label("", 10, MUTED, false, true)
	gv.add_child(profile_trait_label)
	var report_btn := _text_button("看成长报告", false, 34)
	report_btn.add_theme_font_size_override("font_size", 10)
	report_btn.pressed.connect(_show_growth_report)
	gv.add_child(report_btn)

	var quick := _paper_panel(CARD, 16, 0)
	col.add_child(quick)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 8)
	quick.add_child(qv)
	qv.add_child(_section_title("去逛逛", "两步之内，什么都能找到"))
	var qgrid := GridContainer.new()
	qgrid.columns = 2
	qgrid.add_theme_constant_override("h_separation", 7)
	qgrid.add_theme_constant_override("v_separation", 7)
	qv.add_child(qgrid)
	qgrid.add_child(_quick_tile("小卖部", "投喂 · 牛牛币", "shop", func(): open_page("shop")))
	qgrid.add_child(_quick_tile("签到日历", "连续签到有奖励", "calendar", func(): open_page("signin")))
	qgrid.add_child(_quick_tile("牛牛日记", "它自己写的", "diary", func(): open_page("diary")))
	qgrid.add_child(_quick_tile("图片收藏", "给牛牛看，或做成表情", "image", func(): open_gallery("view")))
	qgrid.add_child(_quick_tile("成就", "一起攒纸奖章", "medal", func(): open_page("achievements")))
	qgrid.add_child(_quick_tile("音乐", "和牛牛一起听", "music", func(): open_music("profile")))

	var ai := _paper_panel(CARD, 16, 0)
	col.add_child(ai)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 7)
	ai.add_child(av)
	av.add_child(_section_title("AI 模型", "默认 Agnes；失败自动回退 DeepSeek"))
	var model_line := HBoxContainer.new()
	model_line.add_theme_constant_override("separation", 6)
	model_line.add_child(_icon("sparkle", 15, ACCENT, 1.5))
	set_model_now = _label("", 11, INK, true, true)
	set_model_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	model_line.add_child(set_model_now)
	av.add_child(model_line)
	var toggle := _text_button("展开配置", false, 40)
	toggle.pressed.connect(func():
		api_fields.visible = not api_fields.visible
		toggle.text = "收起配置" if api_fields.visible else "展开配置"
	)
	av.add_child(toggle)
	api_fields = VBoxContainer.new()
	api_fields.visible = false
	api_fields.add_theme_constant_override("separation", 6)
	av.add_child(api_fields)
	set_api_key = _line_edit("DeepSeek API Key", "", false, true)
	set_agnes_key = _line_edit("Agnes 网关 Key", "", false, true)
	set_api_model = _line_edit("DeepSeek 模型", "deepseek-flash")
	set_agnes_base = _line_edit("Agnes Base URL", "https://apihub.agnes-ai.cn/v1")
	set_agnes_text = _line_edit("Agnes 文本模型", "agnes-3.0-flash")
	set_agnes_image = _line_edit("Agnes 图片模型", "agnes-image-2.5-flash")
	api_fields.add_child(set_api_key)
	api_fields.add_child(set_agnes_key)
	api_fields.add_child(set_api_model)
	api_fields.add_child(set_agnes_base)
	api_fields.add_child(set_agnes_text)
	api_fields.add_child(set_agnes_image)
	var save := _text_button("保存模型配置", true, 44)
	save.pressed.connect(_save_settings)
	api_fields.add_child(save)
	set_status = _label("", 10, MUTED, false, true)
	av.add_child(set_status)

	var music_card := _paper_panel(CARD, 16, 0)
	col.add_child(music_card)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 6)
	music_card.add_child(mv)
	mv.add_child(_section_title("音乐", "音量、曲库和播放历史"))
	profile_music_status = _label("", 11, MUTED)
	profile_music_status.clip_text = true
	profile_music_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mv.add_child(profile_music_status)
	profile_volume = HSlider.new()
	profile_volume.min_value = 0.0
	profile_volume.max_value = 1.0
	profile_volume.step = 0.01
	profile_volume.custom_minimum_size = Vector2(0, 28)
	_style_slider(profile_volume, false)
	profile_volume.value_changed.connect(_set_music_volume)
	mv.add_child(profile_volume)

	var notify_card := _paper_panel(CARD, 16, 0)
	col.add_child(notify_card)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 6)
	notify_card.add_child(nv)
	nv.add_child(_section_title("牛牛主动找我", "App 打开时会弹纸横幅；系统通知需要 Android 插件"))
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	nrow.add_child(_label("允许它主动打招呼", 12, INK, true))
	nrow.add_child(_label("夜间 23:00–08:00 静默", 10, MUTED))
	var ns := Control.new()
	ns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(ns)
	notify_check = CheckButton.new()
	notify_check.button_pressed = true
	notify_check.toggled.connect(func(v): _set_notify(v))
	nrow.add_child(notify_check)
	nv.add_child(nrow)
	var frow := VBoxContainer.new()
	frow.add_theme_constant_override("separation", 5)
	frow.add_child(_label("主动找我的频率", 11, MUTED))
	# 现代分段控件：一个浅色轨道，里面三枚小胶囊；不再用三块大圆角按钮。
	var freq_track := PanelContainer.new()
	var track_sb := StyleBoxFlat.new()
	track_sb.bg_color = CARD_ALT
	track_sb.set_corner_radius_all(17)
	track_sb.set_border_width_all(1)
	track_sb.border_color = LINE
	track_sb.content_margin_left = 4
	track_sb.content_margin_right = 4
	track_sb.content_margin_top = 4
	track_sb.content_margin_bottom = 4
	freq_track.add_theme_stylebox_override("panel", track_sb)
	freq_track.custom_minimum_size = Vector2(0, 36)
	frow.add_child(freq_track)
	poke_freq_box = HBoxContainer.new()
	poke_freq_box.add_theme_constant_override("separation", 2)
	for spec in [["偶尔", "rare"], ["正常", "normal"], ["频繁", "often"]]:
		poke_freq_box.add_child(_freq_button(str(spec[0]), str(spec[1])))
	freq_track.add_child(poke_freq_box)
	nv.add_child(frow)

	var privacy := _paper_panel(CARD_ALT, 16, 0)
	col.add_child(privacy)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	privacy.add_child(pv)
	pv.add_child(_section_title("隐私与数据", "所有数据只存在本机 user://"))
	pv.add_child(_label("聊天、日记、好感、投喂记录都不会上传；API Key 只写本机配置。", 10, MUTED, false, true))
	var exp := _text_button("导出数据备份", false, 40)
	exp.pressed.connect(_export_data)
	pv.add_child(exp)

	var log_card := _paper_panel(CARD, 16, 0)
	col.add_child(log_card)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	log_card.add_child(lv)
	lv.add_child(_section_title("模型调用日志", "最近请求与回退"))
	set_log = RichTextLabel.new()
	set_log.custom_minimum_size = Vector2(0, 150)
	set_log.fit_content = false
	set_log.scroll_active = true
	set_log.bbcode_enabled = true
	set_log.add_theme_font_override("normal_font", font)
	set_log.add_theme_font_size_override("normal_font_size", 10)
	set_log.add_theme_color_override("default_color", MUTED)
	lv.add_child(set_log)
	host.model_log_lab = set_log
	var lr := _text_button("刷新日志", false, 38)
	lr.pressed.connect(_refresh_log)
	lv.add_child(lr)
	col.add_child(_vspace(12))


func _quick_tile(title: String, sub: String, icon_kind: String, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(218, 76)
	b.add_theme_stylebox_override("normal", _style(CARD, 14, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(CARD_ALT, 14, LINE, 1, 3))
	b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 14, LINE, 1, 0))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -8
	row.offset_top = 8
	row.offset_bottom = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_icon(icon_kind, 21, INK, 1.6))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	row.add_child(v)
	v.add_child(_label(title, 12, INK, true))
	v.add_child(_label(sub, 9, MUTED))
	b.add_child(row)
	b.pressed.connect(cb)
	return b


func _build_music() -> void:
	_load_music_favs()
	if host and host.music and not host.music.download_progress.is_connected(_on_music_download_progress):
		host.music.download_progress.connect(_on_music_download_progress)
	music_page = _paper_page(PAPER)
	music_page.name = "MusicPage"
	music_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 46
	header.add_theme_constant_override("separation", 8)
	music_page.add_child(header)
	var back := _icon_btn("back", 38, CARD, INK)
	back.pressed.connect(func(): open_page(music_return_to if music_return_to != "" else "home"))
	header.add_child(back)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("一起听", 24, INK, false))
	hv.add_child(_label("一张纸唱片，和牛牛听一会儿", 10, MUTED))
	header.add_child(hv)
	var qbtn := _icon_btn("queue", 36, CARD, INK)
	qbtn.pressed.connect(func(): _music_switch_tab("queue"))
	header.add_child(qbtn)

	# 播放区：米白纸 + 折角 + 一道很淡的斜折痕
	var player := _paper_panel(CARD, 20, 0)
	player.anchor_left = 0.0
	player.anchor_right = 1.0
	player.offset_left = 18
	player.offset_right = -18
	player.offset_top = _safe_top() + 58
	player.offset_bottom = _safe_top() + 424
	music_page.add_child(player)
	_add_fold(player, true)
	var crease := Line2D.new()
	crease.width = 2.0
	crease.default_color = Color(0.55, 0.44, 0.30, 0.08)
	crease.points = PackedVector2Array([Vector2(480, 4), Vector2(330, 128)])
	crease.z_index = 1
	player.add_child(crease)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	player.add_child(pv)
	var art_box := HBoxContainer.new()
	art_box.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(art_box)
	var art_panel := _paper_panel(PAPER_DEEP, 44, 0)
	art_panel.custom_minimum_size = Vector2(172, 172)
	_add_fold(art_panel)
	art_box.add_child(art_panel)
	var art_center := CenterContainer.new()
	art_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_panel.add_child(art_center)
	music_album_art = _texture("res://assets/paper/app_icon.png", Vector2(150, 150))
	music_album_art.pivot_offset = Vector2(75, 75)
	art_center.add_child(music_album_art)
	# 纸唱针：一根细线贴角，播放时压到唱片上
	music_needle = Line2D.new()
	music_needle.width = 3.0
	music_needle.default_color = INK
	music_needle.points = PackedVector2Array([Vector2(0, 0), Vector2(-58, 44)])
	music_needle.position = Vector2(174, 20)
	music_needle.rotation = deg_to_rad(-9)
	music_needle.z_index = 2
	art_panel.add_child(music_needle)
	var needle_dot := Polygon2D.new()
	needle_dot.polygon = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)])
	needle_dot.color = INK
	needle_dot.position = Vector2(174, 20)
	needle_dot.z_index = 2
	art_panel.add_child(needle_dot)
	music_title = _label("还没有放歌", 19, INK, true)
	music_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	music_title.clip_text = true
	music_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(music_title)
	music_sub = _label("纸唱片在等一首歌", 11, MUTED)
	music_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	music_sub.clip_text = true
	music_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(music_sub)

	# 进度：2px 细线 + 折纸三角滑块，不再用灰色长条
	music_progress_track = Control.new()
	music_progress_track.custom_minimum_size = Vector2(0, 12)
	music_progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(music_progress_track)
	music_progress = ProgressBar.new()
	music_progress.min_value = 0.0
	music_progress.max_value = 1.0
	music_progress.show_percentage = false
	music_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	music_progress.offset_top = 5
	music_progress.offset_bottom = -5
	music_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mbg: StyleBoxFlat = _style(Color("#E8DECE"), 0, Color(0, 0, 0, 0), 0).duplicate()
	mbg.content_margin_top = 0
	mbg.content_margin_bottom = 0
	var mfg: StyleBoxFlat = _style(ACCENT, 0, Color(0, 0, 0, 0), 0).duplicate()
	mfg.content_margin_top = 0
	mfg.content_margin_bottom = 0
	music_progress.add_theme_stylebox_override("background", mbg)
	music_progress.add_theme_stylebox_override("fill", mfg)
	music_progress_track.add_child(music_progress)
	music_progress_knob = Polygon2D.new()
	music_progress_knob.polygon = PackedVector2Array([Vector2(-3, -2), Vector2(5, 2), Vector2(-3, 6)])
	music_progress_knob.color = ACCENT
	music_progress_knob.position = Vector2(0, 6)
	music_progress_track.add_child(music_progress_knob)
	var times := HBoxContainer.new()
	times.add_child(_label("", 9, MUTED))
	var ts := Control.new()
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	times.add_child(ts)
	times.add_child(_label("", 9, MUTED))
	music_cur = times.get_child(0)
	music_total = times.get_child(2)
	pv.add_child(times)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 18)
	pv.add_child(controls)
	var prev := _icon_btn("back", 34, CARD, INK, 999)
	prev.pressed.connect(_music_prev)
	controls.add_child(prev)
	music_toggle_btn = _icon_btn("pause", 50, ACCENT, CREAM, 999)
	music_toggle_btn.pressed.connect(_music_toggle)
	music_toggle_icon = music_toggle_btn.get_meta("icon_control")
	controls.add_child(music_toggle_btn)
	var nxt := _icon_btn("chevron", 34, CARD, INK, 999)
	nxt.pressed.connect(_music_next)
	controls.add_child(nxt)
	# 音量收成「图标 + 80px 短条」，放在陶土淡纸小条里
	var vol_paper := _paper_panel(PAPER_CLAY, 999, 0)
	vol_paper.custom_minimum_size = Vector2(150, 30)
	vol_paper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(vol_paper)
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 6)
	vol_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vol_paper.add_child(vol_row)
	vol_row.add_child(_icon("volume", 13, MUTED))
	music_volume = HSlider.new()
	music_volume.min_value = 0.0
	music_volume.max_value = 1.0
	music_volume.step = 0.01
	music_volume.custom_minimum_size = Vector2(80, 24)
	music_volume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_slider(music_volume, true)
	music_volume.value_changed.connect(_set_music_volume)
	vol_row.add_child(music_volume)
	_on_music_track("", "")

	# 搜索区：雾蓝淡纸
	var search_card := _paper_panel(PAPER_BLUE, 16, 0)
	search_card.anchor_left = 0.0
	search_card.anchor_right = 1.0
	search_card.offset_left = 18
	search_card.offset_right = -18
	search_card.offset_top = _safe_top() + 436
	search_card.offset_bottom = _safe_top() + 566
	music_page.add_child(search_card)
	_add_fold(search_card, true)
	var search_v := VBoxContainer.new()
	search_v.add_theme_constant_override("separation", 5)
	search_card.add_child(search_v)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	search_v.add_child(srow)
	music_search = _line_edit("搜歌名、歌手，或让它推荐", "", false)
	music_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_search.text_submitted.connect(func(_t): _music_search_now())
	srow.add_child(music_search)
	var sb := _icon_btn("search", 40, ACCENT, CREAM, 999)
	sb.pressed.connect(_music_search_now)
	srow.add_child(sb)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	search_v.add_child(chips)
	var chip_i := 0
	for q in ["轻音乐", "周杰伦", "夜晚", "牛牛喜欢"]:
		var cb := _tape_chip(q, -2 if chip_i % 2 == 0 else 2)
		cb.pressed.connect(_music_quick_search.bind(str(q)))
		chips.add_child(cb)
		chip_i += 1
	music_status = _label("", 9, MUTED)
	music_status.clip_text = true
	music_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_v.add_child(music_status)

	# 结果区：鼠尾草淡纸，三枚纸签分段
	var results_card := _paper_panel(PAPER_SAGE, 16, 0)
	results_card.anchor_left = 0.0
	results_card.anchor_right = 1.0
	results_card.anchor_top = 0.0
	results_card.anchor_bottom = 1.0
	results_card.offset_left = 18
	results_card.offset_right = -18
	results_card.offset_top = _safe_top() + 578
	results_card.offset_bottom = _page_bottom()
	music_page.add_child(results_card)
	_add_fold(results_card, true)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	results_card.add_child(rv)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	rv.add_child(tabs)
	for spec in [["搜索结果", "results"], ["队列", "queue"], ["本地", "local"]]:
		var tb := _tape_chip(str(spec[0]), 0)
		tb.pressed.connect(_music_switch_tab.bind(str(spec[1])))
		tabs.add_child(tb)
		music_tab_buttons[str(spec[1])] = tb
	var rs := ScrollContainer.new()
	rs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_thin_scroll(rs, false)
	rv.add_child(rs)
	music_results_scroll = rs
	var rlist := VBoxContainer.new()
	rlist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rlist.add_theme_constant_override("separation", 2)
	rs.add_child(rlist)
	music_results_section = VBoxContainer.new()
	music_results_section.add_theme_constant_override("separation", 2)
	rlist.add_child(music_results_section)
	music_results = VBoxContainer.new()
	music_results.add_theme_constant_override("separation", 2)
	music_results_section.add_child(music_results)
	music_queue_section = VBoxContainer.new()
	music_queue_section.visible = false
	music_queue_section.add_theme_constant_override("separation", 2)
	rlist.add_child(music_queue_section)
	music_queue = VBoxContainer.new()
	music_queue.add_theme_constant_override("separation", 2)
	music_queue_section.add_child(music_queue)
	music_local_section = VBoxContainer.new()
	music_local_section.visible = false
	music_local_section.add_theme_constant_override("separation", 2)
	rlist.add_child(music_local_section)
	music_local = VBoxContainer.new()
	music_local.add_theme_constant_override("separation", 2)
	music_local_section.add_child(music_local)
	rlist.add_child(_vspace(10))
	_music_switch_tab("results")


func _build_shop() -> void:
	shop_page = _paper_page(PAPER)
	shop_page.name = "ShopPage"
	shop_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 48
	header.add_theme_constant_override("separation", 8)
	shop_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("牛牛小卖部", 22, INK, true))
	hv.add_child(_label("折纸货架 · 24 种食物 · 每天最多投喂 3 次", 10, MUTED))
	header.add_child(hv)
	var balance := _paper_panel(CARD_ALT, 13, 0)
	shop_balance = _label("", 11, ACCENT, true)
	balance.add_child(shop_balance)
	header.add_child(balance)

	var content := MarginContainer.new()
	content.name = "ShopContent"
	content.anchor_left = 0.0
	content.anchor_right = 1.0
	content.anchor_top = 0.0
	content.anchor_bottom = 1.0
	content.offset_left = 4
	content.offset_right = -4
	content.offset_top = _safe_top() + 58
	content.offset_bottom = -104
	shop_page.add_child(content)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	content.add_child(cv)
	var shelf_head := HBoxContainer.new()
	shelf_head.custom_minimum_size = Vector2(0, 28)
	shelf_head.add_theme_constant_override("separation", 6)
	shelf_head.add_child(_icon("tag", 15, MUTED, 1.5))
	shelf_head.add_child(_label("今日货架", 12, INK, true))
	var hs := Control.new()
	hs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf_head.add_child(hs)
	var log_toggle := _text_button("喂养记录", false, 28)
	log_toggle.add_theme_font_size_override("font_size", 10)
	log_toggle.pressed.connect(func(): shop_feed_log_box.visible = not shop_feed_log_box.visible)
	shelf_head.add_child(log_toggle)
	cv.add_child(shelf_head)
	shop_hint = _label("", 10, MUTED)
	cv.add_child(shop_hint)
	var cat_scroll := ScrollContainer.new()
	cat_scroll.custom_minimum_size = Vector2(0, 32)
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	cat_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(cat_scroll)
	cv.add_child(cat_scroll)
	shop_cat_row = HBoxContainer.new()
	shop_cat_row.add_theme_constant_override("separation", 3)
	cat_scroll.add_child(shop_cat_row)
	for cat in shop.categories():
		shop_cat_row.add_child(_shop_cat_button(str(cat)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(scroll)
	cv.add_child(scroll)
	shop_scroll = scroll
	shop_grid = GridContainer.new()
	shop_grid.columns = 2
	shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_grid.add_theme_constant_override("h_separation", 7)
	shop_grid.add_theme_constant_override("v_separation", 7)
	scroll.add_child(shop_grid)
	shop_feed_log_box = _paper_panel(PAPER_DEEP, 12, 0)
	shop_feed_log_box.visible = false
	cv.add_child(shop_feed_log_box)
	shop_feed_log = VBoxContainer.new()
	shop_feed_log.add_theme_constant_override("separation", 2)
	shop_feed_log_box.add_child(shop_feed_log)

	var settle := _paper_panel(CARD, 17, 4)
	settle.anchor_left = 0.0
	settle.anchor_right = 1.0
	settle.anchor_top = 1.0
	settle.anchor_bottom = 1.0
	settle.offset_left = 4
	settle.offset_right = -4
	settle.offset_top = -(_safe_bottom() + 94)
	settle.offset_bottom = -(_safe_bottom() + 12)
	shop_page.add_child(settle)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	settle.add_child(sh)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	sh.add_child(info)
	info.add_child(_label("投喂结算", 10, SOFT, true))
	var sel_label := _label("选一件商品", 12, MUTED, true)
	sel_label.name = "ShopSelected"
	info.add_child(sel_label)
	shop_selected_detail = _label("", 10, SOFT, true)
	info.add_child(shop_selected_detail)
	shop_feed_btn = _text_button("投喂 ×1", true, 48)
	shop_feed_btn.custom_minimum_size = Vector2(132, 48)
	shop_feed_btn.pressed.connect(_shop_feed)
	sh.add_child(shop_feed_btn)


func _build_signin() -> void:
	signin_page = _paper_page(PAPER)
	signin_page.name = "SigninPage"
	signin_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 48
	header.add_theme_constant_override("separation", 8)
	signin_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("签到日历", 22, INK, true))
	hv.add_child(_label("每天来盖一枚纸印章", 10, MUTED))
	header.add_child(hv)

	var card := _paper_panel(CARD, 18, 0)
	card.anchor_left = 0.0
	card.anchor_right = 1.0
	card.offset_left = 18
	card.offset_right = -18
	card.offset_top = _safe_top() + 64
	card.offset_bottom = _safe_top() + 524
	signin_page.add_child(card)
	_add_fold(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	signin_month = _label("", 18, INK, true)
	v.add_child(signin_month)
	signin_streak = _label("", 11, MUTED)
	v.add_child(signin_streak)
	var week := HBoxContainer.new()
	week.add_theme_constant_override("separation", 0)
	for w in ["日", "一", "二", "三", "四", "五", "六"]:
		var wl := _label(w, 10, SOFT, true)
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		week.add_child(wl)
	v.add_child(week)
	signin_grid = GridContainer.new()
	signin_grid.columns = 7
	signin_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	signin_grid.add_theme_constant_override("h_separation", 6)
	signin_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(signin_grid)
	signin_status = _label("", 10, MUTED, false, true)
	v.add_child(signin_status)
	var claim := _text_button("盖章签到", true, 48)
	claim.pressed.connect(_do_checkin)
	signin_claim_btn = claim
	v.add_child(claim)


func _build_achievements() -> void:
	achievements_page = _paper_page(PAPER)
	achievements_page.name = "AchievementsPage"
	achievements_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 48
	header.add_theme_constant_override("separation", 8)
	achievements_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("纸奖章", 22, INK, true))
	hv.add_child(_label("和牛牛一起攒的小事", 10, MUTED))
	header.add_child(hv)
	var scroll := ScrollContainer.new()
	scroll.anchor_left = 0.0
	scroll.anchor_right = 1.0
	scroll.anchor_top = 0.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 18
	scroll.offset_right = -18
	scroll.offset_top = _safe_top() + 62
	scroll.offset_bottom = _page_bottom()
	_thin_scroll(scroll)
	achievements_page.add_child(scroll)
	achievements_box = VBoxContainer.new()
	achievements_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievements_box.add_theme_constant_override("separation", 8)
	scroll.add_child(achievements_box)


func _build_diary_page() -> void:
	diary_page = _paper_page(PAPER)
	diary_page.name = "DiaryPage"
	diary_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 48
	header.add_theme_constant_override("separation", 8)
	diary_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("牛牛日记", 22, INK, true))
	hv.add_child(_label("不强制日更；想写时再写", 10, MUTED))
	header.add_child(hv)
	var heart := _text_button("心里话", false, 36)
	heart.pressed.connect(_show_heart_dialog)
	header.add_child(heart)
	var write := _text_button("写一篇", true, 36)
	write.pressed.connect(_write_diary_now)
	header.add_child(write)
	var scroll := ScrollContainer.new()
	scroll.anchor_left = 0.0
	scroll.anchor_right = 1.0
	scroll.anchor_top = 0.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 18
	scroll.offset_right = -18
	scroll.offset_top = _safe_top() + 62
	scroll.offset_bottom = _page_bottom()
	_thin_scroll(scroll)
	diary_page.add_child(scroll)
	diary_page_list = VBoxContainer.new()
	diary_page_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diary_page_list.add_theme_constant_override("separation", 12)
	scroll.add_child(diary_page_list)
	diary_page_status = _label("", 10, MUTED)
	diary_page.add_child(diary_page_status)
	diary_page_status.offset_left = 18
	diary_page_status.offset_right = -18
	diary_page_status.anchor_top = 1.0
	diary_page_status.anchor_bottom = 1.0
	diary_page_status.offset_top = -40
	diary_page_status.offset_bottom = -12


func _build_gallery() -> void:
	gallery_page = _paper_page(PAPER)
	gallery_page.name = "GalleryPage"
	gallery_page.visible = false
	var header := HBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 18
	header.offset_right = -18
	header.offset_top = _safe_top()
	header.offset_bottom = _safe_top() + 48
	header.add_theme_constant_override("separation", 8)
	gallery_page.add_child(header)
	header.add_child(_back_button(close_page))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("图片收藏", 22, INK, true))
	gallery_status = _label("点一张，让牛牛看看", 10, MUTED)
	hv.add_child(gallery_status)
	header.add_child(hv)
	var add := _text_button("从相册 +", false, 36)
	add.pressed.connect(_pick_gallery_file)
	header.add_child(add)
	var scroll := ScrollContainer.new()
	scroll.anchor_left = 0.0
	scroll.anchor_right = 1.0
	scroll.anchor_top = 0.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.offset_top = _safe_top() + 62
	scroll.offset_bottom = _page_bottom()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(scroll)
	gallery_page.add_child(scroll)
	gallery_grid = GridContainer.new()
	gallery_grid.columns = 3
	gallery_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gallery_grid.add_theme_constant_override("h_separation", 6)
	gallery_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(gallery_grid)
	gallery_selected_actions = _paper_panel(CARD, 14, 4)
	gallery_selected_actions.anchor_left = 0.0
	gallery_selected_actions.anchor_right = 1.0
	gallery_selected_actions.anchor_top = 1.0
	gallery_selected_actions.anchor_bottom = 1.0
	gallery_selected_actions.offset_left = 14
	gallery_selected_actions.offset_right = -14
	gallery_selected_actions.offset_top = -(_safe_bottom() + 72)
	gallery_selected_actions.offset_bottom = -_safe_bottom()
	gallery_selected_actions.visible = false
	gallery_page.add_child(gallery_selected_actions)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 6)
	gallery_selected_actions.add_child(ah)
	for spec in [["让牛牛看看", "_gallery_look", true], ["做成表情", "_gallery_make", false], ["删除", "_gallery_delete", false]]:
		var b := _text_button(str(spec[0]), bool(spec[2]), 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(Callable(self, str(spec[1])))
		ah.add_child(b)
	file_dlg = FileDialog.new()
	file_dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dlg.access = FileDialog.ACCESS_FILESYSTEM
	file_dlg.use_native_dialog = true
	file_dlg.filters = PackedStringArray(["*.png ; PNG 图片", "*.jpg, *.jpeg ; JPEG 图片", "*.webp ; WebP 图片"])
	var pic_dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pic_dir != "":
		file_dlg.current_dir = pic_dir
	file_dlg.file_selected.connect(_on_gallery_file)
	add_child(file_dlg)


func _build_nav() -> void:
	nav_panel = _paper_panel(CARD, 26, 20)
	nav_panel.name = "BottomNav"
	nav_panel.anchor_left = 0.5
	nav_panel.anchor_right = 0.5
	nav_panel.anchor_top = 1.0
	nav_panel.anchor_bottom = 1.0
	nav_panel.offset_left = -158
	nav_panel.offset_right = 158
	nav_panel.offset_top = -(_safe_bottom() + NAV_H)
	nav_panel.offset_bottom = -_safe_bottom()
	nav_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(nav_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	nav_panel.add_child(row)
	_add_nav_item(row, "home", "牛牛", "home")
	_add_nav_item(row, "chat", "聊天", "chat")
	_add_nav_item(row, "profile", "我的", "user")


func _add_nav_item(parent: HBoxContainer, key: String, text: String, icon_kind: String) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 20, Color(0, 0, 0, 0), 0))
	b.add_theme_stylebox_override("hover", _style(PAPER_DEEP, 20, Color(0, 0, 0, 0), 0))
	b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 20, Color(0, 0, 0, 0), 0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 4
	v.offset_bottom = -2
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := _icon(icon_kind, 19, MUTED, 1.6)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := _label(text, 9, MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	b.add_child(v)
	b.pressed.connect(func(): _on_nav_pressed(key))
	parent.add_child(b)
	nav_items[key] = {"button": b, "icon": ic, "label": l}


func _build_toast() -> void:
	toast_center = CenterContainer.new()
	toast_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_center.offset_top = 90
	toast_center.offset_bottom = -110
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)
	toast_panel = _paper_panel(CARD, 15, 8)
	toast_panel.custom_minimum_size = Vector2(180, 0)
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_center.add_child(toast_panel)
	toast_label = _label("", 12, INK, true, true)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)


func _build_poke() -> void:
	poke_banner = _paper_panel(CARD_ALT, 15, 8)
	poke_banner.anchor_left = 0.0
	poke_banner.anchor_right = 1.0
	poke_banner.offset_left = 16
	poke_banner.offset_right = -16
	poke_banner.offset_top = _safe_top() + 4
	poke_banner.offset_bottom = _safe_top() + 78
	poke_banner.visible = false
	poke_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	poke_banner.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			open_page("chat")
	)
	root.add_child(poke_banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	poke_banner.add_child(row)
	var avatar := _texture("res://assets/paper/app_icon.png", Vector2(38, 38))
	row.add_child(avatar)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	v.add_child(_label("牛牛找你啦", 9, ACCENT, true))
	poke_label = _label("", 12, INK, false, true)
	v.add_child(poke_label)
	row.add_child(_icon("chevron", 18, MUTED))


func _build_preview() -> void:
	preview_overlay = Control.new()
	preview_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_overlay.visible = false
	preview_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(preview_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.06, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_overlay.add_child(dim)
	var close := _icon_btn("close", 42, CARD, INK, 999)
	close.anchor_left = 1.0
	close.anchor_right = 1.0
	close.anchor_top = 0.0
	close.anchor_bottom = 0.0
	close.offset_left = -62
	close.offset_right = -14
	close.offset_top = _safe_top()
	close.offset_bottom = _safe_top() + 42
	close.custom_minimum_size = Vector2(42, 42)
	close.pressed.connect(func():
		preview_overlay.visible = false
		preview_gallery_bar.visible = false
		preview_sticker_bar.visible = false
	)
	preview_overlay.add_child(close)
	preview_tex = TextureRect.new()
	preview_tex.anchor_left = 0.0
	preview_tex.anchor_right = 1.0
	preview_tex.anchor_top = 0.0
	preview_tex.anchor_bottom = 1.0
	preview_tex.offset_left = 18
	preview_tex.offset_right = -18
	preview_tex.offset_top = _safe_top() + 56
	preview_tex.offset_bottom = -32
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_overlay.add_child(preview_tex)
	# 大图预览是全屏遮罩，下面那一排收藏动作会被遮住点不到；这里再放一排。
	preview_gallery_bar = _paper_panel(CARD, 14, 4)
	preview_gallery_bar.anchor_left = 0.0
	preview_gallery_bar.anchor_right = 1.0
	preview_gallery_bar.anchor_top = 1.0
	preview_gallery_bar.anchor_bottom = 1.0
	preview_gallery_bar.offset_left = 14
	preview_gallery_bar.offset_right = -14
	preview_gallery_bar.offset_top = -(_safe_bottom() + 72)
	preview_gallery_bar.offset_bottom = -_safe_bottom()
	preview_gallery_bar.visible = false
	preview_overlay.add_child(preview_gallery_bar)
	var pbar := HBoxContainer.new()
	pbar.add_theme_constant_override("separation", 6)
	preview_gallery_bar.add_child(pbar)
	for spec in [["让牛牛看看", "_gallery_look", true], ["做成表情", "_gallery_make", false], ["删除", "_gallery_delete", false]]:
		var pb := _text_button(str(spec[0]), bool(spec[2]), 46)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.pressed.connect(Callable(self, str(spec[1])))
		pbar.add_child(pb)
	preview_sticker_bar = _paper_panel(CARD, 14, 4)
	preview_sticker_bar.anchor_left = 0.0
	preview_sticker_bar.anchor_right = 1.0
	preview_sticker_bar.anchor_top = 1.0
	preview_sticker_bar.anchor_bottom = 1.0
	preview_sticker_bar.offset_left = 14
	preview_sticker_bar.offset_right = -14
	preview_sticker_bar.offset_top = -(_safe_bottom() + 72)
	preview_sticker_bar.offset_bottom = -_safe_bottom()
	preview_sticker_bar.visible = false
	preview_overlay.add_child(preview_sticker_bar)
	var sbar := HBoxContainer.new()
	sbar.add_theme_constant_override("separation", 6)
	preview_sticker_bar.add_child(sbar)
	var send := _text_button("发给牛牛", true, 46)
	send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send.pressed.connect(func():
		if preview_path != "":
			_send_sticker_to_chat(preview_path)
	)
	sbar.add_child(send)
	var del := _text_button("删除这张表情", false, 46)
	del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del.pressed.connect(_delete_preview_sticker)
	sbar.add_child(del)


# ── 首页文案与状态 ───────────────────────────────────────

func _date_line() -> String:
	var dt := Time.get_datetime_dict_from_system()
	var w := ["日", "一", "二", "三", "四", "五", "六"]
	return "%04d.%02d.%02d · 周%s" % [int(dt["year"]), int(dt["month"]), int(dt["day"]), w[int(dt["weekday"])]]


func _greeting_text() -> String:
	var dt := Time.get_datetime_dict_from_system()
	var h := int(dt["hour"])
	if h < 6:
		return "还没睡呀"
	if h < 11:
		return "早安，今天也一起待着吧"
	if h < 14:
		return "中午好，记得吃饭"
	if h < 18:
		return "下午好，喝口水吧"
	if h < 22:
		return "晚上好，今天辛苦了"
	return "夜深了，早点休息"


func _mood_text() -> String:
	if affection == null:
		return "心情不错"
	if affection.satiety < 20:
		return "肚子饿了"
	if affection.mood < 30:
		return "有点没精神"
	if affection.mood > 82:
		return "心情很好"
	if affection.mood > 60:
		return "心情不错"
	return "安安静静"


func _update_home_copy() -> void:
	if home_header == null:
		return
	var greeting := home_header.find_child("HomeGreeting", true, false) as Label
	if greeting:
		greeting.text = _greeting_text()
	var date := home_header.find_child("HomeDate", true, false) as Label
	if date:
		date.text = _date_line()
	if home_coin_label and affection:
		home_coin_label.text = "%d" % affection.coins
	if home_status_label and affection:
		home_status_label.text = "正在陪伴" if affection.mood >= 30 else "需要陪陪"
		home_status_label.add_theme_color_override("font_color", SAGE_DEEP if affection.mood >= 30 else ACCENT)
	if home_mood_label and affection:
		var mood_word: String = growth.mood_phrase(affection.mood) if growth else _mood_text()
		var health_word: String = growth.health_text() if growth else ""
		home_mood_label.text = mood_word + (" · " + health_word if health_word != "" else "")
	if home_tier_label and affection:
		var tier_name := Tiers.tier_name(affection.affection)
		home_tier_label.text = "%s · %s" % [growth.stage_name() if growth else "成长期", tier_name]
	if home_thought_label and affection:
		home_thought_label.text = Tiers.thought(affection.affection, int(affection.mood), affection.axes)
	if mini_player and host.music:
		mini_player.visible = host.music.is_playing()
	if profile_days_label:
		profile_days_label.text = "第 %d 天" % maxi(1, host.buddy_days)


func _pet_action() -> void:
	if affection:
		affection.register_pet()
	if growth:
		growth.apply_pet_event()
	host._pet_part("head")
	if affection:
		affection.check_achievements()
	_update_home_copy()
	show_toast("摸摸 · 好感 +3，牛牛币 +1")


func _sleep_action() -> void:
	host._go_sleep()
	if affection:
		affection.add_mood(3, "sleep")
	show_toast("牛牛去睡觉了")


# ── 聊天 ─────────────────────────────────────────────────

func _do_send() -> void:
	if host.chat_busy:
		return
	var text := chat_input.text.strip_edges()
	if text == "" and host.chat_pic_b64 == "":
		return
	host._send_chat(text, false)
	# 好感/心情/饱腹/成长属性由 AI 回复里的隐藏状态结算；这里不再固定加值。
	_update_home_copy()


func _load_chat() -> void:
	host._load_chat_log()
	if chat_empty_note:
		chat_empty_note.visible = chat_box.get_child_count() == 0


func _chat_sticker() -> void:
	_open_chat_sticker_drawer()


func _chat_gallery() -> void:
	open_gallery("chat")


# ── 记录 / 表情 ─────────────────────────────────────────

func _switch_record_tab(key: String) -> void:
	active_record_tab = key
	diary_view.visible = key == "diary"
	sticker_view.visible = key == "stickers"
	for k in record_tab_buttons:
		var b: Button = record_tab_buttons[k]
		if k == key:
			b.add_theme_stylebox_override("normal", _style(CARD_ALT, 12, LINE, 1, 0))
			b.add_theme_color_override("font_color", INK)
		else:
			b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0))
			b.add_theme_color_override("font_color", MUTED)
	if key == "diary":
		diary_status.text = "心里话随时可写 · AI 日记手动生成"
		_refresh_diary()
	else:
		diary_status.text = "挑一张完整的表情发给牛牛"
		_refresh_stickers()


func _refresh_diary() -> void:
	if diary_list == null:
		return
	for c in diary_list.get_children():
		c.queue_free()
	var entries: Array = []
	if make_diary:
		entries = make_diary.entries()
	if entries.is_empty():
		var empty := _paper_panel(CARD, 16, 0)
		diary_list.add_child(empty)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 8)
		empty.add_child(ev)
		ev.add_child(_label("这里还空着", 13, INK, true))
		ev.add_child(_label("想留一句就写「心里话」；想长一点，再让牛牛写一篇。", 11, MUTED, false, true))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var b := _text_button("写句心里话", true, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_show_heart_dialog)
		row.add_child(b)
		var b2 := _text_button("让牛牛写", false, 42)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(_write_diary_now)
		row.add_child(b2)
		ev.add_child(row)
		return
	var daily_seen := {}
	for e in entries:
		var source := str(e.get("source", ""))
		var day := str(e.get("date", ""))
		# 每天只留最新一篇长日记；「心里话」不按天合并。
		if source != "heart":
			if daily_seen.has(day):
				continue
			daily_seen[day] = true
		var card := _paper_panel(CARD, 14, 0)
		_add_fold(card)
		diary_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var row := HBoxContainer.new()
		row.add_child(_label(str(e.get("date", "")), 10, MUTED, true))
		var t := str(e.get("title", ""))
		if t != "":
			row.add_child(_label("· " + t, 10, SOFT))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		row.add_child(_label(str(e.get("time", "")), 10, SOFT))
		v.add_child(row)
		var text := str(e.get("text", ""))
		var preview := text.substr(0, 150) + ("…" if text.length() > 150 else "")
		v.add_child(_label(preview, 12, INK, false, true))
		if text.length() > 150:
			var more := _text_button("读全文", false, 34)
			more.pressed.connect(func(): _show_image_text(card, text))
			v.add_child(more)


func _show_image_text(_card: Control, text: String) -> void:
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 460, 520)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("日记全文", 15, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 32, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(scroll)
	v.add_child(scroll)
	var l := _label(text, 13, INK, false, true)
	l.custom_minimum_size = Vector2(390, 0)
	scroll.add_child(l)


func _show_heart_dialog() -> void:
	if make_diary == null:
		show_toast("日记还没准备好")
		return
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 460, 390)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("写一句心里话", 15, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 32, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	v.add_child(_label("不用等一天一篇。想说什么，随时留在这里。", 11, MUTED, false, true))
	var edit := TextEdit.new()
	edit.placeholder_text = "比如：今天路过便利店，突然很想你。"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 150)
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_override("font", font)
	edit.add_theme_font_size_override("font_size", 14)
	edit.add_theme_color_override("font_color", INK)
	edit.add_theme_color_override("font_placeholder_color", SOFT)
	edit.add_theme_stylebox_override("normal", _style(CARD_ALT, 14, LINE, 1, 0))
	v.add_child(edit)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var left := Control.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(left)
	var cancel := _text_button("取消", false, 38)
	cancel.custom_minimum_size = Vector2(76, 38)
	cancel.pressed.connect(func(): shade.queue_free())
	actions.add_child(cancel)
	var save := _text_button("写下", true, 38)
	save.custom_minimum_size = Vector2(84, 38)
	save.pressed.connect(func():
		var body := edit.text.strip_edges()
		if body == "":
			show_toast("先写一句吧")
			return
		var e: Dictionary = make_diary.write_heart(body)
		if e.is_empty():
			show_toast("没写进纸页，再试一次")
			return
		shade.queue_free()
		show_toast("心里话已写下")
		if records_page != null and records_page.visible:
			_switch_record_tab("diary")
		else:
			_refresh_diary()
		_refresh_diary_page()
	)
	actions.add_child(save)
	v.add_child(actions)
	edit.call_deferred("grab_focus")


func _modal_shade() -> Control:
	var shade := Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.10, 0.07, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			shade.queue_free()
	)
	return shade


func _modal_panel(shade: Control, w: float, h: float) -> PanelContainer:
	# 用 CenterContainer 兜住面板。只靠 anchor 0.5 + offset 时，
	# 面板实际宽度收缩后仍会贴右锚点，导致「日记全文」整体偏右。
	var center := CenterContainer.new()
	center.name = "ModalCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(center)
	var panel := _paper_panel(CARD, 18, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(w, h)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.add_child(panel)
	return panel


func _refresh_stickers() -> void:
	if sticker_grid == null:
		return
	for c in sticker_grid.get_children():
		c.queue_free()
	sticker_tiles.clear()
	var files: Array = gallery.sticker_files() if gallery != null and gallery.has_method("sticker_files") else []
	# 和聊天抽屉一样做上限，避免表情攒到几百张时切标签单帧建上千个按钮。
	var shown := mini(files.size(), 120)
	for i in range(shown):
		var p := str(files[i])
		var thumb := ""
		if gallery != null and gallery.has_method("sticker_thumb_path"):
			thumb = str(gallery.sticker_thumb_path(p))
		if thumb == "" and gallery != null:
			gallery.queue_sticker_thumb(p)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 90)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_contents = true
		b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 8, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("hover", _style(PAPER_DEEP, 8, Color(0, 0, 0, 0), 0))
		b.add_theme_stylebox_override("pressed", _style(CARD_ALT, 8, Color(0, 0, 0, 0), 0))
		var tr := TextureRect.new()
		tr.texture = _texture_from_path(thumb, Vector2(84, 84))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 2
		tr.offset_right = -2
		tr.offset_top = 2
		tr.offset_bottom = -2
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
		sticker_tiles[p] = tr
		b.pressed.connect(func(): _show_image_preview(p))
		sticker_grid.add_child(b)
	if sticker_status:
		sticker_status.text = "已收藏 %d 张%s · 点一张预览，也可以聊天里直接发给牛牛" % [
			files.size(),
			(" · 当前显示最近 %d 张" % shown) if files.size() > shown else ""
		]


func _roll_sticker_prompt() -> void:
	_sticker_recent = _recent_sticker_prompts()
	var pick: Dictionary = StickerPrompts.random_pick(_sticker_recent)
	_sticker_recent.append(str(pick["prompt"]))
	if sticker_prompt:
		sticker_prompt.text = str(pick["prompt"])
	if sticker_status:
		sticker_status.text = "骰子想到了：%s" % StickerPrompts.label_of(pick)


func _recent_sticker_prompts() -> Array:
	var out: Array = []
	if host == null:
		return out
	var arr = host.get("sticker_recent")
	if arr is Array:
		out = arr.duplicate()
	return out


func _make_sticker() -> void:
	var prompt := sticker_prompt.text.strip_edges() if sticker_prompt else ""
	if prompt == "":
		_roll_sticker_prompt()
		prompt = sticker_prompt.text.strip_edges()
	if prompt == "":
		return
	if host.agnes_key.strip_edges() == "":
		sticker_status.text = "先在「我的」里填 Agnes Key，才能生成表情"
		return
	if affection:
		affection.register_sticker()
		affection.check_achievements()
	host._generate_image(prompt, true)
	sticker_status.text = "牛牛正在折一张新表情…"
	show_toast("表情包生成中 · 牛牛币 +8")
	await get_tree().create_timer(6.0).timeout
	if not is_inside_tree():
		return
	_refresh_stickers()


func _stop_auto_diary() -> void:
	if host == null:
		return
	var pe = host.get_node_or_null("ProactiveEngine")
	if pe == null:
		return
	var timer = pe.get("diary_timer")
	if timer is Timer:
		timer.stop()


func _write_diary_now() -> void:
	if make_diary == null:
		return
	if make_diary.request_ai():
		diary_page_status.text = "牛牛正在写，等它一会儿…"
		show_toast("牛牛在写日记")
		await get_tree().create_timer(8.0).timeout
		if not is_inside_tree():
			return
	else:
		var e: Dictionary = make_diary.write_local(true)
		if not e.is_empty() and affection:
			affection.register_diary()
		show_toast("写好啦 · 本地纸页")
	_refresh_diary_page()
	_refresh_diary()


# ── 我的 ─────────────────────────────────────────────────

func _refresh_profile_stats() -> void:
	if profile_stats_box == null or affection == null:
		return
	for c in profile_stats_box.get_children():
		c.queue_free()
	var g := growth
	var mood_text: String = g.mood_phrase(affection.mood) if g else _mood_text()
	if profile_mood_label:
		profile_mood_label.text = "它今天：%s" % mood_text
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	profile_stats_box.add_child(grid)
	var sat_text := "肚子圆滚滚" if affection.satiety > 80 else ("还不饿" if affection.satiety > 50 else ("有点饿了" if affection.satiety > 25 else "饿得发慌"))
	grid.add_child(_status_tile("心", "好感", Tiers.tier_name(affection.affection), CLAY))
	grid.add_child(_status_tile("饭", "饱腹", sat_text, SAGE))
	grid.add_child(_status_tile("力", "精力", g.energy_text() if g else "挺有劲", BLUE))
	grid.add_child(_status_tile("健", "健康", g.health_text() if g else "状态不错", CARD))
	grid.add_child(_status_tile("压", "压力", g.stress_text() if g else "很放松", PAPER_DEEP))
	grid.add_child(_status_tile("型", "体型", g.body_text() if g else "刚刚好", CARD_ALT))
	grid.add_child(_status_tile("信", "信任", g.trust_text() if g else "慢慢熟", CARD))
	grid.add_child(_status_tile("安", "安全感", g.security_text() if g else "有点怕生", PAPER_BLUE))
	grid.add_child(_status_tile("识", "见识", g.knowledge_text() if g else "还在学", PAPER_SAGE))
	grid.add_child(_status_tile("免", "免疫", g.immune_text() if g else "还不错", CARD_ALT))


func _status_tile(emoji: String, title: String, line: String, tint: Color) -> PanelContainer:
	var p := _paper_panel(tint, 14, 0)
	p.custom_minimum_size = Vector2(104, 72)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var stamp := _paper_panel(CARD, 999, 0)
	stamp.custom_minimum_size = Vector2(22, 22)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stamp_sb: StyleBoxFlat = _style(CARD, 999, ACCENT, 1).duplicate()
	stamp_sb.content_margin_left = 0
	stamp_sb.content_margin_right = 0
	stamp_sb.content_margin_top = 0
	stamp_sb.content_margin_bottom = 0
	stamp.add_theme_stylebox_override("panel", stamp_sb)
	var glyph := _label(emoji, 11, ACCENT_DEEP, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(glyph)
	row.add_child(stamp)
	row.add_child(_label(title, 9, MUTED, true))
	v.add_child(row)
	var big := _label(line, 12, INK, true, true)
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(big)
	return p


func _refresh_profile_axes() -> void:
	if profile_axes_box == null or affection == null:
		return
	for c in profile_axes_box.get_children():
		c.queue_free()
	var g := growth
	if profile_stage_label:
		var stage: String = g.stage_name() if g else "成长期"
		profile_stage_label.text = "%s · 心理年龄约 %d 岁 · 人格种子 %s" % [stage, g.mental_age() if g else 6, str(g.rng_seed).substr(0, 4) if g else "----"]
	for a in Tiers.AXES:
		var key := str(a["key"])
		var v := float(affection.axes.get(key, 50.0))
		var color: Color = SAGE if key == "curious" else (TAPE if key == "lively" else (CLAY if key == "foodie" else BLUE))
		profile_axes_box.add_child(_axis_tape(str(a["name"]), v, color, g.axis_human(key, v) if g else Tiers.axis_line(key, v)))
	if profile_trait_label:
		var tr: Array = g.traits if g else []
		var fav := str(g.favorite_cat) if g else ""
		var txt := "还没形成固定小习惯"
		if not tr.is_empty():
			txt = "小特质：" + " · ".join(PackedStringArray(tr))
		if fav != "":
			txt += "　偏爱：%s" % fav
		if g and not g.skills.is_empty():
			txt += "　会：" + "、".join(PackedStringArray(g.skills))
		profile_trait_label.text = txt


func _axis_tape(title: String, value: float, color: Color, line: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.add_child(_label(title, 10, MUTED, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_label(line, 9, INK, true))
	v.add_child(row)
	var meter := HBoxContainer.new()
	meter.add_theme_constant_override("separation", 3)
	var filled := int(round(clampf(value / 10.0, 0.0, 10.0)))
	for i in range(10):
		var seg := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = color if i < filled else LINE
		sb.set_corner_radius_all(3)
		seg.add_theme_stylebox_override("panel", sb)
		seg.custom_minimum_size = Vector2(0, 7)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.rotation = deg_to_rad(-2 if i % 2 == 0 else 2)
		meter.add_child(seg)
	v.add_child(meter)
	return v


func _show_growth_report() -> void:
	if growth == null:
		show_toast("成长数据还没准备好")
		return
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 480, 620)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("成长报告", 16, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 30, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(scroll)
	v.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 7)
	scroll.add_child(col)
	col.add_child(_label("%s · 心理年龄约 %d 岁 · 人格种子 %s" % [growth.stage_name(), growth.mental_age(), str(growth.rng_seed).substr(0, 4)], 10, ACCENT_DEEP, true, true))
	var big5_names := [["外向", "extroversion"], ["开放", "openness"], ["尽责", "conscientiousness"], ["宜人", "agreeableness"], ["情绪稳定", "stability"]]
	var big5_colors := [TAPE, BLUE, SAGE, CLAY, PAPER_DEEP]
	for i in range(big5_names.size()):
		var item: Array = big5_names[i]
		var key := str(item[1])
		var val := float(growth.big5.get(key, 50.0))
		col.add_child(_axis_tape(str(item[0]), val, big5_colors[i], growth.big5_text(key)))
	col.add_child(_label("身体底盘", 11, INK, true))
	col.add_child(_label("%s · %s · %s" % [growth.health_text(), growth.body_text(), growth.immune_text()], 10, MUTED, false, true))
	col.add_child(_label("最近 7 天", 11, INK, true))
	var sums: Array = growth.daily_summaries
	if sums.is_empty():
		col.add_child(_label("还没有日结算，今天先好好吃饭。", 10, MUTED, false, true))
	else:
		for i in range(mini(7, sums.size())):
			var s: Dictionary = sums[i]
			col.add_child(_label("%s · 糖 %d g · 热量 %d kcal · %d 餐" % [str(s.get("date", "")), int(s.get("sugar", 0)), int(s.get("kcal", 0)), int(s.get("meals", 0))], 9, MUTED))
	col.add_child(_label("小特质", 11, INK, true))
	var tr: Array = growth.traits
	col.add_child(_label(" · ".join(PackedStringArray(tr)) if not tr.is_empty() else "还没有形成固定小特质", 10, MUTED, false, true))
	col.add_child(_label("最近成长事件", 11, INK, true))
	var logs: Array = growth.growth_log
	for i in range(mini(5, logs.size())):
		var e: Dictionary = logs[i]
		col.add_child(_label("%s · %s：%s" % [str(e.get("time", "")), str(e.get("title", "")), str(e.get("text", ""))], 9, MUTED, false, true))


func _model_now_text() -> String:
	if host == null:
		return ""
	var ag: String = str(host.agnes_text_model).strip_edges()
	var ds: String = str(host.api_model).strip_edges()
	var has_ag: bool = str(host.agnes_key).strip_edges() != ""
	var has_ds: bool = str(host.api_key).strip_edges() != ""
	if has_ag:
		return "Agnes · %s%s" % [ag if ag != "" else "agnes-3.0-flash", " · 备用 DeepSeek" if has_ds else ""]
	if has_ds:
		return "DeepSeek · %s" % (ds if ds != "" else "deepseek-flash")
	return "还没配置 Key"


func _save_settings() -> void:
	host.api_key = set_api_key.text.strip_edges()
	host.api_model = set_api_model.text.strip_edges() if set_api_model.text.strip_edges() != "" else "deepseek-flash"
	host.agnes_key = set_agnes_key.text.strip_edges()
	host.agnes_base = set_agnes_base.text.strip_edges() if set_agnes_base.text.strip_edges() != "" else "https://apihub.agnes-ai.cn/v1"
	host.agnes_text_model = set_agnes_text.text.strip_edges() if set_agnes_text.text.strip_edges() != "" else "agnes-3.0-flash"
	host.agnes_image_model = set_agnes_image.text.strip_edges() if set_agnes_image.text.strip_edges() != "" else "agnes-image-2.5-flash"
	host._save_cfg_now()
	var has_ag: bool = host.agnes_key.strip_edges() != ""
	var has_ds: bool = host.api_key.strip_edges() != ""
	var ready: bool = has_ag or has_ds
	set_status.text = ("已保存 · 默认走 Agnes，失败自动回退 DeepSeek" if has_ag else ("已保存 · 使用 DeepSeek" if has_ds else "已保存 · 还没填 Key，暂时只能本地聊天"))
	if profile_ready_label:
		profile_ready_label.text = ("已就绪 · Agnes 优先" if has_ag else "已就绪 · DeepSeek") if ready else "待配置"
		profile_ready_label.add_theme_color_override("font_color", SAGE_DEEP if ready else ACCENT)
	set_model_now.text = _model_now_text()
	show_toast("配置已保存")


func _refresh_log() -> void:
	if set_log == null:
		return
	host._refresh_model_log()


func _update_profile_music() -> void:
	if profile_music_status == null or host.music == null:
		return
	var title: String = str(host.music.cur_title)
	var src := str(host.music.cur_src)
	var label := title
	if title != "" and src != "":
		label = "%s · %s" % [_music_src_name(src), title]
	profile_music_status.text = ("正在播放 · %s" % label) if host.music.is_playing() else ("已暂停 · %s" % label if title != "" else "还没有放歌")


func _set_notify(v: bool) -> void:
	if affection == null:
		return
	affection.notify_on = v
	affection.save()


func _freq_style(bg: Color, border := Color(0, 0, 0, 0), border_w := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(13)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	sb.anti_aliasing = true
	return sb


func _freq_button(text: String, key: String) -> Button:
	var b := _text_button(text, false, 28)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("freq", key)
	b.pressed.connect(func(): _set_poke_freq_value(key))
	return b


func _sync_poke_freq_buttons() -> void:
	if poke_freq_box == null or affection == null:
		return
	for b in poke_freq_box.get_children():
		var sel: bool = str(b.get_meta("freq", "")) == str(affection.poke_freq)
		b.add_theme_color_override("font_color", CREAM if sel else MUTED)
		b.add_theme_color_override("font_hover_color", CREAM if sel else INK)
		b.add_theme_color_override("font_pressed_color", CREAM if sel else INK)
		if sel:
			b.add_theme_stylebox_override("normal", _freq_style(ACCENT))
			b.add_theme_stylebox_override("hover", _freq_style(ACCENT.lightened(0.04)))
			b.add_theme_stylebox_override("pressed", _freq_style(ACCENT.darkened(0.04)))
		else:
			b.add_theme_stylebox_override("normal", _freq_style(Color(0, 0, 0, 0)))
			b.add_theme_stylebox_override("hover", _freq_style(CARD))
			b.add_theme_stylebox_override("pressed", _freq_style(CARD_ALT))


func _set_poke_freq_value(value: String) -> void:
	if affection == null:
		return
	affection.poke_freq = value
	affection.save()
	_sync_poke_freq_buttons()


func _export_data() -> void:
	# 只复制关键本地文件到 user://exports，方便用户自己分享；不上传。
	var dst := ProjectSettings.globalize_path("user://exports")
	DirAccess.make_dir_recursive_absolute(dst)
	var srcs := ["user://data/affection.json", "user://data/feed_log.json", "user://data/chat_log.jsonl", "user://data/pet.cfg"]
	for s in srcs:
		var abs := ProjectSettings.globalize_path(s)
		if FileAccess.file_exists(abs):
			var f := FileAccess.open(abs, FileAccess.READ)
			if f:
				var out := FileAccess.open(dst.path_join(abs.get_file()), FileAccess.WRITE)
				if out:
					out.store_buffer(f.get_buffer(f.get_length()))
					out.close()
				f.close()
	show_toast("备份已导出到 user://exports")


# ── 音乐 ─────────────────────────────────────────────────

func _on_music_track(title: String, artist: String) -> void:
	var t := title if title != "" else "还没有放歌"
	var src := str(host.music.cur_src) if host.music != null else ""
	var a := artist if artist != "" else "纸唱片在等一首歌"
	if title != "" and src != "":
		a = "%s · %s" % [_music_src_name(src), artist if artist != "" else "未知歌手"]
	if music_title:
		music_title.text = t
	if music_sub:
		music_sub.text = a
	if mini_title:
		mini_title.text = t
	if mini_sub:
		mini_sub.text = a
	if mini_player and host.music:
		mini_player.visible = host.music.is_playing()
	music_anim_name = title
	music_anim_src = src
	_refresh_music_queue()
	_refresh_music_row_state()


func _on_music_state(playing: bool) -> void:
	if playing and host.music and host.music.cur_title != "" and music_status:
		music_status.text = "正在放：%s · %s" % [host.music.cur_title, _music_src_name(host.music.cur_src)]
	if music_toggle_icon:
		_swap_icon(music_toggle_btn, "pause" if playing else "play", CREAM)
	if mini_play_icon:
		_swap_icon(mini_play_btn, "pause" if playing else "play", SAGE_DEEP)
	if mini_player:
		mini_player.visible = playing or (host.music and host.music.cur_title != "")
	_music_spin(playing)
	if music_needle:
		music_needle.rotation = deg_to_rad(8 if playing else -9)
	_update_profile_music()


func _music_spin(playing: bool) -> void:
	if music_album_art == null:
		return
	if current_page != "music":
		if music_spin_tween:
			music_spin_tween.kill()
			music_spin_tween = null
		return
	if music_spin_tween:
		music_spin_tween.kill()
		music_spin_tween = null
	if not playing:
		return
	var start: float = music_album_art.rotation
	music_spin_tween = create_tween().set_loops()
	music_spin_tween.tween_method(func(v: float): music_album_art.rotation = v, start, start + TAU, 8.0).set_trans(Tween.TRANS_LINEAR)


func _swap_icon(btn: Button, kind: String, color: Color) -> void:
	if btn == null:
		return
	var ic = btn.get_meta("icon_control")
	if ic:
		ic.setup(kind, color, 1.7)


func _music_random() -> void:
	if host.music:
		host.music.play_random()


func _music_toggle() -> void:
	if host.music:
		host.music.toggle_pause()
		_on_music_state(host.music.is_playing())


func _music_prev() -> void:
	if host.music:
		host.music.prev()


func _music_next() -> void:
	if host.music:
		host.music.next()


func _set_music_volume(v: float) -> void:
	if host.music:
		host.music.set_volume(v)
	if profile_volume:
		profile_volume.set_value_no_signal(v)
	if music_volume:
		music_volume.set_value_no_signal(v)


func _music_quick_search(q: String) -> void:
	if music_search:
		music_search.text = q
	_music_search_now()


func _music_search_now() -> void:
	if host.music == null or _music_search_busy:
		return
	var q := music_search.text.strip_edges() if music_search else ""
	if q == "":
		q = "轻音乐"
	_music_search_busy = true
	music_status.text = "牛牛在找「%s」…" % q
	# 手机版一次拉 100 首酷我（手机上能直接播）；B站音源要桌面 ffmpeg 转码，
	# 塞进手机列表只会“点得开、放不出”，所以 Android 上不混入 B站结果。
	var kuwo: Array = await host.music.search(q, 100)
	var all := _merge_music_results([kuwo])
	_reset_music_results(all)
	if music_results_scroll:
		music_results_scroll.scroll_vertical = 0
	if OS.has_feature("mobile"):
		# 一页 100 首经常只去重出 80 多首，用户会觉得“搜不全”；
		# 手机端继续翻 2 页，来源仍标在每行。翻页只追加新行，不重建已有列表。
		music_status.text = "酷我第 1 页 %d 首 · 去重后 %d 首" % [kuwo.size(), all.size()]
		for page in [1, 2]:
			var more: Array = await host.music.search(q, 100, page)
			if more.is_empty():
				break
			var added := _append_music_results(more)
			_enqueue_music_rows(added)
			music_status.text = "酷我第 %d 页 · 去重后 %d 首" % [page + 1, _music_results_data.size()]
		_music_search_busy = false
		music_status.text = "酷我 3 页 · 去重后 %d 首" % _music_results_data.size()
		return
	var bili1: Array = await host.music.search_bili(q, 1)
	var added1 := _append_music_results(bili1)
	_enqueue_music_rows(added1)
	music_status.text = "B站第 1 页 %d 首，继续翻第 2 页…" % bili1.size()
	var bili2: Array = await host.music.search_bili(q, 2)
	var bili3: Array = await host.music.search_bili(q, 3)
	var added23 := _append_music_results(bili2)
	added23.append_array(_append_music_results(bili3))
	_enqueue_music_rows(added23)
	_music_search_busy = false
	music_status.text = "B站 %d 首 · 酷我 %d 首 · 去重后 %d 首" % [bili1.size() + bili2.size() + bili3.size(), kuwo.size(), _music_results_data.size()]


func _music_key(s: Dictionary) -> String:
	var src := str(s.get("src", "kuwo"))
	if src == "bili":
		return "bili|" + str(s.get("rid", ""))
	if src == "local":
		return "local|" + str(s.get("path", ""))
	return "kuwo|" + str(s.get("name", "")).to_lower().replace(" ", "") + "|" + str(s.get("artist", "")).to_lower()


func _merge_music_results(groups: Array) -> Array:
	var seen := {}
	var out: Array = []
	for group in groups:
		if not (group is Array):
			continue
		for item in group:
			if not (item is Dictionary):
				continue
			var s: Dictionary = item
			var key := _music_key(s)
			if seen.has(key):
				continue
			seen[key] = true
			out.append(s)
	out.sort_custom(_sort_music_results)
	return out


func _sort_music_results(a: Dictionary, b: Dictionary) -> bool:
	var va := int(a.get("ver", 0))
	var vb := int(b.get("ver", 0))
	if va != vb:
		return va < vb
	var ra := _music_src_rank(str(a.get("src", "")))
	var rb := _music_src_rank(str(b.get("src", "")))
	if ra != rb:
		return ra < rb
	return str(a.get("name", "")) < str(b.get("name", ""))


func _music_src_rank(src: String) -> int:
	match src:
		"local":
			return 0
		"kuwo":
			return 1
		"bili":
			return 2
	return 3


func _music_src_name(src: String) -> String:
	match src:
		"local":
			return "本地"
		"bili":
			return "B站"
		"kuwo":
			return "酷我"
	return "网络"


func _music_src_color(src: String) -> Color:
	match src:
		"local":
			return SAGE
		"bili":
			return BLUE
		"kuwo":
			return CLAY
	return MUTED


func _tape_chip(text: String, angle := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 29)
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_stylebox_override("normal", _style(CARD_ALT, 4, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(TAPE, 4, LINE, 1, 2))
	b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 4, LINE, 1, 0))
	b.rotation = deg_to_rad(angle)
	return b


func _music_switch_tab(key: String) -> void:
	music_tab = key
	if music_results_section:
		music_results_section.visible = key == "results"
	if music_queue_section:
		music_queue_section.visible = key == "queue"
	if music_local_section:
		music_local_section.visible = key == "local"
	for k in music_tab_buttons.keys():
		var b: Button = music_tab_buttons[k]
		var on := str(k) == key
		b.add_theme_stylebox_override("normal", _style(TAPE if on else CARD_ALT, 4, LINE, 1, 0))
		b.add_theme_color_override("font_color", ACCENT_DEEP if on else INK)
		b.rotation = 0.0 if on else deg_to_rad(-1 if str(k) == "results" else 1)
	if music_results_scroll:
		music_results_scroll.scroll_vertical = 0
	if key == "queue":
		_refresh_music_queue()
	elif key == "local":
		_refresh_music_local()


func _music_fav_key(song: Dictionary) -> String:
	var src := str(song.get("src", ""))
	if src == "local":
		return "local|" + str(song.get("path", ""))
	return "%s|%s" % [src, str(song.get("rid", ""))] if str(song.get("rid", "")) != "" else "%s|%s|%s" % [src, str(song.get("name", "")), str(song.get("artist", ""))]


func _is_music_fav(song: Dictionary) -> bool:
	return music_favs.has(_music_fav_key(song))


func _toggle_music_fav(song: Dictionary) -> void:
	var k := _music_fav_key(song)
	if music_favs.has(k):
		music_favs.erase(k)
		show_toast("已取消收藏 · " + str(song.get("name", "")))
	else:
		music_favs[k] = str(song.get("name", ""))
		show_toast("已收藏 · " + str(song.get("name", "")))
	var f := FileAccess.open("user://data/music_fav.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(music_favs))
		f.close()
	_refresh_music_row_state()


func _refresh_music_row_state() -> void:
	# 切歌/收藏只改现有行的书签、底色和红心，不再把几千个节点整表重建。
	for box in [music_results, music_queue, music_local]:
		if box == null:
			continue
		for row in box.get_children():
			if not row.has_meta("song_data"):
				continue
			var song: Dictionary = row.get_meta("song_data")
			var src := str(song.get("src", "kuwo"))
			var now := str(song.get("name", "")) == music_anim_name and (music_anim_src == "" or src == music_anim_src)
			row.add_theme_stylebox_override("panel", _style(CARD_ALT if now else CARD, 12, LINE, 1, 0))
			var bm = row.get_meta("bookmark")
			if bm != null and is_instance_valid(bm):
				bm.visible = now
			var fav = row.get_meta("fav_btn")
			if fav != null and is_instance_valid(fav):
				var fav_color: Color = CLAY if _is_music_fav(song) else SOFT
				var ic = fav.get_meta("icon_control")
				if ic != null and is_instance_valid(ic):
					ic.setup("heart", fav_color, 1.7)
				fav.tooltip_text = "取消收藏" if _is_music_fav(song) else "收藏"


func _load_music_favs() -> void:
	music_favs.clear()
	if not FileAccess.file_exists("user://data/music_fav.json"):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://data/music_fav.json"))
	if j is Dictionary:
		music_favs = j


func _music_row(song: Dictionary, index: int, list: Array, mode := "results") -> PanelContainer:
	var src := str(song.get("src", "kuwo"))
	var now := str(song.get("name", "")) == music_anim_name and (music_anim_src == "" or src == music_anim_src)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _style(CARD_ALT if now else CARD, 12, LINE, 1, 0))
	row.custom_minimum_size = Vector2(0, 54)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	row.add_child(h)
	if mode == "queue":
		h.add_child(_label(str(index + 1), 8, SOFT))
	var bookmark := ColorRect.new()
	bookmark.color = ACCENT
	bookmark.custom_minimum_size = Vector2(3, 34)
	bookmark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bookmark.visible = now
	h.add_child(bookmark)
	var cover := _paper_panel(_music_src_color(src), 12, 0)
	cover.custom_minimum_size = Vector2(44, 44)
	cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var cover_sb: StyleBoxFlat = _style(_music_src_color(src), 12, LINE, 1, 0).duplicate()
	cover_sb.content_margin_left = 0
	cover_sb.content_margin_right = 0
	cover_sb.content_margin_top = 0
	cover_sb.content_margin_bottom = 0
	cover.add_theme_stylebox_override("panel", cover_sb)
	var glyph := _label("♪" if mode != "local" else "♫", 19, CREAM, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(glyph)
	h.add_child(cover)
	var copy := Button.new()
	copy.flat = true
	copy.focus_mode = Control.FOCUS_NONE
	copy.mouse_filter = Control.MOUSE_FILTER_STOP
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.custom_minimum_size = Vector2(0, 54)
	var empty_sb := StyleBoxEmpty.new()
	copy.add_theme_stylebox_override("normal", empty_sb)
	copy.add_theme_stylebox_override("hover", empty_sb)
	copy.add_theme_stylebox_override("pressed", empty_sb)
	copy.pressed.connect(func(): _play_list_index(list, index))
	var copy_v := VBoxContainer.new()
	copy_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	copy_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_theme_constant_override("separation", 0)
	copy.add_child(copy_v)
	var title := _label(str(song.get("name", "")), 10, INK, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_child(title)
	var meta := _label("%s · %s" % [str(song.get("artist", "")) if str(song.get("artist", "")) != "" else "未知歌手", _music_src_name(src)], 8, MUTED)
	meta.clip_text = true
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_child(meta)
	var dl_key := src + "|" + str(song.get("rid", ""))
	var dl_pct := float(music_downloads.get(dl_key, -1.0))
	var progress_slot := Control.new()
	progress_slot.custom_minimum_size = Vector2(0, 4)
	progress_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_child(progress_slot)
	var tape := ProgressBar.new()
	tape.min_value = 0.0
	tape.max_value = 100.0
	tape.value = maxf(0.0, dl_pct)
	tape.show_percentage = false
	tape.visible = dl_pct >= 0.0 and dl_pct < 100.0
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tape.add_theme_stylebox_override("background", _style(PAPER_DEEP, 0, LINE, 0, 0))
	tape.add_theme_stylebox_override("fill", _style(CLAY, 0, Color(0, 0, 0, 0), 0, 0))
	progress_slot.add_child(tape)
	_music_dl_rows[dl_key] = tape
	h.add_child(copy)
	var dur := float(song.get("dur", 0.0))
	var dur_label := _label(_fmt_time(dur) if dur > 0.0 else "—", 8, SOFT)
	dur_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(dur_label)
	var fav_color: Color = CLAY if _is_music_fav(song) else SOFT
	var fav := _icon_btn("heart", 26, Color(0, 0, 0, 0), fav_color, 999)
	fav.tooltip_text = "取消收藏" if _is_music_fav(song) else "收藏"
	fav.pressed.connect(func(): _toggle_music_fav(song))
	h.add_child(fav)
	row.set_meta("song_data", song.duplicate(true))
	row.set_meta("bookmark", bookmark)
	row.set_meta("fav_btn", fav)
	if mode == "local":
		h.add_child(_icon("check", 13, SAGE_DEEP))
		var del := _icon_btn("close", 26, Color(0, 0, 0, 0), MUTED, 999)
		del.tooltip_text = "删除本地文件"
		del.pressed.connect(func():
			host.music.delete_local(song)
			show_toast("已从本地曲库删除")
			_refresh_music_local()
		)
		h.add_child(del)
	elif mode == "queue":
		var rm := _icon_btn("close", 26, Color(0, 0, 0, 0), MUTED, 999)
		rm.tooltip_text = "从队列移除"
		rm.pressed.connect(func():
			host.music.remove_from_queue(index)
			_refresh_music_queue()
		)
		h.add_child(rm)
	else:
		var dl := _icon_btn("download", 26, Color(0, 0, 0, 0), MUTED, 999)
		dl.tooltip_text = "下载到本地曲库"
		dl.pressed.connect(func(): _download_song(song))
		h.add_child(dl)
	var tap := func(ev):
		var pressed := false
		if ev is InputEventMouseButton:
			pressed = ev.pressed
		elif ev is InputEventScreenTouch:
			pressed = ev.pressed
		if pressed:
			_play_list_index(list, index)
	cover.gui_input.connect(tap)
	return row


func _play_list_index(list: Array, index: int) -> void:
	if host.music == null or index < 0 or index >= list.size():
		return
	host.music.play_from(list, index)
	var s: Dictionary = list[index]
	music_status.text = "正在准备：%s · %s…" % [str(s.get("name", "")), _music_src_name(str(s.get("src", "")))]


func _reset_music_results(data: Array) -> void:
	_music_results_data = data
	_music_seen_keys.clear()
	for s in data:
		if s is Dictionary:
			_music_seen_keys[_music_key(s)] = true
	_refresh_music_results()


func _append_music_results(items: Array) -> Array:
	var added: Array = []
	for item in items:
		if not (item is Dictionary):
			continue
		var s: Dictionary = item
		var key := _music_key(s)
		if _music_seen_keys.has(key):
			continue
		_music_seen_keys[key] = true
		_music_results_data.append(s)
		added.append(s)
	return added


func _enqueue_music_rows(items: Array) -> void:
	if items.is_empty():
		return
	var start := _music_results_data.size() - items.size()
	for i in range(items.size()):
		_music_build_queue.append({"song": items[i], "index": start + i})
	_music_build_step(_music_build_gen)


func _refresh_music_results() -> void:
	if music_results == null:
		return
	_music_build_gen += 1
	_music_build_queue.clear()
	_music_build_cursor = 0
	_music_dl_rows.clear()
	for c in music_results.get_children():
		music_results.remove_child(c)
		c.queue_free()
	if _music_results_data.is_empty():
		music_results.add_child(_label("搜一首试试，牛牛会陪你听。", 10, MUTED, false, true))
		return
	for i in range(_music_results_data.size()):
		_music_build_queue.append({"song": _music_results_data[i], "index": i})
	_music_build_step(_music_build_gen)


func _music_build_step(gen: int) -> void:
	if gen != _music_build_gen or music_results == null:
		return
	while _music_build_cursor < _music_build_queue.size():
		var made := 0
		while _music_build_cursor < _music_build_queue.size() and made < 6:
			var item: Dictionary = _music_build_queue[_music_build_cursor]
			_music_build_cursor += 1
			music_results.add_child(_music_row(item["song"], int(item["index"]), _music_results_data))
			made += 1
		if _music_build_cursor >= _music_build_queue.size():
			break
		await get_tree().process_frame
		if gen != _music_build_gen:
			return


func _set_music_download_row(dl_key: String, pct: float) -> void:
	var tape = _music_dl_rows.get(dl_key)
	if tape != null and is_instance_valid(tape):
		tape.visible = pct >= 0.0 and pct < 100.0
		if pct >= 0.0:
			tape.value = pct
	else:
		_music_dl_rows.erase(dl_key)


func _prune_music_dl_rows() -> void:
	for k in _music_dl_rows.keys():
		var tape = _music_dl_rows[k]
		if tape == null or not is_instance_valid(tape):
			_music_dl_rows.erase(k)


func _play_search_song(song: Dictionary) -> void:
	var idx := _music_results_data.find(song)
	_play_list_index(_music_results_data, idx if idx >= 0 else 0)


func _download_song(song: Dictionary) -> void:
	var dl_key := str(song.get("src", "kuwo")) + "|" + str(song.get("rid", ""))
	music_downloads[dl_key] = 0.0
	_set_music_download_row(dl_key, 0.0)
	music_status.text = "正在下载…"
	var p: String = await host.music.download_song(song, host.music.download_dir())
	music_downloads.erase(dl_key)
	_set_music_download_row(dl_key, -1.0)
	if p != "":
		music_status.text = "已存到本地曲库"
		_refresh_music_local()
	else:
		music_status.text = "下载失败，换一首试试"


func _on_music_download_progress(rid: String, pct: float) -> void:
	for k in music_downloads.keys():
		if str(k).ends_with("|" + rid):
			music_downloads[k] = pct
			_set_music_download_row(str(k), pct)


func _refresh_music_queue() -> void:
	if music_queue == null or host.music == null:
		return
	_prune_music_dl_rows()
	for c in music_queue.get_children():
		c.queue_free()
	var pl: Array = host.music.playlist
	if pl.is_empty():
		music_queue.add_child(_label("队列是空的，点一首歌再进来。", 10, MUTED, false, true))
		return
	for i in range(pl.size()):
		var s: Dictionary = pl[i]
		music_queue.add_child(_music_row(s, i, pl, "queue"))


func _refresh_music_local() -> void:
	if music_local == null or host.music == null:
		return
	_prune_music_dl_rows()
	for c in music_local.get_children():
		c.queue_free()
	var files: Array = host.music.local_files(host.music.download_dir())
	if files.is_empty():
		music_local.add_child(_label("本地曲库还没有歌，下载一首就会出现在这里。", 10, MUTED, false, true))
		return
	for i in range(files.size()):
		var s: Dictionary = files[i]
		music_local.add_child(_music_row(s, i, files, "local"))


func _music_scroll_to(key: String) -> void:
	_music_switch_tab(key)


func open_music(return_to := "") -> void:
	music_return_to = return_to
	open_page("music")


func _music_tick() -> void:
	if host.music == null:
		return
	var pr: Vector2 = host.music.progress()
	if music_progress and pr.y > 0.0:
		music_progress.max_value = pr.y
		music_progress.value = pr.x
	if music_progress_knob and music_progress_track and music_progress_track.size.x > 0.0:
		var ratio := clampf(pr.x / maxf(0.001, pr.y), 0.0, 1.0)
		music_progress_knob.position = Vector2(4.0 + ratio * maxf(0.0, music_progress_track.size.x - 8.0), 6.0)
	if music_cur:
		music_cur.text = _fmt_time(pr.x)
	if music_total:
		music_total.text = _fmt_time(pr.y)
	if music_volume:
		music_volume.set_value_no_signal(host.music.volume)


func _fmt_time(sec: float) -> String:
	var s := int(maxf(0.0, sec))
	return "%d:%02d" % [s / 60, s % 60]


# ── 商店 / 签到 / 成就 / 日记页 ─────────────────────────

func _shop_cat_button(cat: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = cat
	b.custom_minimum_size = Vector2(58, 30)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", MUTED)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_stylebox_override("normal", _style(CARD_ALT, 999, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(CARD_ALT, 999, LINE, 1, 1))
	b.pressed.connect(func():
		shop_category = cat
		_update_shop_copy(true)
	)
	return b


func _update_shop_copy(rebuild_grid := false) -> void:
	if shop == null:
		return
	if shop_balance and affection:
		shop_balance.text = "🪙 %d" % affection.coins
	if shop_hint and affection:
		var left: int = int(shop.remaining_today())
		var tip: String = shop.today_tip()
		shop_hint.text = "今日还可投喂 %d 次%s" % [left, (" · " + tip) if tip != "" else ""]
		shop_hint.add_theme_color_override("font_color", ACCENT if left <= 0 else MUTED)
	var cat_changed := shop_category != _shop_ui_cat
	if shop_cat_row and cat_changed:
		for b in shop_cat_row.get_children():
			if b is Button:
				var cat := str(b.text)
				var on := cat == shop_category
				b.add_theme_stylebox_override("normal", _style(TAPE if on else CARD_ALT, 999, ACCENT if on else LINE, 1, 0))
				b.add_theme_color_override("font_color", INK if on else MUTED)
		_shop_ui_cat = shop_category
	if shop_grid:
		var building := _shop_build_cursor < _shop_build_queue.size()
		if rebuild_grid or cat_changed or (shop_grid.get_child_count() == 0 and not building):
			_shop_build_gen += 1
			_shop_build_cursor = 0
			_shop_build_queue = shop.products(shop_category)
			for c in shop_grid.get_children():
				shop_grid.remove_child(c)
				c.queue_free()
			_shop_ui_selected = ""
			var ids: Array = []
			for p in _shop_build_queue:
				ids.append(str(p["id"]))
			if _shop_build_queue.is_empty():
				shop_selected = ""
				shop_grid.add_child(_label("这个分类今天空着。", 11, MUTED))
				if shop_feed_btn:
					shop_feed_btn.disabled = true
			else:
				if not ids.has(shop_selected):
					shop_selected = str(_shop_build_queue[0]["id"])
				_shop_select(shop_selected, true)
				_shop_build_step(_shop_build_gen)
			if shop_scroll:
				shop_scroll.scroll_vertical = 0
	if shop_feed_log and (rebuild_grid or (shop_feed_log_box and shop_feed_log_box.visible)):
		for c in shop_feed_log.get_children():
			c.queue_free()
		var log: Array = shop.feed_log()
		if log.is_empty():
			var empty := _label("还没有投喂记录", 10, MUTED)
			empty.clip_text = true
			shop_feed_log.add_child(empty)
		else:
			for i in range(mini(3, log.size())):
				var r: Dictionary = log[i]
				var row_log := _label("%s · %s" % [str(r.get("time", "")), str(r.get("name", "")), ], 10, MUTED)
				row_log.clip_text = true
				row_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				shop_feed_log.add_child(row_log)


func _shop_build_step(gen: int) -> void:
	if gen != _shop_build_gen or shop_grid == null:
		return
	while _shop_build_cursor < _shop_build_queue.size():
		var made := 0
		while _shop_build_cursor < _shop_build_queue.size() and made < 6:
			var p: Dictionary = _shop_build_queue[_shop_build_cursor]
			_shop_build_cursor += 1
			var card := _shop_card(p)
			shop_grid.add_child(card)
			if str(p["id"]) == shop_selected:
				card.add_theme_stylebox_override("normal", _shop_card_style(CARD, ACCENT, 2, 2))
			made += 1
		if _shop_build_cursor >= _shop_build_queue.size():
			break
		# call_deferred 会在同一 idle 周期内继续跑；await 才是真正让出一帧。
		await get_tree().process_frame
		if gen != _shop_build_gen:
			return
	_shop_build_queue = []


func _shop_has_card(id: String) -> bool:
	if shop_grid == null:
		return false
	for c in shop_grid.get_children():
		if c.has_meta("product_id") and str(c.get_meta("product_id")) == id:
			return true
	return false


func _shop_card_style(bg: Color, border: Color, border_w := 1, shadow := 0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _style(bg, 14, border, border_w, shadow).duplicate()
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _shop_card(p: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("product_id", str(p["id"]))
	var tint := Color(str(p.get("tint", "#8A7F6E")))
	b.add_theme_stylebox_override("normal", _shop_card_style(CARD, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _shop_card_style(CARD, tint, 1, 2))
	b.add_theme_stylebox_override("pressed", _shop_card_style(CARD, LINE, 1, 1))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 7
	v.offset_right = -7
	v.offset_top = 7
	v.offset_bottom = -7
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_path := str(p.get("icon", ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		# 用固定高度的 Control 包住 TextureRect：TextureRect 的原图宽度
		# 会把 GridContainer 的最小宽度撑大，导致两列卡右侧被裁掉。
		var icon_box := Control.new()
		icon_box.custom_minimum_size = Vector2(0, 66)
		icon_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_box.clip_contents = true
		icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := _texture(icon_path, Vector2(0, 66))
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_box.add_child(icon)
		v.add_child(icon_box)
	else:
		var paper := _paper_panel(tint, 12, 0)
		paper.custom_minimum_size = Vector2(0, 66)
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glyph := _label(str(p.get("name", "食")).substr(0, 1), 24, CREAM, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		paper.add_child(glyph)
		v.add_child(paper)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 4)
	var name_label := _label(str(p["name"]), 13, INK, true)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	name_row.add_child(_label(str(p.get("cat", "")), 8, tint, true))
	v.add_child(name_row)
	var mood: int = int(p.get("mood", 0))
	var aff: int = int(p.get("affection", 0))
	var note := _label("心情 %+d · 好感 %+d" % [mood, aff], 9, MUTED)
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(note)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 3)
	var price: int = int(shop.price_for(str(p["id"])))
	bottom.add_child(_icon("coin", 12, ACCENT, 1.4))
	bottom.add_child(_label("%d" % price, 11, ACCENT, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sp)
	var side := str(p.get("side", ""))
	var badge := _label("有代价" if side != "" else "安心吃", 8, DANGER if side != "" else SAGE_DEEP)
	bottom.add_child(badge)
	v.add_child(bottom)
	b.add_child(v)
	b.gui_input.connect(_shop_card_drag)
	b.pressed.connect(func():
		if _shop_drag_moved:
			_shop_drag_moved = false
			return
		_shop_select(str(p["id"]))
	)
	return b


func _shop_card_drag(event: InputEvent) -> void:
	if shop_scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_shop_drag_y = event.position.y
			_shop_drag_moved = false
		return
	if event is InputEventScreenDrag:
		var dy: float = event.position.y - _shop_drag_y
		if absf(dy) >= 1.0:
			_shop_drag_y = event.position.y
			_shop_drag_moved = true
			shop_scroll.scroll_vertical = int(shop_scroll.scroll_vertical - dy)
			shop_scroll.accept_event()


func _shop_select(id: String, restyle := true) -> void:
	shop_selected = id
	var p: Dictionary = shop.product(id)
	if shop_feed_btn == null:
		return
	var info := shop_feed_btn.get_parent().get_child(0) as VBoxContainer
	if info == null:
		return
	var label := info.get_child(1) as Label
	if label == null:
		return
	label.text = "%s · %d 币" % [str(p.get("name", "")), shop.price_for(id)]
	if shop_selected_detail:
		var side := str(p.get("side", ""))
		var effect := str(p.get("effect", ""))
		var line2 := "糖 %d g · 热量 %d · 健康 %+d" % [
			int(p.get("sugar", 0)), int(p.get("kcal", 0)), int(p.get("health", 0))
		]
		if side != "":
			line2 = "代价：" + side
		elif effect != "":
			line2 = effect
		shop_selected_detail.text = "心情 %+d · 好感 %+d · 饱 +%d\n%s" % [
			int(p.get("mood", 0)), int(p.get("affection", 0)), int(p.get("satiety", 0)), line2
		]
		shop_selected_detail.add_theme_color_override("font_color", DANGER if side != "" else SOFT)
	shop_feed_btn.disabled = not shop.can_buy(id).get("ok", false)
	if restyle or id != _shop_ui_selected:
		for c in shop_grid.get_children():
			if c.has_meta("product_id"):
				var sel := str(c.get_meta("product_id")) == id
				c.add_theme_stylebox_override("normal", _shop_card_style(CARD, ACCENT if sel else LINE, 2 if sel else 1, 2 if sel else 0))
		_shop_ui_selected = id


func _shop_feed() -> void:
	if shop_selected == "":
		return
	var res: Dictionary = shop.feed(shop_selected)
	if not bool(res.get("ok", false)):
		show_toast(str(res.get("reason", "投喂失败")))
		_update_shop_copy()
		return
	var p: Dictionary = res["product"]
	var eff: Dictionary = res["effects"]
	host._act_once("Eat", 1.5)
	host._play_sfx("pop", 1.05)
	host._pop_hearts(2 + int(eff.get("affection", 0) / 10.0))
	host._show_bubble(str(res.get("special", "很好吃，谢谢主人。")))
	var g: Dictionary = res.get("growth", {})
	var sugar_note := ""
	if not g.is_empty():
		var bits: Array = []
		if float(g.get("sugar", 0.0)) != 0.0:
			bits.append("糖 +%d g" % int(g.get("sugar", 0)))
		if float(g.get("energy", 0.0)) != 0.0:
			bits.append("精力 +%d" % int(g.get("energy", 0)))
		if float(g.get("stress", 0.0)) != 0.0:
			bits.append("压力 %+d" % int(g.get("stress", 0)))
		if float(g.get("immune", 0.0)) != 0.0:
			bits.append("免疫 %+d" % int(g.get("immune", 0)))
		if bits.size() > 0:
			sugar_note = " · " + " · ".join(bits)
	show_toast("%s · 好感 +%d · 饱腹 +%d · 心情 +%d%s" % [str(p.get("name", "")), int(eff.get("affection", 0)), int(eff.get("satiety", 0)), int(eff.get("mood", 0)), sugar_note])
	if not g.is_empty() and float(g.get("sugar_today", 0.0)) > 40.0:
		host._show_bubble("今天糖分有点多了，牛牛会记住这个味道。")
	shop_selected = ""
	_update_shop_copy()
	_update_home_copy()
	affection.check_achievements()
	_refresh_profile_stats()
	_refresh_profile_axes()


func _update_signin_copy() -> void:
	if affection == null or signin_grid == null:
		return
	var dt := Time.get_datetime_dict_from_system()
	var year := int(dt["year"])
	var month := int(dt["month"])
	signin_month.text = "%d 年 %d 月" % [year, month]
	signin_streak.text = "连续签到 %d 天 · 当前牛牛币 %d" % [affection.checkin_streak, affection.coins]
	if signin_claim_btn:
		var done: bool = affection.last_checkin == _today()
		signin_claim_btn.text = "今日已签到" if done else "盖章签到"
		signin_claim_btn.disabled = done
	for c in signin_grid.get_children():
		c.queue_free()
	var days: int = _days_in_month(year, month)
	var first_week: int = _weekday(year, month, 1)
	for i in range(first_week):
		var blank := Control.new()
		blank.custom_minimum_size = Vector2(62, 48)
		signin_grid.add_child(blank)
	for d in range(1, days + 1):
		var day := "%04d-%02d-%02d" % [year, month, d]
		var done: bool = bool(affection.checkin_for(day))
		var today: bool = day == _today()
		var cell := _paper_panel(CARD_ALT if done else (CARD if today else Color(0, 0, 0, 0)), 10, 0)
		cell.custom_minimum_size = Vector2(62, 48)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := _label(str(d), 13, INK if done or today else SOFT, done or today)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(l)
		signin_grid.add_child(cell)


func _days_in_month(year: int, month: int) -> int:
	var m := month
	if m == 2:
		return 29 if (year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)) else 28
	if m in [4, 6, 9, 11]:
		return 30
	return 31


func _weekday(year: int, month: int, day: int) -> int:
	var y := year
	var m := month
	if m < 3:
		m += 12
		y -= 1
	var k := y % 100
	var j: int = int(float(y) / 100.0)
	var q1 := int(float(13 * (m + 1)) / 5.0)
	var q2 := int(float(k) / 4.0)
	var q3 := int(float(j) / 4.0)
	var h: int = int(day + q1 + k + q2 + q3 + 5 * j) % 7
	return (h + 6) % 7


func _today() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func _do_checkin() -> void:
	if affection == null:
		return
	var r: Dictionary = affection.checkin()
	if bool(r.get("ok", false)):
		show_toast("签到成功 · 牛牛币 +%d" % int(r.get("reward", 30)))
	else:
		show_toast(str(r.get("message", "今天已经签到过了")))
	_update_signin_copy()
	_update_home_copy()
	_refresh_profile_stats()


func _refresh_achievements() -> void:
	if achievements_box == null or affection == null:
		return
	for c in achievements_box.get_children():
		c.queue_free()
	var defs: Array = affection.achievement_defs()
	for a in defs:
		var id := str(a["id"])
		var got: bool = bool(affection.unlocked.has(id))
		var card := _paper_panel(CARD if got else Color("#F2EADB"), 14, 0)
		achievements_box.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		row.add_child(_icon("medal", 28, ACCENT if got else SOFT, 1.6))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 1)
		row.add_child(v)
		v.add_child(_label(str(a["name"]), 12, INK if got else MUTED, true))
		v.add_child(_label(str(a["desc"]), 9, MUTED))
		row.add_child(_label("+%d" % int(a.get("reward", 20)), 10, ACCENT if got else SOFT, true))
		if got:
			row.add_child(_icon("check", 18, SAGE_DEEP))


func _refresh_diary_page(full := true) -> void:
	if diary_page_list == null or make_diary == null:
		return
	if full:
		for c in diary_page_list.get_children():
			c.queue_free()
		diary_page_keys.clear()
		diary_page_shown = 0
		diary_page_more_btn = null
	elif diary_page_more_btn != null:
		diary_page_more_btn.queue_free()
		diary_page_more_btn = null
	var entries: Array = make_diary.entries()
	if entries.is_empty():
		diary_page_list.add_child(_label("还没有日记。点右上角「写一篇」，或随时写一句「心里话」。", 12, MUTED, false, true))
		return
	# 每天只留一篇长日记；「心里话」不按天合并，想写几条就留几条。
	var seen := {}
	var eligible: Array = []
	for e in entries:
		var source := str(e.get("source", ""))
		var day_key := str(e.get("date", ""))
		if source != "heart":
			if seen.has(day_key):
				continue
			seen[day_key] = true
		eligible.append(e)
	var target := mini(diary_page_limit, eligible.size())
	var from_i := 0 if full else diary_page_shown
	for i in range(from_i, target):
		var e: Dictionary = eligible[i]
		var key := "%s|%s|%s|%s" % [str(e.get("source", "")), str(e.get("date", "")), str(e.get("title", "")), str(e.get("text", "")).hash()]
		if diary_page_keys.has(key):
			continue
		diary_page_keys[key] = true
		var card := _paper_panel(CARD, 18, 0)
		_add_fold(card)
		diary_page_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var top := HBoxContainer.new()
		top.add_child(_label(str(e.get("date", "")), 11, MUTED, true))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(sp)
		top.add_child(_label(str(e.get("title", "牛牛的日记")), 10, SOFT))
		v.add_child(top)
		v.add_child(_label(str(e.get("text", "")), 13, INK, false, true))
	diary_page_shown = target
	if target < eligible.size():
		var more := _text_button("加载更早的日记", false, 42)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.pressed.connect(func():
			diary_page_limit += 20
			_refresh_diary_page(false)
		)
		diary_page_list.add_child(more)
		diary_page_more_btn = more


func _write_diary_now_page() -> void:
	pass


# ── 图片收藏 ─────────────────────────────────────────────

func open_gallery(mode := "view") -> void:
	gallery_mode = mode
	gallery_selected = ""
	if gallery_selected_actions:
		gallery_selected_actions.visible = false
	gallery_show_limit = 48
	if current_page == "gallery":
		_refresh_gallery()
	else:
		open_page("gallery")


func _refresh_gallery(full := true) -> void:
	if gallery_grid == null or gallery == null:
		return
	var prev_shown := 0 if full else gallery_shown
	if full:
		for c in gallery_grid.get_children():
			c.queue_free()
		gallery_tiles.clear()
		gallery_shown = 0
		gallery_more_btn = null
	elif gallery_more_btn != null:
		gallery_more_btn.queue_free()
		gallery_more_btn = null
	var files: Array = gallery.files()
	gallery_status.text = "收藏 %d 张 · 只存本机" % files.size()
	if files.is_empty():
		gallery_status.text = "还没有图片，点右上角「从相册 +」"
		return
	var shown := mini(gallery_show_limit, files.size())
	_append_gallery_tiles(files, prev_shown, shown)
	gallery_shown = shown
	if files.size() > shown:
		var more := _text_button("加载更多 · 还有 %d 张" % (files.size() - shown), false, 42)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.pressed.connect(func():
			gallery_show_limit += 48
			_refresh_gallery(false)
		)
		gallery_grid.add_child(more)
		gallery_more_btn = more


func _append_gallery_tiles(files: Array, from_i: int, to_i: int) -> void:
	for i in range(from_i, to_i):
		if i < 0 or i >= files.size():
			break
		var f: Dictionary = files[i]
		var path := str(f["path"])
		if gallery_tiles.has(path):
			continue
		var thumb := ""
		if gallery.has_method("thumb_path"):
			thumb = str(gallery.thumb_path(path))
		if thumb == "":
			gallery.queue_thumb(path)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(146, 144)
		b.add_theme_stylebox_override("normal", _style(CARD, 12, LINE, 1, 0))
		b.add_theme_stylebox_override("hover", _style(CARD_ALT, 12, LINE, 1, 3))
		b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 12, LINE, 1, 0))
		var tr := TextureRect.new()
		tr.texture = _texture_from_path(thumb, Vector2(120, 120))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 5
		tr.offset_right = -5
		tr.offset_top = 5
		tr.offset_bottom = -5
		b.add_child(tr)
		gallery_tiles[path] = tr
		b.set_meta("path", path)
		b.pressed.connect(func():
			gallery_selected = path
			gallery_selected_actions.visible = true
			_show_image_preview(gallery_selected)
		)
		gallery_grid.add_child(b)


func _pick_chat_image() -> void:
	# 聊天里的图片按钮直接选相册，不再先跳到“图片收藏”中转。
	_ensure_page("gallery")
	if file_dlg == null:
		show_toast("图片选择器还没准备好")
		return
	gallery_mode = "chat"
	_pick_gallery_file()


func _pick_gallery_file() -> void:
	if file_dlg == null:
		_ensure_page("gallery")
	if file_dlg == null:
		show_toast("图片选择器还没准备好")
		return
	file_dlg.popup_centered_ratio(0.82)


func _on_gallery_file(path: String) -> void:
	if gallery == null:
		return
	if gallery_import_busy or chat_sticker_busy:
		show_toast("上一张还在处理，稍等一下")
		return
	if gallery_mode == "sticker_upload":
		chat_sticker_busy = true
		if chat_sticker_status:
			chat_sticker_status.text = "正在上传到牛牛表情包…"
		if sticker_status:
			sticker_status.text = "正在上传到牛牛表情包…"
		gallery.submit_job("sticker_upload", path, {"mode": "sticker_upload", "tags": _sticker_context_tags()})
		return
	if gallery_mode == "sticker":
		_make_chat_sticker_from_image(path)
		return
	gallery_import_busy = true
	if gallery_status:
		gallery_status.text = "正在导入图片…"
	gallery.submit_job("gallery_add", path, {"mode": gallery_mode})


func _poll_image_jobs() -> void:
	if gallery == null or not gallery.has_method("poll_results"):
		return
	var results: Array = gallery.poll_results()
	for r in results:
		var kind := str(r.get("kind", ""))
		var ok := bool(r.get("ok", false))
		var meta: Dictionary = r.get("meta", {})
		var path := str(r.get("path", ""))
		if kind == "thumb_backfill":
			if ok:
				var tr: TextureRect = gallery_tiles.get(path, null)
				if tr:
					tr.texture = _texture_from_path(str(r.get("thumb", "")), Vector2(120, 120))
			continue
		if kind == "sticker_thumb":
			if ok:
				var tex := _texture_from_path(str(r.get("thumb", "")), Vector2(80, 80))
				var ctr: TextureRect = chat_sticker_tiles.get(path, null)
				if ctr:
					ctr.texture = tex
				var rtr: TextureRect = sticker_tiles.get(path, null)
				if rtr:
					rtr.texture = tex
			continue
		if kind == "gallery_add":
			gallery_import_busy = false
			if not ok:
				if gallery_status:
					gallery_status.text = "导入失败，换一张试试"
				show_toast("这张图读不出来")
				continue
			if str(meta.get("mode", "")) == "chat":
				gallery_selected = path
				_gallery_look()
				show_toast("图片已选好，发给牛牛看看")
			else:
				_refresh_gallery()
				show_toast("已放进图片收藏")
			continue
		if kind == "sticker_upload" or kind == "sticker_cutout":
			if ok:
				_finish_sticker_job(path, meta)
			else:
				chat_sticker_busy = false
				if chat_sticker_status:
					chat_sticker_status.text = "这张图没读出来，再换一张试试"
				show_toast("表情处理失败")
			_refresh_stickers()


func _gallery_look() -> void:
	if gallery_selected == "":
		return
	var img := _load_bounded_image(gallery_selected, 1600)
	if img == null or img.is_empty():
		return
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	host._set_chat_pic(img)
	if chat_pic_tex:
		chat_pic_tex.texture = ImageTexture.create_from_image(img)
	if chat_pic_label:
		chat_pic_label.text = "已选择一张图 · 发送给牛牛看看"
	host.chat_pic_path = gallery_selected
	host.chat_pic_kind = "image"
	if affection:
		affection.register_gallery_share()
	# 保留 page_stack：从「我的 → 图片收藏 → 让牛牛看看」进聊天后，
	# 返回键应先回图片收藏，再回我的，而不是直接掉到主页。
	open_page("chat")
	show_toast("把图发给牛牛看看")


func _gallery_make() -> void:
	if gallery_selected == "" or gallery == null:
		return
	if gallery_import_busy or chat_sticker_busy:
		show_toast("上一张还在处理，稍等一下")
		return
	chat_sticker_busy = true
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	gallery.submit_job("sticker_cutout", gallery_selected, {"mode": "sticker_cutout", "tags": ["daily"]})
	show_toast("牛牛正在把这张图裁成表情…")


func _gallery_delete() -> void:
	if gallery_selected == "" or gallery == null:
		return
	gallery.remove_file(gallery_selected)
	gallery_selected = ""
	gallery_selected_actions.visible = false
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	_refresh_gallery()
	show_toast("已移除这张图")


func _delete_preview_sticker() -> void:
	if preview_path == "":
		return
	var err := DirAccess.remove_absolute(preview_path)
	if err != OK:
		show_toast("删除失败，再试一次")
		return
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	_refresh_stickers()
	if chat_sticker_grid:
		_refresh_chat_stickers()
	show_toast("已删除这张表情")


func _show_image_preview(path: String) -> void:
	if preview_tex == null or path == "":
		return
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var img := _load_bounded_image(path, 1600)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	preview_tex.texture = tex
	preview_path = path
	preview_gallery_bar.visible = gallery_page != null and gallery_page.visible and gallery_selected != ""
	var is_sticker := path.contains("/stickers/") or path.contains("\\stickers\\")
	preview_sticker_bar.visible = is_sticker and not preview_gallery_bar.visible
	preview_overlay.visible = true


# ── 页面切换 / 导航 ─────────────────────────────────────

func _ensure_page(key: String) -> void:
	var page: Control = null
	match key:
		"chat":
			if chat_page == null:
				_build_chat()
			page = chat_page
		"records":
			if records_page == null:
				_build_records()
			page = records_page
		"profile":
			if profile_page == null:
				_build_profile()
			page = profile_page
		"music":
			if music_page == null:
				_build_music()
			page = music_page
		"shop":
			if shop_page == null:
				_build_shop()
			page = shop_page
		"signin":
			if signin_page == null:
				_build_signin()
			page = signin_page
		"achievements":
			if achievements_page == null:
				_build_achievements()
			page = achievements_page
		"diary":
			if diary_page == null:
				_build_diary_page()
			page = diary_page
		"gallery":
			if gallery_page == null:
				_build_gallery()
			page = gallery_page
	# 懒加载页面会比导航/Toast 晚加入 root；压到首页之上、浮层之下，避免盖住底栏。
	if page and root and page.get_parent() == root and root.get_child_count() > 1:
		root.move_child(page, 1)


func open_page(key: String, from_back := false) -> void:
	var page_key := key
	var record_tab_override := ""
	if page_key == "settings":
		page_key = "profile"
	elif page_key == "stickers":
		page_key = "records"
		record_tab_override = "stickers"
	var allowed := ["home", "", "chat", "records", "profile", "music", "shop", "signin", "achievements", "diary", "gallery"]
	if allowed.find(page_key) < 0:
		# 未知页面直接回首页；否则会出现“首页可见但底栏被隐藏”的假死状态。
		page_key = "home"
	if page_key == "home" or page_key == "":
		_close_chat_sticker_drawer()
		page_stack.clear()
		_go_home()
		return
	_close_chat_sticker_drawer()
	if not current_page.is_empty() and current_page == page_key:
		return
	if not from_back and not current_page.is_empty() and current_page != page_key:
		page_stack.append(current_page)
	_ensure_page(page_key)
	if not record_tab_override.is_empty():
		_switch_record_tab(record_tab_override)
	page_open = true
	current_page = page_key
	if page_key != "music":
		_music_spin(false)
	for p in [home_page, chat_page, records_page, profile_page, music_page, shop_page, signin_page, achievements_page, diary_page, gallery_page]:
		if p:
			p.visible = false
	var target: Control = null
	var nav_on := false
	match page_key:
		"chat":
			target = chat_page
			_load_chat()
			host.chat_open = true
			host.chat_wanted_open = true
			if host.chat_win:
				host.chat_win.visible = false
		"records":
			target = records_page
			nav_on = false
			_switch_record_tab(active_record_tab)
		"profile":
			target = profile_page
			nav_on = true
			sync_from_cfg()
			_refresh_log()
			if affection:
				notify_check.button_pressed = affection.notify_on
			_sync_poke_freq_buttons()
		"music":
			target = music_page
			if host.music:
				_on_music_track(host.music.cur_title, host.music.cur_artist)
				_on_music_state(host.music.is_playing())
			_update_profile_music()
			_music_tick()
			call_deferred("_refresh_music_local")
			call_deferred("_refresh_music_queue")
		"shop":
			target = shop_page
			_update_shop_copy()
		"signin":
			target = signin_page
			_update_signin_copy()
		"achievements":
			target = achievements_page
			_refresh_achievements()
		"diary":
			target = diary_page
			diary_page_limit = 20
			if make_diary and make_diary.has_method("invalidate"):
				make_diary.invalidate()
			_refresh_diary_page()
			diary_page_status.text = "牛牛自己的日记 · 本地"
		"gallery":
			target = gallery_page
			gallery_show_limit = 48
			_refresh_gallery()
		_:
			target = home_page
	if target:
		target.visible = true
		_fade_in(target)
	_focus_camera(page_key)
	_show_nav(nav_on)
	if page_key != "chat":
		host.chat_open = false
		host.chat_wanted_open = false
		if chat_input:
			chat_input.release_focus()
	if page_key in ["home", "chat", "profile"]:
		_update_nav_active(page_key)
	else:
		_update_nav_active("home")


func close_page() -> void:
	# 从图片收藏、商店、设置等子页返回时，先回到打开它的上一页；
	# 只有历史栈空了才回主页。否则从聊天进图库，返回会直接掉回主页。
	if not page_stack.is_empty():
		var back: String = str(page_stack.pop_back())
		open_page(back, true)
		return
	_go_home()


func _go_home() -> void:
	page_open = false
	current_page = ""
	_music_spin(false)
	_close_chat_sticker_drawer()
	for p in [chat_page, records_page, profile_page, music_page, shop_page, signin_page, achievements_page, diary_page, gallery_page]:
		if p:
			p.visible = false
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	_show_home(true)
	_show_nav(true)
	_update_nav_active("home")
	_focus_camera("home")
	host.chat_open = false
	host.chat_wanted_open = false
	if chat_input:
		chat_input.release_focus()


func _show_home(animate := true) -> void:
	home_page.visible = true
	if animate:
		_fade_in(home_page)
	_update_nav_active("home")


func _focus_camera(page_key: String) -> void:
	if host.cam == null:
		return
	var target_size := 3.05
	var target_y := -0.21
	if page_key == "chat" or page_key == "records":
		target_size = 2.30
		target_y = 0.18
	if camera_tween:
		camera_tween.kill()
	camera_tween = create_tween()
	camera_tween.set_parallel(true)
	camera_tween.tween_property(host.cam, "size", target_size, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	camera_tween.tween_property(host.cam, "position", Vector3(0, target_y, 5), 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _fade_in(target: Control) -> void:
	target.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(target, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _show_nav(visible_now: bool) -> void:
	nav_visible = visible_now
	if nav_panel:
		nav_panel.visible = visible_now


func _update_nav_active(key: String) -> void:
	for k in nav_items:
		var d: Dictionary = nav_items[k]
		var b: Button = d["button"]
		var ic = d["icon"]
		var l: Label = d["label"]
		if k == key:
			b.add_theme_stylebox_override("normal", _style(CARD_ALT, 20, LINE, 1, 0))
			ic.setup({"home": "home", "chat": "chat", "profile": "user"}[k], INK, 1.8)
			l.add_theme_color_override("font_color", INK)
		else:
			b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 20, Color(0, 0, 0, 0), 0))
			ic.setup({"home": "home", "chat": "chat", "profile": "user"}[k], MUTED, 1.5)
			l.add_theme_color_override("font_color", MUTED)


func _on_nav_pressed(key: String) -> void:
	page_stack.clear()
	if key == "home":
		_go_home()
	elif key == "chat":
		open_page("chat", true)
	elif key == "profile":
		open_page("profile", true)


# ── Toast / 主动横幅 ─────────────────────────────────────

func show_toast(text: String, duration := 2.4) -> void:
	if toast_panel == null:
		return
	toast_label.text = text
	toast_panel.visible = true
	toast_panel.modulate.a = 0.0
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.16)
	toast_tween.tween_interval(duration)
	toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.22)
	toast_tween.tween_callback(func(): toast_panel.visible = false)


func _on_poke(text: String, kind: String) -> void:
	poke_label.text = text
	poke_banner.visible = true
	poke_banner.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(poke_banner, "modulate:a", 1.0, 0.18)
	tw.tween_interval(5.0)
	tw.tween_property(poke_banner, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func(): poke_banner.visible = false)
	if kind == "hungry":
		poke_label.text = text + "  去小卖部 →"
		if shop_hint:
			shop_hint.text = "牛牛饿了，去投喂它"


# ── 每帧 ─────────────────────────────────────────────────

func tick(delta: float) -> void:
	if current_page == "chat":
		_update_chat_keyboard()
		if chat_empty_note:
			chat_empty_note.visible = chat_box.get_child_count() == 0
	# UI 文本/进度不需要每帧刷；统一压到 10Hz，3D 动画仍按引擎帧率走。
	_ui_tick_acc += delta
	if _ui_tick_acc < 0.1:
		return
	_ui_tick_acc = 0.0
	_poll_image_jobs()
	if music_page and music_page.visible:
		_music_tick()
	if current_page == "profile" and Time.get_ticks_msec() - _last_profile_refresh > 1500:
		_last_profile_refresh = Time.get_ticks_msec()
		# 只更新首页的实时文案；我的页统计/四轴改为打开页时和操作后刷新，
		# 不再每 1.5 秒销毁、重建 10 张状态贴和 4 条纸胶带。
		_update_home_copy()
	if current_page == "shop" and Time.get_ticks_msec() - _last_shop_refresh > 800:
		_last_shop_refresh = Time.get_ticks_msec()
		_update_shop_copy()
	if current_page == "" and Time.get_ticks_msec() - _last_home_thought > 9000:
		_last_home_thought = Time.get_ticks_msec()
		_update_home_copy()


func _update_chat_keyboard(force := false) -> void:
	if chat_composer == null or chat_scroll == null:
		return
	var kb := 0.0
	if OS.has_feature("mobile"):
		var kh := DisplayServer.virtual_keyboard_get_height()
		if kh > 0:
			var win_size := DisplayServer.window_get_size()
			var win_h := maxi(1, win_size.y)
			kb = float(kh) * root.size.y / float(win_h)
	if is_equal_approx(kb, _last_keyboard_h) and not force:
		return
	_last_keyboard_h = kb
	var pic_active := chat_pic_row != null and chat_pic_row.visible
	var composer_h := 78.0 + (40.0 if pic_active else 0.0)
	chat_composer.offset_top = -composer_h - kb
	chat_composer.offset_bottom = -(_safe_bottom() + 1.0) - kb
	chat_scroll.offset_bottom = -(_safe_bottom() + 82.0) - kb - (40.0 if pic_active else 0.0)
	# 图片栏显隐时高度没变也会走到这里，必须强制让消息列表重新贴底。
	host._chat_scroll_bottom.call_deferred()


# ── 3D 拖拽旋转 / 返回键 ─────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == -1:
		# Godot 在触屏上会额外合成 device == -1 的鼠标事件；同一根手指
		# 会同时触发 ScreenDrag 和 MouseMotion，导致旋转速度翻倍。
		return
	if preview_overlay and preview_overlay.visible:
		return
	if page_open and current_page != "chat":
		return
	if current_page != "":
		return
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pressed = st.pressed
		pos = st.position
		if st.pressed:
			_drag_last = st.position
			_drag_total = 0.0
			_drag_active = false
		else:
			if _drag_active:
				_drag_active = false
				_return_model_rotation()
				get_viewport().set_input_as_handled()
			elif host._hit(pos):
				var part: String = host._part_at(pos)
				host._pet_part(part)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_drag_total += sd.relative.length()
		if _drag_total > 8.0:
			_drag_active = true
			_rotate_model(sd.relative.x)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		pos = mb.position
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_drag_last = mb.position
			_drag_total = 0.0
			_drag_active = false
		elif not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _drag_active:
				_drag_active = false
				_return_model_rotation()
				get_viewport().set_input_as_handled()
			elif host._hit(pos):
				host._pet_part(host._part_at(pos))
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag_total += mm.relative.length()
			if _drag_total > 8.0:
				_drag_active = true
				_rotate_model(mm.relative.x)
	if not pressed:
		return
	if _drag_active:
		get_viewport().set_input_as_handled()


func _rotate_model(dx: float) -> void:
	if host.model == null:
		return
	if _model_rest_tween:
		_model_rest_tween.kill()
	host.model.rotation.y += dx * 0.012
	# 原来限制 ±0.9 弧度（约 51°），只能侧身，看不到后背；放开到接近一整圈。
	host.model.rotation.y = clampf(host.model.rotation.y, -PI * 0.98, PI * 0.98)


func _return_model_rotation() -> void:
	if host.model == null:
		return
	if _model_rest_tween:
		_model_rest_tween.kill()
	_model_rest_tween = create_tween()
	_model_rest_tween.tween_property(host.model, "rotation:y", 0.0, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# 某些 Android 机型/模拟器一次按键会派发两次返回通知；不去重会
		# 从聊天一路退到图库、我的、主页。
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_back_ms < 450:
			return
		_last_back_ms = now_ms
		if preview_overlay and preview_overlay.visible:
			preview_overlay.visible = false
			preview_gallery_bar.visible = false
			preview_sticker_bar.visible = false
		elif current_page == "gallery" or current_page == "shop" or current_page == "signin" or current_page == "achievements" or current_page == "diary" or current_page == "music":
			close_page()
		elif page_open:
			close_page()
		else:
			get_tree().quit()
