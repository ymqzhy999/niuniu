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

const NAV_H := 56
const NAV_BOTTOM := 13
const SAFE_TOP := 30
## 四个常驻 Tab 与各自的父 Tab。聊天是牛牛的二级页，不再占用底栏入口。
const NAV_TABS := ["home", "records", "music", "profile"]
const TAB_TITLE := {"home": "牛牛", "records": "记录", "music": "音乐", "profile": "我的"}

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

var nav_panel: Control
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
var records_diary_view: Control
var records_diary_list: VBoxContainer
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
var profile_care_box: GridContainer
var profile_stage_label: Label
var profile_trait_label: Label
var profile_ready_label: Label
var profile_mood_label: Label
var profile_days_label: Label
var profile_detail_btn: Button

var settings_page: Control
var settings_scroll: ScrollContainer
var settings_scroll_hint: Label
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
var settings_theme_row: HBoxContainer
var settings_font_scale := "标准"
var settings_motion := true

var growth_page: Control
var growth_radar: Control
var growth_line: Control
var growth_feed_chart: Control
var growth_summary_box: VBoxContainer
var growth_traits_box: HFlowContainer
var growth_events_box: VBoxContainer
var growth_head_label: Label
var growth_radar_wrap: Control
var growth_line_wrap: Control
var growth_feed_wrap: Control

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
var music_results_head: Label
var _music_results_limit := 100
var music_results_scroll: ScrollContainer
var music_results_section: VBoxContainer
var music_results_top_pad: Control
var music_results_bottom_pad: Control
var music_results_empty: Label
var music_result_pool: Array = []
var _music_virtual_first := -1
var _music_virtual_count := 0
var _music_row_style_cache: Dictionary = {}
const MUSIC_ROW_H := 70
const MUSIC_POOL_ROWS := 18
var music_queue_section: VBoxContainer
var music_local_section: VBoxContainer
var music_queue: VBoxContainer
var music_local: VBoxContainer
var music_tab := "results"
var music_tab_buttons: Dictionary = {}
var music_toggle_btn: Button
var music_toggle_icon: Control
var music_album_art: TextureRect
var music_disc_spin: Control
var music_footer_btn: Button
var music_needle: Line2D
var music_spin_tween: Tween
var music_favs: Dictionary = {}
var music_anim_name := ""
var music_anim_src := ""
var music_downloads: Dictionary = {}
var _music_dl_redraw := 0
var _music_search_cache: Dictionary = {}
var _music_bili_cache: Dictionary = {}
var _music_search_gen := 0
var _music_search_last_state := "empty"
var _music_dl_queue: Array = []
var _music_dl_active := 0
var _music_preparing_key := ""
var _music_failed_keys: Dictionary = {}
var _preview_nav_before := true
var _page_switch_ms := 0.0
var _page_node_count := 0
var _cold_start_ms := 0.0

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
var _chat_input_focus := false
var _perf_probe := false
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
	_cold_start_ms = Time.get_ticks_msec()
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
		if not host.music.failed.is_connected(_on_music_failed):
			host.music.failed.connect(_on_music_failed)
		_on_music_track(host.music.cur_title, host.music.cur_artist)
		_on_music_state(host.music.is_playing())
	_show_home(false)
	_focus_camera("home")
	_update_home_copy()
	# “我的”页节点多，提前建好；冷启动仍远低于 1.5s，首次切页不再付 20ms 建页成本。
	_ensure_page("profile")
	# 其余页面改为首次访问时再建：启动只付首页、导航和浮层的成本。
	# 不再每天自动生成一篇流水账；AI 日记改为手动「现在写一篇」。
	_stop_auto_diary()
	var preview_path_arg := ""
	var preview_wait := 2.8
	var preview_search := ""
	var preview_action := ""
	var preview_stats := false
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
		elif a == "--mobile-stats":
			preview_stats = true
	if preview_search != "":
		_music_quick_search.call_deferred(preview_search)
	if preview_action == "growth_report":
		open_page.call_deferred("growth")
	elif preview_action == "music_queue":
		_music_switch_tab.call_deferred("queue")
	elif preview_action == "profile_detail":
		_show_profile_detail.call_deferred()
	elif preview_action == "shop_detail":
		_preview_shop_detail.call_deferred()
	elif preview_action == "settings":
		open_page.call_deferred("settings")
	elif preview_action == "records_niuniu":
		open_page.call_deferred("records")
		_switch_record_tab.call_deferred("niuniu")
	elif preview_action == "records_sticker":
		open_page.call_deferred("records")
		_switch_record_tab.call_deferred("stickers")
	elif preview_action == "shop_feed":
		_preview_shop_feed.call_deferred()
	elif preview_action == "warm_switch":
		_preview_warm_switch.call_deferred()
	elif preview_action == "growth_bottom":
		_preview_growth_bottom.call_deferred()
	elif preview_action == "growth_export":
		_preview_growth_export.call_deferred()
	if OS.has_feature("mobile") or preview_stats:
		print("[性能] 冷启动到首页可点 %d ms" % int(Time.get_ticks_msec() - _cold_start_ms))
	if preview_stats:
		_preview_stats.call_deferred(preview_wait)
	if preview_path_arg != "" and not OS.has_feature("mobile"):
		_preview_shot.call_deferred(preview_path_arg, preview_wait)


func _preview_growth_bottom() -> void:
	open_page("growth")
	await get_tree().process_frame
	await get_tree().process_frame
	if growth_page:
		for c in growth_page.get_children():
			if c is ScrollContainer:
				c.scroll_vertical = 999999


func _preview_growth_export() -> void:
	open_page("growth")
	await get_tree().process_frame
	await get_tree().process_frame
	await _export_growth_report_image()
	await get_tree().create_timer(1.0).timeout
	print("[成长] 导出完成")
	get_tree().quit()


func _report_page_cost(target: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if target == null or not is_instance_valid(target):
		return
	var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("[性能] 页面节点 nodes=%d draw_calls=%d" % [_count_nodes(target), draws])


func _preview_warm_switch() -> void:
	_perf_probe = true
	await get_tree().create_timer(1.0).timeout
	for key in ["records", "music", "profile", "shop", "home", "music"]:
		var t0 := Time.get_ticks_usec()
		open_page(key)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var active: Control = home_page
		match key:
			"records": active = records_page
			"music": active = music_page
			"profile": active = profile_page
			"shop": active = shop_page
		await get_tree().process_frame
		var nodes := _count_nodes(active) if active is Control else 0
		print("[切页] %s %.2fms nodes=%d" % [key, ms, nodes])
		await get_tree().create_timer(0.35).timeout
	get_tree().quit()


func _preview_shop_detail() -> void:
	open_page("shop")
	await get_tree().process_frame
	await get_tree().process_frame
	if shop == null:
		return
	var p: Dictionary = shop.product("honey_pancake")
	if p.is_empty():
		var all: Array = shop.products()
		if all.is_empty():
			return
		p = all[0]
	_show_product_drawer(p)


func _preview_shop_feed() -> void:
	open_page("shop")
	await get_tree().process_frame
	await get_tree().process_frame
	_show_feed_drawer()


func _preview_shot(path: String, wait_s := 2.8) -> void:
	await get_tree().create_timer(wait_s).timeout
	var vp_img := get_viewport().get_texture().get_image()
	if vp_img != null and not vp_img.is_empty():
		vp_img.save_png(path)
		print("[移动端] 截图 ", path)
	get_tree().quit()


func _preview_stats(wait_s := 2.8) -> void:
	await get_tree().create_timer(wait_s).timeout
	var active: Control = home_page
	match current_page:
		"chat": active = chat_page
		"records": active = records_page
		"music": active = music_page
		"profile": active = profile_page
		"settings": active = settings_page
		"growth": active = growth_page
		"shop": active = shop_page
		"signin": active = signin_page
		"achievements": active = achievements_page
		"diary": active = diary_page
		"gallery": active = gallery_page
	_page_node_count = _count_nodes(active)
	var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var fps := int(Engine.get_frames_per_second())
	print("[性能] page=%s nodes=%d draw_calls=%d fps=%d switch_ms=%.2f" % [
		current_page if current_page != "" else "home", _page_node_count, draws, fps, _page_switch_ms
	])
	get_tree().quit()


func _count_nodes(n: Node) -> int:
	if n == null:
		return 0
	var total := 1
	for c in n.get_children():
		total += _count_nodes(c)
	return total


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


class GrowthRadar extends Control:
	var vals: Array = [50.0, 50.0, 50.0, 50.0]
	var names: Array = ["活泼", "好奇", "贪吃", "黏人"]
	var label_font: Font
	var ink := Color(0.23, 0.18, 0.13)
	var muted := Color(0.41, 0.35, 0.28)
	var line := Color(0.80, 0.73, 0.62)
	var tint := Color(0.48, 0.57, 0.43)

	func set_data(v: Array, n: Array, f: Font, c: Color, ink_c: Color, muted_c: Color, line_c: Color) -> void:
		vals = v
		names = n
		label_font = f
		tint = c
		ink = ink_c
		muted = muted_c
		line = line_c
		queue_redraw()

	func _draw() -> void:
		if size.x < 80.0 or size.y < 80.0:
			return
		var center := Vector2(size.x * 0.5, size.y * 0.52)
		var radius := minf(size.x * 0.32, size.y * 0.34)
		for ring in range(1, 5):
			var rr := radius * float(ring) / 4.0
			draw_arc(center, rr, 0.0, TAU, 48, Color(line.r, line.g, line.b, 0.55), 1.0, true)
		var pts: Array = []
		for i in range(4):
			var ang := -PI * 0.5 + float(i) * PI * 0.5
			var p := center + Vector2(cos(ang), sin(ang)) * radius
			draw_line(center, p, Color(line.r, line.g, line.b, 0.45), 1.0, true)
			var val := clampf(float(vals[i]) / 100.0, 0.0, 1.0)
			pts.append(center + Vector2(cos(ang), sin(ang)) * radius * val)
		if pts.size() == 4:
			var poly := PackedVector2Array(pts)
			draw_colored_polygon(poly, Color(tint.r, tint.g, tint.b, 0.18))
			for i in range(4):
				draw_line(pts[i], pts[(i + 1) % 4], tint, 1.8, true)
			for p in pts:
				draw_circle(p, 3.2, tint)
		if label_font == null:
			return
		for i in range(4):
			var angle := -PI * 0.5 + float(i) * PI * 0.5
			var label_pos := center + Vector2(cos(angle), sin(angle)) * (radius + 24.0)
			var lx := label_pos.x - 30.0
			var ly := label_pos.y + 3.0
			draw_string(label_font, Vector2(lx, ly), str(names[i]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 9, ink)
			draw_string(label_font, Vector2(lx, ly + 12.0), "%d" % int(vals[i]), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 8, muted)


class GrowthLine extends Control:
	var a_vals: Array = []
	var b_vals: Array = []
	var day_labels: Array = []
	var a_name := "好感"
	var b_name := "心情"
	var label_font: Font
	var ink := Color(0.23, 0.18, 0.13)
	var muted := Color(0.41, 0.35, 0.28)
	var line := Color(0.80, 0.73, 0.62)
	var a_color := Color(0.78, 0.46, 0.28)
	var b_color := Color(0.48, 0.57, 0.43)

	func set_data(a: Array, b: Array, labels: Array, f: Font, ac: Color, bc: Color, ink_c: Color, muted_c: Color, line_c: Color) -> void:
		a_vals = a
		b_vals = b
		day_labels = labels
		label_font = f
		a_color = ac
		b_color = bc
		ink = ink_c
		muted = muted_c
		line = line_c
		queue_redraw()

	func _draw() -> void:
		if size.x < 120.0 or size.y < 100.0:
			return
		var pad_l := 26.0
		var pad_r := 12.0
		var pad_t := 26.0
		var pad_b := 26.0
		var plot_w := size.x - pad_l - pad_r
		var plot_h := size.y - pad_t - pad_b
		for i in range(4):
			var y := pad_t + plot_h * float(i) / 3.0
			draw_line(Vector2(pad_l, y), Vector2(size.x - pad_r, y), Color(line.r, line.g, line.b, 0.55), 1.0, true)
		if label_font:
			draw_string(label_font, Vector2(pad_l, 14), a_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, a_color)
			draw_string(label_font, Vector2(pad_l + 58, 14), b_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, b_color)
		if a_vals.size() < 2:
			return
		var n := a_vals.size()
		var pts_a: Array = []
		var pts_b: Array = []
		for i in range(n):
			var x := pad_l + plot_w * float(i) / float(maxi(1, n - 1))
			var ay := pad_t + plot_h * (1.0 - clampf(float(a_vals[i]) / 100.0, 0.0, 1.0))
			var by := pad_t + plot_h * (1.0 - clampf(float(b_vals[i]) / 100.0, 0.0, 1.0))
			pts_a.append(Vector2(x, ay))
			pts_b.append(Vector2(x, by))
		for i in range(n - 1):
			draw_line(pts_a[i], pts_a[i + 1], a_color, 2.0, true)
			draw_line(pts_b[i], pts_b[i + 1], b_color, 1.6, true)
		for i in range(n):
			draw_circle(pts_a[i], 2.8, a_color)
			draw_circle(pts_b[i], 2.4, b_color)
			if label_font and i % 2 == 0:
				draw_string(label_font, Vector2(pts_a[i].x - 16, size.y - 8), str(day_labels[i]), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 8, muted)


class GrowthFeedBars extends Control:
	var cats: Array = []
	var counts: Array = []
	var label_font: Font
	var ink := Color(0.23, 0.18, 0.13)
	var muted := Color(0.41, 0.35, 0.28)
	var line := Color(0.80, 0.73, 0.62)
	var tint := Color(0.78, 0.46, 0.28)

	func set_data(c: Array, n: Array, f: Font, t: Color) -> void:
		cats = c
		counts = n
		label_font = f
		tint = t
		queue_redraw()

	func _draw() -> void:
		if cats.is_empty() or label_font == null:
			return
		var max_n := 1
		for n in counts:
			max_n = maxi(max_n, int(n))
		var row_h := 22.0
		var bar_x := 54.0
		var bar_w := maxf(20.0, size.x - bar_x - 54.0)
		for i in range(cats.size()):
			var y := 7.0 + row_h * float(i)
			draw_string(label_font, Vector2(0, y + 11), str(cats[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, ink)
			draw_rect(Rect2(Vector2(bar_x, y + 3), Vector2(bar_w, 9)), Color(line.r, line.g, line.b, 0.55), true)
			var w := bar_w * float(int(counts[i])) / float(max_n)
			draw_rect(Rect2(Vector2(bar_x, y + 3), Vector2(w, 9)), tint, true)
			draw_string(label_font, Vector2(size.x - 38, y + 11), "%d 次" % int(counts[i]), HORIZONTAL_ALIGNMENT_RIGHT, 38.0, 9, muted)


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
		sb.shadow_color = Color(0.235, 0.157, 0.078, 0.10)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 3)
	_sb_cache[key] = sb
	return sb


func _paper_panel(bg := CARD, radius := 16, shadow := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg, radius, LINE, 1, shadow))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


func _add_fold(p: Control, _second := false) -> void:
	# 专业折角：固定 22px，三层几何（底纸 + 折面 + 折痕），不贴半透明三角。
	# 直接画在宿主 Panel 的坐标里，避免 PanelContainer 把子节点折角挤到左上角。
	if p.has_meta("fold_bound"):
		return
	p.set_meta("fold_bound", true)
	p.resized.connect(func(): p.queue_redraw())
	p.draw.connect(func():
		var w: float = p.size.x
		var h: float = p.size.y
		var d := 22.0
		if w < d * 2.0 or h < d * 2.0:
			return
		# 1. 折下去后露出的底纸（桌面色，不透明）
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w - d, 0), Vector2(w, 0), Vector2(w, d)
		]), FOLD_BACK.darkened(0.06))
		# 2. 翻起来的纸背：左亮右暗，形成折面
		p.draw_polygon(PackedVector2Array([
			Vector2(w - d, 0), Vector2(w, d), Vector2(w - d, d)
		]), PackedColorArray([
			FOLD_FACE.lightened(0.10),
			FOLD_FACE.darkened(0.16),
			FOLD_FACE.darkened(0.03),
		]))
		# 3. 折痕 + 左缘细高光
		p.draw_line(Vector2(w - d, 0), Vector2(w, d), Color(0.36, 0.29, 0.20, 0.30), 1.2, true)
		p.draw_line(Vector2(w - d, 0), Vector2(w - d, d), Color(0.36, 0.29, 0.20, 0.10), 1.0, true)
		# 折角在纸面上留一层极轻的投影，避免像贴纸。
		p.draw_colored_polygon(PackedVector2Array([
			Vector2(w - d - 3, 4), Vector2(w, d + 4), Vector2(w - d + 1, d + 2)
		]), Color(0.20, 0.14, 0.08, 0.10))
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
		b.add_theme_stylebox_override("normal", _style(ACCENT, 6, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("hover", _style(ACCENT_DEEP, 6, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("pressed", _style(ACCENT_DEEP, 6, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("disabled", _style(Color("#D6C6B2"), 6, Color(0, 0, 0, 0), 0, 0))
	else:
		b.add_theme_stylebox_override("normal", _style(CARD, 6, LINE, 1, 0))
		b.add_theme_stylebox_override("hover", _style(CARD_ALT, 6, LINE, 1, 3))
		b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 6, LINE, 1, 0))
		b.add_theme_stylebox_override("disabled", _style(Color("#EAE1D2"), 6, LINE, 1, 0))
	return b


func _action_button(text: String, icon_kind: String, primary := false, height := 52) -> Button:
	var b := Button.new()
	b.text = ""
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		b.add_theme_stylebox_override("normal", _style(ACCENT, 6, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("hover", _style(ACCENT_DEEP, 6, Color(0, 0, 0, 0), 0, 0))
		b.add_theme_stylebox_override("pressed", _style(ACCENT_DEEP, 6, Color(0, 0, 0, 0), 0, 0))
	else:
		b.add_theme_stylebox_override("normal", _style(CARD, 6, LINE, 1, 0))
		b.add_theme_stylebox_override("hover", _style(CARD_ALT, 6, LINE, 1, 3))
		b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 6, LINE, 1, 0))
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
		le.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.08), 6, Color(1, 1, 1, 0.16), 1))
		le.add_theme_stylebox_override("focus", _style(Color(1, 1, 1, 0.13), 6, TAPE, 1))
	else:
		le.add_theme_stylebox_override("normal", _style(Color("#FFFDF7"), 6, LINE, 1))
		le.add_theme_stylebox_override("focus", _style(Color("#FFFFFF"), 6, ACCENT, 1))
	return le


func _style_slider(s: HSlider, dark := false) -> void:
	var track: StyleBoxFlat = _style(Color("#E3D7C5") if not dark else Color(1, 1, 1, 0.12), 999, Color(0, 0, 0, 0), 0).duplicate()
	var fill: StyleBoxFlat = _style(ACCENT, 999, Color(0, 0, 0, 0), 0).duplicate()
	var fill_hi: StyleBoxFlat = _style(ACCENT_DEEP, 999, Color(0, 0, 0, 0), 0).duplicate()
	for sb in [track, fill, fill_hi]:
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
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


func _all_pages() -> Array:
	return [home_page, chat_page, records_page, profile_page, settings_page, growth_page,
		music_page, shop_page, signin_page, achievements_page, diary_page, gallery_page]


func _nav_key_for_page(key: String) -> String:
	# 二级页只点亮父 Tab，不再出现“进入详情后导航失去方向”。
	match key:
		"records", "stickers":
			return "records"
		"music":
			return "music"
		"profile", "settings", "growth", "shop", "signin", "achievements", "gallery":
			return "profile"
		"diary":
			return "records"
		"chat":
			return "home"
	return "home"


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
	coin_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	top.add_child(coin_chip)
	home_coin_label = _label("", 11, MUTED, true)
	coin_chip.get_child(0).add_child(home_coin_label)
	# 牛牛币是签到唯一入口；设置只保留“我的”右上齿轮，首页不再放齿轮。
	var coin_btn := Button.new()
	coin_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coin_btn.flat = true
	coin_btn.focus_mode = Control.FOCUS_NONE
	coin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	coin_btn.pressed.connect(func(): open_page("signin"))
	coin_chip.add_child(coin_btn)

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
	thought_back2.offset_top = _safe_top() + 144
	thought_back2.offset_right = 307
	thought_back2.offset_bottom = _safe_top() + 234
	thought_back2.rotation = 0.030
	thought_back2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(thought_back2)
	var thought_back := _paper_panel(PAPER_SAGE, 16, 0)
	thought_back.anchor_left = 0.0
	thought_back.anchor_right = 0.0
	thought_back.offset_left = 29
	thought_back.offset_top = _safe_top() + 150
	thought_back.offset_right = 309
	thought_back.offset_bottom = _safe_top() + 230
	thought_back.rotation = -0.018
	thought_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_page.add_child(thought_back)
	var thought := _paper_panel(CARD, 14, 10)
	thought.name = "HomeThought"
	thought.anchor_left = 0.0
	thought.anchor_right = 0.0
	thought.offset_left = 22
	thought.offset_top = _safe_top() + 146
	thought.offset_right = 302
	thought.offset_bottom = _safe_top() + 228
	thought.mouse_filter = Control.MOUSE_FILTER_PASS
	thought.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			open_page("records")
			_switch_record_tab("diary")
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
	thought_tape.offset_top = _safe_top() + 138
	thought_tape.offset_bottom = _safe_top() + 156
	# 右下角盖一枚小小的“哞”字章，像手账里盖的日期章。
	var seal := Panel.new()
	seal.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0), 4, DANGER, 2, 0))
	seal.anchor_left = 0.0
	seal.anchor_right = 0.0
	seal.anchor_top = 0.0
	seal.anchor_bottom = 0.0
	seal.offset_left = 238
	seal.offset_right = 280
	seal.offset_top = _safe_top() + 168
	seal.offset_bottom = _safe_top() + 210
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
	quick.add_child(_round_action("喂食", "leaf", _show_feed_drawer, PAPER_BLUE))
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
	b.pressed.connect(cb)
	v.add_child(b)
	var l := _label(text, 9, MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v


func _on_mini_player_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		# 音乐页入口只留底栏；首页迷你卡只做播放/暂停，不再当第二个入口。
		if host.music:
			host.music.toggle_pause()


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
	chat_scroll.offset_bottom = -(_safe_bottom() + NAV_H + 82)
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
	chat_composer.offset_top = -78 - NAV_H
	chat_composer.offset_bottom = -(_safe_bottom() + NAV_H + 1)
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
	chat_input.focus_entered.connect(func():
		_chat_input_focus = true
		_update_chat_keyboard(true)
	)
	chat_input.focus_exited.connect(func():
		_chat_input_focus = false
		_update_chat_keyboard(true)
	)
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
	chat_sticker_panel.offset_top = -(_safe_bottom() + 68 + NAV_H)
	chat_sticker_panel.offset_bottom = -(_safe_bottom() + NAV_H + 68)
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
	chat_sticker_panel.offset_top = -(_safe_bottom() + NAV_H + 68.0 + total)
	chat_sticker_panel.offset_bottom = -(_safe_bottom() + NAV_H + 68.0)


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
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("记录", 22, INK, true))
	diary_status = _label("今天聊了几句，牛牛都记在这张纸上", 10, MUTED)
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
	tabs.add_child(_tab_button("牛牛日记", "niuniu"))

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

	# 第三页只是“牛牛日记”的目录，真正的阅读本在 diary_page。
	records_diary_view = Control.new()
	records_diary_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	records_diary_view.offset_top = _safe_top() + 120
	records_diary_view.offset_bottom = _page_bottom()
	records_diary_view.visible = false
	records_page.add_child(records_diary_view)
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rv.offset_left = 18
	rv.offset_right = -18
	rv.add_theme_constant_override("separation", 8)
	records_diary_view.add_child(rv)
	var diary_hero := _paper_panel(PAPER_CLAY, 12, 6)
	diary_hero.custom_minimum_size = Vector2(0, 96)
	rv.add_child(diary_hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 10)
	diary_hero.add_child(hero_row)
	var stamp := _paper_panel(CARD, 4, 0)
	stamp.custom_minimum_size = Vector2(54, 54)
	var stamp_txt := _label("日记\n本", 12, ACCENT_DEEP, true)
	stamp_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(stamp_txt)
	hero_row.add_child(stamp)
	var hero_v := VBoxContainer.new()
	hero_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_v.add_child(_label("牛牛自己的日记", 15, INK, true))
	hero_v.add_child(_label("封面、信纸、日期章和手写签名都在里面", 9, MUTED, false, true))
	var open_book := _text_button("打开日记本 →", false, 34)
	open_book.pressed.connect(func(): open_page("diary"))
	hero_v.add_child(open_book)
	hero_row.add_child(hero_v)
	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(rscroll)
	rv.add_child(rscroll)
	records_diary_list = VBoxContainer.new()
	records_diary_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	records_diary_list.add_theme_constant_override("separation", 7)
	rscroll.add_child(records_diary_list)



func _tab_button(text: String, key: String) -> Button:
	var b := _text_button(text, false, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): _switch_record_tab(key))
	record_tab_buttons[key] = b
	return b


func _build_profile() -> void:
	profile_page = _paper_page(PAPER)
	var top := Control.new()
	top.anchor_right = 1.0
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = _safe_top()
	top.offset_bottom = _safe_top() + 48
	profile_page.add_child(top)
	var title := _label("我的", 23, INK, true)
	title.position = Vector2(0, 2)
	top.add_child(title)
	var coin := _text_button("%d 币" % (affection.coins if affection else 0), false, 34)
	coin.anchor_left = 1.0
	coin.anchor_right = 1.0
	coin.offset_left = -126
	coin.offset_right = -44
	coin.pressed.connect(func(): open_page("signin"))
	top.add_child(coin)
	var gear := _icon_btn("settings", 34, CARD, INK)
	gear.anchor_left = 1.0
	gear.anchor_right = 1.0
	gear.offset_left = -36
	gear.offset_right = -2
	gear.pressed.connect(func(): open_page("settings"))
	top.add_child(gear)

	profile_scroll = ScrollContainer.new()
	profile_scroll.anchor_right = 1.0
	profile_scroll.anchor_bottom = 1.0
	profile_scroll.offset_left = 16
	profile_scroll.offset_right = -16
	profile_scroll.offset_top = _safe_top() + 54
	profile_scroll.offset_bottom = _page_bottom()
	profile_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	profile_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(profile_scroll)
	profile_page.add_child(profile_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	profile_scroll.add_child(col)

	# 档案卡：只放身份、陪伴天数、当前心情。
	var id_card := _paper_panel(CARD, 16, 9)
	id_card.custom_minimum_size = Vector2(0, 112)
	_add_fold(id_card)
	col.add_child(id_card)
	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 12)
	id_card.add_child(id_row)
	var avatar := _paper_panel(PAPER_CLAY, 12, 5)
	avatar.custom_minimum_size = Vector2(72, 72)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var avatar_glyph := _label("牛", 34, INK, true)
	avatar_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_child(avatar_glyph)
	id_row.add_child(avatar)
	var id_v := VBoxContainer.new()
	id_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_v.add_theme_constant_override("separation", 1)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 7)
	name_row.add_child(_label("牛牛", 20, INK, true))
	profile_days_label = _label("第 1 天", 10, MUTED, true)
	name_row.add_child(profile_days_label)
	id_v.add_child(name_row)
	profile_stage_label = _label("成长期", 10, SOFT, false, true)
	id_v.add_child(profile_stage_label)
	profile_mood_label = _label("心情很好", 11, SAGE_DEEP, true)
	id_v.add_child(profile_mood_label)
	var seal := Label.new()
	seal.text = "陪伴中"
	seal.add_theme_font_override("font", font_bold)
	seal.add_theme_font_size_override("font_size", 9)
	seal.add_theme_color_override("font_color", ACCENT)
	seal.add_theme_stylebox_override("normal", _style(CARD, 5, ACCENT, 1, 0))
	seal.custom_minimum_size = Vector2(58, 24)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.rotation = deg_to_rad(-4)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	id_v.add_child(seal)
	profile_ready_label = _label("待配置", 9, ACCENT, true)
	id_v.add_child(profile_ready_label)
	id_row.add_child(id_v)

	# 6 个主状态，两行三列；标签 + 数值，不再把 10 条进度条全摊在首页。
	var status_card := _paper_panel(CARD, 16, 6)
	col.add_child(status_card)
	var status_v := VBoxContainer.new()
	status_v.add_theme_constant_override("separation", 5)
	status_card.add_child(status_v)
	var status_head := HBoxContainer.new()
	status_head.add_child(_label("现在的状态", 13, INK, true))
	var status_sp := Control.new()
	status_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_head.add_child(status_sp)
	status_head.add_child(_label("轻点看全部", 9, MUTED))
	status_v.add_child(status_head)
	profile_stats_box = VBoxContainer.new()
	profile_stats_box.add_theme_constant_override("separation", 5)
	status_v.add_child(profile_stats_box)
	# 整张状态卡都可点，避免底部入口被滚动区吞掉；“轻点看全部”名副其实。
	var status_btn := Button.new()
	status_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_btn.flat = true
	status_btn.focus_mode = Control.FOCUS_NONE
	status_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	status_btn.pressed.connect(_show_profile_detail)
	status_card.add_child(status_btn)

	# 四轴 2×2，5 格纸尺，不画 10 个进度条。
	var axes_card := _paper_panel(CARD, 16, 6)
	col.add_child(axes_card)
	var axes_v := VBoxContainer.new()
	axes_v.add_theme_constant_override("separation", 7)
	axes_card.add_child(axes_v)
	var axes_head := HBoxContainer.new()
	axes_head.add_child(_label("牛牛的样子", 13, INK, true))
	var axes_sp := Control.new()
	axes_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	axes_head.add_child(axes_sp)
	var report_btn := _text_button("成长报告 →", false, 30)
	report_btn.add_theme_font_size_override("font_size", 9)
	report_btn.pressed.connect(func(): open_page("growth"))
	axes_head.add_child(report_btn)
	axes_v.add_child(axes_head)
	profile_axes_box = VBoxContainer.new()
	profile_axes_box.add_theme_constant_override("separation", 5)
	axes_v.add_child(profile_axes_box)
	profile_trait_label = _label("还没形成固定小习惯", 9, SOFT, false, true)
	axes_v.add_child(profile_trait_label)

	# 照顾卡：健康、压力、信任、安全感。数值仍可复查，但不抢四轴的位置。
	var care_card := _paper_panel(CARD, 14, 4)
	col.add_child(care_card)
	var care_v := VBoxContainer.new()
	care_v.add_theme_constant_override("separation", 5)
	care_card.add_child(care_v)
	var care_head := _label("照顾得怎么样", 12, INK, true)
	care_v.add_child(care_head)
	profile_care_box = GridContainer.new()
	profile_care_box.columns = 2
	profile_care_box.add_theme_constant_override("h_separation", 7)
	profile_care_box.add_theme_constant_override("v_separation", 5)
	care_v.add_child(profile_care_box)

	# 详细属性放票券上方，整条都是纸按钮，不和底部滚动区抢触摸。
	profile_detail_btn = _text_button("详细属性 · 身体 / 心情 / 关系  →", false, 44)
	profile_detail_btn.add_theme_font_size_override("font_size", 10)
	profile_detail_btn.pressed.connect(_show_profile_detail)
	col.add_child(profile_detail_btn)

	# 四个票券入口：小卖部、相册、签到、成就。
	var ticket_row := HBoxContainer.new()
	ticket_row.add_theme_constant_override("separation", 6)
	col.add_child(ticket_row)
	var shop_ticket := _ticket_button("小卖部", "shop", func(): open_page("shop"), PAPER_CLAY)
	_tape_on_button(shop_ticket, 44, TAPE, -0.07)
	ticket_row.add_child(shop_ticket)
	ticket_row.add_child(_ticket_button("相册", "image", func(): open_page("gallery"), PAPER_BLUE))
	ticket_row.add_child(_ticket_button("签到", "calendar", func(): open_page("signin"), PAPER_SAGE))
	ticket_row.add_child(_ticket_button("成就", "medal", func(): open_page("achievements"), CARD_ALT))
	col.add_child(_vspace(6))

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
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	hv.add_child(_label("音乐", 24, INK, false))
	hv.add_child(_label("一起听一张纸唱片", 11, MUTED))
	header.add_child(hv)
	var qbtn := _icon_btn("queue", 36, CARD, INK)
	qbtn.pressed.connect(func(): _music_switch_tab("queue"))
	header.add_child(qbtn)

	# 播放区：横向紧凑卡，唱片在左、信息在右；高度 136，把大半屏留给列表。
	var player := _paper_panel(CARD, 18, 8)
	player.anchor_left = 0.0
	player.anchor_right = 1.0
	player.offset_left = 18
	player.offset_right = -18
	player.offset_top = _safe_top() + 50
	player.offset_bottom = _safe_top() + 186
	music_page.add_child(player)
	_add_fold(player, false)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	player.add_child(ph)
	var art_panel := Control.new()
	art_panel.custom_minimum_size = Vector2(100, 100)
	art_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(art_panel)
	# 唱片纹路单独一层，播放时只转纹路，封面不跟着转
	music_disc_spin = MusicGrooves.new()
	music_disc_spin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	music_disc_spin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_disc_spin.resized.connect(func(): music_disc_spin.pivot_offset = music_disc_spin.size * 0.5)
	art_panel.add_child(music_disc_spin)
	var art_center := CenterContainer.new()
	art_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_panel.add_child(art_center)
	music_album_art = _texture("res://assets/paper/app_icon.png", Vector2(74, 74))
	art_center.add_child(music_album_art)
	# 纸唱针：细木色小臂，播放时压向唱片
	music_needle = Line2D.new()
	music_needle.width = 2.0
	music_needle.default_color = Color(0.55, 0.40, 0.28, 0.78)
	music_needle.points = PackedVector2Array([Vector2(0, 0), Vector2(-34, 26)])
	music_needle.position = Vector2(96, 4)
	music_needle.rotation = deg_to_rad(-7)
	music_needle.z_index = 2
	art_panel.add_child(music_needle)
	var needle_dot := Polygon2D.new()
	needle_dot.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(3, 3), Vector2(-3, 3)])
	needle_dot.color = ACCENT
	needle_dot.position = Vector2(96, 4)
	needle_dot.z_index = 2
	art_panel.add_child(needle_dot)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	ph.add_child(info)
	music_title = _label("还没有放歌", 18, INK, true)
	music_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	music_title.clip_text = true
	music_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(music_title)
	music_sub = _label("纸唱片在等一首歌", 11, MUTED)
	music_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	music_sub.clip_text = true
	music_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(music_sub)

	# 进度：2px 细线 + 折纸三角滑块，不再用灰色长条
	music_progress_track = Control.new()
	music_progress_track.custom_minimum_size = Vector2(0, 12)
	music_progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(music_progress_track)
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
	music_progress_knob.position = Vector2(0, 5)
	music_progress_track.add_child(music_progress_knob)
	var times := HBoxContainer.new()
	times.add_child(_label("", 9, MUTED))
	var ts := Control.new()
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	times.add_child(ts)
	times.add_child(_label("", 9, MUTED))
	music_cur = times.get_child(0)
	music_total = times.get_child(2)
	info.add_child(times)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	info.add_child(controls)
	var prev := _icon_btn("back", 26, CARD, INK, 999)
	prev.pressed.connect(_music_prev)
	controls.add_child(prev)
	music_toggle_btn = _icon_btn("pause", 38, ACCENT, CREAM, 999)
	music_toggle_btn.pressed.connect(_music_toggle)
	music_toggle_icon = music_toggle_btn.get_meta("icon_control")
	controls.add_child(music_toggle_btn)
	var nxt := _icon_btn("chevron", 26, CARD, INK, 999)
	nxt.pressed.connect(_music_next)
	controls.add_child(nxt)
	var fav_now := _icon_btn("heart", 28, Color(0, 0, 0, 0), SOFT, 999)
	fav_now.tooltip_text = "收藏当前歌曲"
	fav_now.pressed.connect(func():
		var cur_song := _music_current_song()
		if cur_song.is_empty():
			show_toast("先放一首歌再收藏")
			return
		_toggle_music_fav(cur_song)
	)
	controls.add_child(fav_now)
	var dl_now := _icon_btn("download", 28, Color(0, 0, 0, 0), MUTED, 999)
	dl_now.tooltip_text = "下载当前歌曲"
	dl_now.pressed.connect(func():
		var cur_song := _music_current_song()
		if cur_song.is_empty():
			show_toast("先放一首歌再下载")
			return
		_enqueue_music_download(cur_song)
	)
	controls.add_child(dl_now)
	_on_music_track("", "")

	# 搜索：一行输入 + 四枚推荐纸签，不再套蓝卡
	var search_card := _paper_panel(CARD, 14, 0)
	search_card.anchor_left = 0.0
	search_card.anchor_right = 1.0
	search_card.offset_left = 18
	search_card.offset_right = -18
	search_card.offset_top = _safe_top() + 190
	search_card.offset_bottom = _safe_top() + 292
	music_page.add_child(search_card)
	var search_v := VBoxContainer.new()
	search_v.add_theme_constant_override("separation", 4)
	search_card.add_child(search_v)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	search_v.add_child(srow)
	music_search = _line_edit("搜歌名、歌手，或让它推荐", "", false)
	music_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_search.custom_minimum_size = Vector2(0, 42)
	music_search.text_submitted.connect(func(_t): _music_search_now())
	srow.add_child(music_search)
	var sb := _icon_btn("search", 38, ACCENT, CREAM, 999)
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
	music_status = _label("", 10, MUTED)
	music_status.clip_text = true
	music_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_status.anchor_left = 0.0
	music_status.anchor_right = 1.0
	music_status.offset_left = 22
	music_status.offset_right = -22
	music_status.offset_top = _safe_top() + 294
	music_status.offset_bottom = _safe_top() + 308
	music_page.add_child(music_status)

	# 结果区：纸白卡，三枚纸签分段；列表自己滚，整页不滚
	var results_card := _paper_panel(CARD, 16, 6)
	results_card.anchor_left = 0.0
	results_card.anchor_right = 1.0
	results_card.anchor_top = 0.0
	results_card.anchor_bottom = 1.0
	results_card.offset_left = 18
	results_card.offset_right = -18
	results_card.offset_top = _safe_top() + 312
	results_card.offset_bottom = _page_bottom()
	music_page.add_child(results_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	results_card.add_child(rv)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	rv.add_child(tabs)
	for spec in [["结果", "results"], ["队列", "queue"], ["本地", "local"]]:
		var tb := _tape_chip(str(spec[0]), 0)
		tb.pressed.connect(_music_switch_tab.bind(str(spec[1])))
		tabs.add_child(tb)
		music_tab_buttons[str(spec[1])] = tb
	music_results_head = _label("输入歌名，原唱优先", 11, MUTED, true)
	music_results_head.clip_text = true
	music_results_head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rv.add_child(music_results_head)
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
	music_results.add_theme_constant_override("separation", 0)
	music_results_section.add_child(music_results)
	music_results_top_pad = Control.new()
	music_results_top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_results.add_child(music_results_top_pad)
	for i in MUSIC_POOL_ROWS:
		var pool_row := _music_result_row_new(i)
		pool_row.visible = false
		music_results.add_child(pool_row)
		music_result_pool.append(pool_row)
	music_results_bottom_pad = Control.new()
	music_results_bottom_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	music_results.add_child(music_results_bottom_pad)
	music_results_empty = _label("搜一首试试，牛牛会陪你听。", 11, MUTED, false, true)
	music_results_empty.visible = true
	music_results_section.add_child(music_results_empty)
	music_results_scroll.get_v_scroll_bar().value_changed.connect(func(_v): _music_virtual_update())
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
	hv.add_child(_label("24 种常规 + 6 种新品 · 每天最多投喂 3 次", 9, MUTED))
	header.add_child(hv)
	var balance := _paper_panel(CARD_ALT, 10, 0)
	shop_balance = _label("", 11, ACCENT, true)
	balance.add_child(shop_balance)
	header.add_child(balance)

	var content := MarginContainer.new()
	content.name = "ShopContent"
	content.anchor_left = 0.0
	content.anchor_right = 1.0
	content.anchor_top = 0.0
	content.anchor_bottom = 1.0
	content.offset_left = 10
	content.offset_right = -10
	content.offset_top = _safe_top() + 58
	content.offset_bottom = _page_bottom()
	shop_page.add_child(content)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	content.add_child(cv)

	# 分类行固定在滚动区上方，只有货架和结算页脚一起纵向滚动。
	var shelf_head := HBoxContainer.new()
	shelf_head.custom_minimum_size = Vector2(0, 26)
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
	shop_hint = _label("", 9, MUTED)
	cv.add_child(shop_hint)
	var cat_scroll := ScrollContainer.new()
	cat_scroll.custom_minimum_size = Vector2(0, 30)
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
	var shelf := VBoxContainer.new()
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.add_theme_constant_override("separation", 7)
	scroll.add_child(shelf)
	shop_grid = GridContainer.new()
	shop_grid.columns = 2
	shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_grid.add_theme_constant_override("h_separation", 7)
	shop_grid.add_theme_constant_override("v_separation", 7)
	shelf.add_child(shop_grid)
	shop_feed_log_box = _paper_panel(PAPER_DEEP, 10, 0)
	shop_feed_log_box.visible = false
	shelf.add_child(shop_feed_log_box)
	shop_feed_log = VBoxContainer.new()
	shop_feed_log.add_theme_constant_override("separation", 2)
	shop_feed_log_box.add_child(shop_feed_log)

	# 结算栏是货架最后一页，不再悬浮盖住商品。
	var settle := _paper_panel(CARD, 10, 3)
	settle.custom_minimum_size = Vector2(0, 82)
	settle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.add_child(settle)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	settle.add_child(sh)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	sh.add_child(info)
	info.add_child(_label("投喂结算 · 页脚", 9, SOFT, true))
	var sel_label := _label("选一件商品", 12, MUTED, true)
	sel_label.name = "ShopSelected"
	info.add_child(sel_label)
	shop_selected_detail = _label("", 9, SOFT, true)
	shop_selected_detail.clip_text = true
	shop_selected_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(shop_selected_detail)
	shop_feed_btn = _text_button("投喂 ×1", true, 46)
	shop_feed_btn.custom_minimum_size = Vector2(124, 46)
	shop_feed_btn.pressed.connect(_shop_feed)
	sh.add_child(shop_feed_btn)
	shelf.add_child(_vspace(8))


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
	diary_page_status.offset_top = -(_safe_bottom() + NAV_H + 30)
	diary_page_status.offset_bottom = -(_safe_bottom() + NAV_H + 6)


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


class NavNotch extends Control:
	# 书签底栏的四个 V 型缺口；只用 3 条浅切口，不做胶囊底色。
	func _draw() -> void:
		if size.x <= 0.0:
			return
		var step := size.x / 4.0
		for i in range(1, 4):
			var x := step * float(i)
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 5, 0), Vector2(x, 5), Vector2(x + 5, 0)
			]), Color(0.937, 0.910, 0.855, 1.0))
			draw_line(Vector2(x - 5, 0), Vector2(x, 5), Color(0.72, 0.65, 0.54, 0.32), 1.0, true)
			draw_line(Vector2(x, 5), Vector2(x + 5, 0), Color(0.72, 0.65, 0.54, 0.32), 1.0, true)


func _build_nav() -> void:
	nav_panel = Control.new()
	nav_panel.name = "BottomNav"
	nav_panel.anchor_left = 0.0
	nav_panel.anchor_right = 1.0
	nav_panel.anchor_top = 1.0
	nav_panel.anchor_bottom = 1.0
	nav_panel.offset_left = 0.0
	nav_panel.offset_right = 0.0
	nav_panel.offset_top = -(_safe_bottom() + NAV_H)
	nav_panel.offset_bottom = -_safe_bottom()
	nav_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(nav_panel)
	var paper := Panel.new()
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper_sb: StyleBoxFlat = _style(CARD, 0, Color(0, 0, 0, 0), 0, 8).duplicate()
	paper_sb.corner_radius_top_left = 10
	paper_sb.corner_radius_top_right = 10
	paper_sb.content_margin_left = 0
	paper_sb.content_margin_right = 0
	paper_sb.content_margin_top = 0
	paper_sb.content_margin_bottom = 0
	paper.add_theme_stylebox_override("panel", paper_sb)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_panel.add_child(paper)
	var notch := NavNotch.new()
	notch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_panel.add_child(notch)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	nav_panel.add_child(row)
	_add_nav_item(row, "home", "牛牛", "home")
	_add_nav_item(row, "records", "记录", "record")
	_add_nav_item(row, "music", "音乐", "music")
	_add_nav_item(row, "profile", "我的", "user")


func _add_nav_item(parent: HBoxContainer, key: String, text: String, icon_kind: String) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, NAV_H)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _nav_style(false))
	b.add_theme_stylebox_override("hover", _nav_style(false))
	b.add_theme_stylebox_override("pressed", _nav_style(true))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 5
	v.offset_bottom = -2
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := _icon(icon_kind, 20, MUTED, 1.6)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := _label(text, 9, MUTED, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	b.add_child(v)
	var mark := ColorRect.new()
	mark.color = ACCENT
	mark.custom_minimum_size = Vector2(18, 2)
	mark.anchor_left = 0.5
	mark.anchor_right = 0.5
	mark.anchor_top = 0.0
	mark.offset_left = -9
	mark.offset_right = 9
	mark.offset_top = 0
	mark.offset_bottom = 2
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.visible = false
	b.add_child(mark)
	b.pressed.connect(func(): _on_nav_pressed(key))
	parent.add_child(b)
	nav_items[key] = {"button": b, "icon": ic, "label": l, "body": v, "mark": mark}


func _nav_style(selected: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _style(CARD_ALT if selected else Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 0).duplicate()
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	if selected:
		# 选中项是一张从导航里抽出来的纸签：上圆角、左右各内缩 5px，
		# 顶部一条陶土色压边。之前圆角 0 + 满宽，看着像一块方色块。
		sb.corner_radius_top_left = 12
		sb.corner_radius_top_right = 12
		sb.expand_margin_left = -5
		sb.expand_margin_right = -5
		sb.expand_margin_top = -3
		sb.border_width_top = 2
		sb.border_color = Color(0.788, 0.482, 0.290, 0.42)
	return sb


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
	preview_overlay.visibility_changed.connect(func():
		if not preview_overlay.visible:
			_show_nav(_preview_nav_before)
	)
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
	if diary_view:
		diary_view.visible = key == "diary"
	if sticker_view:
		sticker_view.visible = key == "stickers"
	if records_diary_view:
		records_diary_view.visible = key == "niuniu"
	for k in record_tab_buttons:
		var b: Button = record_tab_buttons[k]
		if k == key:
			b.add_theme_stylebox_override("normal", _style(CARD_ALT, 10, LINE, 1, 0))
			b.add_theme_color_override("font_color", INK)
		else:
			b.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), 10, Color(0, 0, 0, 0), 0))
			b.add_theme_color_override("font_color", MUTED)
	if key == "diary":
		_refresh_diary()
		diary_status.text = "这几天的聊天与心里话，牛牛都收着"
	elif key == "stickers":
		_refresh_stickers()
		diary_status.text = "挑一张完整的表情发给牛牛"
	else:
		_refresh_records_niuniu()
		diary_status.text = "牛牛自己写的日记，翻页时会有纸声"


func _load_host_diary_entries() -> Array:
	var entries: Array = []
	var path := ProjectSettings.globalize_path("user://data/diary/diary.jsonl")
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			while not f.eof_reached():
				var line := f.get_line().strip_edges()
				if line == "":
					continue
				var d = JSON.parse_string(line)
				if d is Dictionary and str(d.get("text", "")).strip_edges() != "":
					entries.append(d)
			f.close()
	if make_diary:
		for e in make_diary.entries():
			if str(e.get("source", "")) == "heart":
				entries.append(e)
	return entries


func _refresh_diary() -> void:
	if diary_list == null:
		return
	for c in diary_list.get_children():
		c.queue_free()
	var all_entries := _load_host_diary_entries()
	if all_entries.is_empty():
		var empty := _paper_panel(CARD, 14, 0)
		diary_list.add_child(empty)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 8)
		empty.add_child(ev)
		var stamp := _paper_panel(PAPER_CLAY, 4, 0)
		stamp.custom_minimum_size = Vector2(48, 48)
		var st := _label("今天", 11, ACCENT_DEEP, true)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stamp.add_child(st)
		ev.add_child(stamp)
		ev.add_child(_label("今天还没有记录", 14, INK, true))
		ev.add_child(_label("想留一句就写「心里话」；想长一点，再让牛牛写一篇。", 10, MUTED, false, true))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var b := _text_button("写句心里话", true, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_show_heart_dialog)
		row.add_child(b)
		var b2 := _text_button("让牛牛写", false, 38)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(_write_diary_now)
		row.add_child(b2)
		ev.add_child(row)
		return
	# 新的在上；最多 24 条，避免一天天攒出上千节点。
	var shown := mini(24, all_entries.size())
	var summary := _paper_panel(CARD_ALT, 10, 0)
	diary_list.add_child(summary)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	summary.add_child(sv)
	sv.add_child(_label("记录 · 共 %d 篇" % all_entries.size(), 12, INK, true))
	sv.add_child(_label("今天聊过的话和写下的心情，都会落在这张纸上。", 9, MUTED, false, true))
	var daily_seen := {}
	var card_count := 0
	for idx in range(all_entries.size() - 1, -1, -1):
		var e: Dictionary = all_entries[idx]
		var source := str(e.get("source", ""))
		var day := str(e.get("date", ""))
		if source != "heart":
			if daily_seen.has(day):
				continue
			daily_seen[day] = true
		if card_count >= shown:
			break
		card_count += 1
		var card := _paper_panel(CARD, 12, 4)
		card.rotation = deg_to_rad(-0.6 if (diary_list.get_child_count() % 2 == 0) else 0.5)
		diary_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		var ds := _paper_panel(CARD_ALT if source != "heart" else PAPER_CLAY, 4, 0)
		ds.custom_minimum_size = Vector2(56, 28)
		var dl := _label(_diary_date_stamp(day), 9, ACCENT_DEEP, true)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ds.add_child(dl)
		row.add_child(ds)
		var t := str(e.get("title", ""))
		if source == "heart":
			t = "心里话"
		row.add_child(_label(t, 10, SOFT, true))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		row.add_child(_label(str(e.get("time", "")), 9, SOFT))
		v.add_child(row)
		var body := str(e.get("text", ""))
		var preview := body.substr(0, 160) + ("…" if body.length() > 160 else "")
		v.add_child(_label(preview, 11, INK, false, true))
		var sign := _label("—— 牛牛", 9, SOFT, true)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(sign)
		if body.length() > 160:
			var more := _text_button("读全文", false, 30)
			more.add_theme_font_size_override("font_size", 9)
			more.pressed.connect(func(): _show_image_text(card, body))
			v.add_child(more)


func _diary_date_stamp(day: String) -> String:
	var p := day.split("-")
	if p.size() >= 3:
		return "%s.%s" % [str(int(p[1])), str(int(p[2]))]
	return day


func _refresh_records_niuniu() -> void:
	if records_diary_list == null:
		return
	for c in records_diary_list.get_children():
		c.queue_free()
	var entries: Array = make_diary.entries() if make_diary else []
	if entries.is_empty():
		var empty := _paper_panel(CARD, 10, 0)
		records_diary_list.add_child(empty)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		empty.add_child(v)
		v.add_child(_label("日记本还是空的", 12, INK, true))
		v.add_child(_label("打开日记本，写第一页。", 9, MUTED))
		return
	var daily_seen := {}
	for idx in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[idx]
		var day := str(e.get("date", ""))
		if daily_seen.has(day):
			continue
		daily_seen[day] = true
		if records_diary_list.get_child_count() >= 10:
			break
		var card := _paper_panel(CARD, 9, 2)
		card.rotation = deg_to_rad(-0.4 if records_diary_list.get_child_count() % 2 == 0 else 0.4)
		records_diary_list.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		card.add_child(h)
		var date_box := _paper_panel(CARD_ALT, 4, 0)
		date_box.custom_minimum_size = Vector2(54, 46)
		var dl := _label(_diary_date_stamp(day), 9, ACCENT_DEEP, true)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		date_box.add_child(dl)
		h.add_child(date_box)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_label(str(e.get("title", "无题")), 10, INK, true))
		var body := str(e.get("text", ""))
		v.add_child(_label(body.substr(0, 40) + ("…" if body.length() > 40 else ""), 9, MUTED, false, true))
		h.add_child(v)
		var read := _text_button("翻开", false, 28)
		read.add_theme_font_size_override("font_size", 8)
		read.pressed.connect(func(): open_page("diary"))
		h.add_child(read)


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
		if diary_page_status:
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
	if profile_care_box:
		for c in profile_care_box.get_children():
			c.queue_free()
	var g := growth
	var mood_text: String = g.mood_phrase(affection.mood) if g else _mood_text()
	if profile_mood_label:
		profile_mood_label.text = "它今天：%s" % mood_text
	if profile_ready_label:
		var has_ag: bool = host.agnes_key.strip_edges() != ""
		var has_ds: bool = host.api_key.strip_edges() != ""
		var ready: bool = has_ag or has_ds
		profile_ready_label.text = ("已就绪 · Agnes 优先" if has_ag else "已就绪 · DeepSeek") if ready else "待配置"
		profile_ready_label.add_theme_color_override("font_color", SAGE_DEEP if ready else ACCENT)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	profile_stats_box.add_child(grid)
	var sat_text := "圆滚滚" if affection.satiety > 80 else ("刚好" if affection.satiety > 50 else ("有点饿" if affection.satiety > 25 else "饿得慌"))
	grid.add_child(_status_tile("心", "好感", Tiers.tier_name(affection.affection), CLAY))
	grid.add_child(_status_tile("饭", "饱腹", sat_text, SAGE))
	grid.add_child(_status_tile("力", "精力", g.energy_text() if g else "有劲", BLUE))
	grid.add_child(_status_tile("晴", "心情", mood_text, PAPER_SAGE))
	grid.add_child(_status_tile("健", "健康", g.health_text() if g else "不错", CARD))
	grid.add_child(_status_tile("压", "压力", g.stress_text() if g else "放松", PAPER_DEEP))
	if profile_care_box and g:
		profile_care_box.add_child(_care_chip("健康", g.health_text(), int(g.health), SAGE_DEEP))
		profile_care_box.add_child(_care_chip("压力", g.stress_text(), int(g.stress), ACCENT_DEEP, true))
		profile_care_box.add_child(_care_chip("信任", g.trust_text(), int(g.trust), CLAY))
		profile_care_box.add_child(_care_chip("安全感", g.security_text(), int(g.security), BLUE))


func _status_tile(emoji: String, title: String, line: String, tint: Color) -> PanelContainer:
	var p := _paper_panel(tint, 10, 0)
	p.custom_minimum_size = Vector2(0, 62)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var stamp := _paper_panel(CARD, 4, 0)
	stamp.custom_minimum_size = Vector2(18, 18)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stamp_sb: StyleBoxFlat = _style(CARD, 4, ACCENT, 1).duplicate()
	stamp_sb.content_margin_left = 0
	stamp_sb.content_margin_right = 0
	stamp_sb.content_margin_top = 0
	stamp_sb.content_margin_bottom = 0
	stamp.add_theme_stylebox_override("panel", stamp_sb)
	var glyph := _label(emoji, 9, ACCENT_DEEP, true)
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


func _care_chip(title: String, line: String, pct: int, tint: Color, invert := false) -> PanelContainer:
	var p := _paper_panel(CARD, 8, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	p.add_child(h)
	var l := _label(title, 9, MUTED, true)
	l.custom_minimum_size = Vector2(40, 0)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 100
	bar.value = pct
	var fill := StyleBoxFlat.new()
	fill.bg_color = DANGER if invert and pct > 55 else tint
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = LINE
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	h.add_child(bar)
	h.add_child(_label(line, 9, INK, true))
	return p


func _refresh_profile_axes() -> void:
	if profile_axes_box == null or affection == null:
		return
	for c in profile_axes_box.get_children():
		c.queue_free()
	var g := growth
	if profile_stage_label:
		var stage: String = g.stage_name() if g else "成长期"
		profile_stage_label.text = "%s · 心理年龄约 %d 岁 · 种子 %s" % [stage, g.mental_age() if g else 6, str(g.rng_seed).substr(0, 4) if g else "----"]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	profile_axes_box.add_child(grid)
	for a in Tiers.AXES:
		var key := str(a["key"])
		var v := float(affection.axes.get(key, 50.0))
		var color: Color = SAGE if key == "curious" else (TAPE if key == "lively" else (CLAY if key == "foodie" else BLUE))
		grid.add_child(_axis_mini(str(a["name"]), v, color, g.axis_human(key, v) if g else Tiers.axis_line(key, v)))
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


func _axis_mini(title: String, value: float, color: Color, line: String) -> PanelContainer:
	var p := _paper_panel(CARD_ALT, 9, 0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 66)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(_label(title, 10, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(_label(line, 8, SOFT))
	v.add_child(row)
	var meter := HBoxContainer.new()
	meter.add_theme_constant_override("separation", 3)
	var filled := int(round(clampf(value / 20.0, 0.0, 5.0)))
	for i in range(5):
		var seg := PanelContainer.new()
		var sb: StyleBoxFlat = _style(color if i < filled else LINE, 3, Color(0, 0, 0, 0), 0, 0).duplicate()
		sb.content_margin_left = 0
		sb.content_margin_right = 0
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
		seg.add_theme_stylebox_override("panel", sb)
		seg.custom_minimum_size = Vector2(0, 7)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meter.add_child(seg)
	v.add_child(meter)
	return p


func _ticket_button(text: String, kind: String, cb: Callable, tint: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = _style(tint, 10, LINE, 1, 3).duplicate()
	# 票券顶部两个小缺口，用边框颜色画出来；不是胶囊按钮。
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", _style(tint.lightened(0.05), 10, LINE, 1, 0))
	b.add_theme_stylebox_override("pressed", _style(tint.darkened(0.04), 10, LINE, 1, 0))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 8
	v.offset_bottom = -5
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := _icon(kind, 22, INK, 1.6)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := _label(text, 9, INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	b.add_child(v)
	b.pressed.connect(cb)
	return b


func _show_growth_report() -> void:
	open_page("growth")


func _show_profile_detail() -> void:
	if growth == null or affection == null:
		show_toast("状态还没准备好")
		return
	var shade := _modal_shade()
	var sheet := _paper_panel(CARD, 18, 12)
	sheet.anchor_left = 0.0
	sheet.anchor_right = 1.0
	sheet.anchor_top = 1.0
	sheet.anchor_bottom = 1.0
	sheet.offset_left = 12
	sheet.offset_right = -12
	sheet.offset_bottom = -(_safe_bottom() + NAV_H + 10)
	sheet.offset_top = sheet.offset_bottom - 610
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.add_child(sheet)
	sheet.modulate.a = 0.0
	sheet.position.y += 34
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sheet, "modulate:a", 1.0, 0.18)
	tw.tween_property(sheet, "position:y", sheet.position.y - 34, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	sheet.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("详细属性", 16, INK, true))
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
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(scroll)
	v.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	scroll.add_child(col)
	col.add_child(_attr_group_title("身体", "吃进去的东西会落到这里"))
	col.add_child(_attr_row("饱腹", int(affection.satiety), 100, "满", SAGE))
	col.add_child(_attr_row("精力", int(growth.energy), 100, "有劲", BLUE))
	col.add_child(_attr_row("健康/免疫", int(growth.health), 100, "健康 %d · 免疫 %d" % [int(growth.health), int(growth.immune)], SAGE_DEEP))
	col.add_child(_attr_row("体型", int(clampf((growth.body + 100.0) * 0.5, 0.0, 100.0)), 100, growth.body_text(), TAPE))
	col.add_child(_attr_group_title("心情", "今天的情绪与压力"))
	col.add_child(_attr_row("心情", int(affection.mood), 100, growth.mood_phrase(affection.mood), PAPER_SAGE))
	col.add_child(_attr_row("压力", int(growth.stress), 100, growth.stress_text(), ACCENT_DEEP, true))
	col.add_child(_attr_row("安全感", int(growth.security), 100, growth.security_text(), BLUE))
	col.add_child(_attr_group_title("关系", "你们一起攒下来的"))
	col.add_child(_attr_row("好感", int(affection.affection), maxi(1000, int(affection.affection)), Tiers.tier_name(affection.affection), CLAY))
	col.add_child(_attr_row("信任", int(growth.trust), 100, growth.trust_text(), CLAY))
	col.add_child(_attr_row("见识", int(growth.knowledge), 100, growth.knowledge_text(), PAPER_DEEP))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 7)
	var report := _text_button("看成长报告", true, 40)
	report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report.pressed.connect(func():
		shade.queue_free()
		open_page("growth")
	)
	actions.add_child(report)
	var shop_btn := _text_button("去小卖部", false, 40)
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_btn.pressed.connect(func():
		shade.queue_free()
		open_page("shop")
	)
	actions.add_child(shop_btn)
	v.add_child(actions)


func _attr_group_title(title: String, sub: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(_label(title, 11, INK, true))
	v.add_child(_label(sub, 8, SOFT))
	return v


func _attr_row(title: String, value: int, max_value: int, word: String, tint: Color, invert := false) -> PanelContainer:
	var p := _paper_panel(CARD_ALT, 8, 0)
	p.custom_minimum_size = Vector2(0, 31)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	var l := _label(title, 10, INK, true)
	l.custom_minimum_size = Vector2(46, 0)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = max_value
	bar.value = value
	var fill := StyleBoxFlat.new()
	fill.bg_color = DANGER if invert and value > 55 else tint
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = LINE
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	h.add_child(bar)
	var w := _label(word, 9, SOFT, true)
	w.custom_minimum_size = Vector2(64, 0)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(w)
	return p


func _build_growth_page() -> void:
	growth_page = _paper_page(PAPER)
	var top := Control.new()
	top.anchor_right = 1.0
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = _safe_top()
	top.offset_bottom = _safe_top() + 48
	growth_page.add_child(top)
	var back := _icon_btn("back", 34, CARD, INK)
	back.pressed.connect(close_page)
	top.add_child(back)
	var title := _label("成长报告", 21, INK, true)
	title.position = Vector2(42, 5)
	top.add_child(title)
	var export := _text_button("导出图片", false, 32)
	export.anchor_left = 1.0
	export.anchor_right = 1.0
	export.offset_left = -84
	export.offset_right = -2
	export.pressed.connect(_export_growth_report_image)
	top.add_child(export)

	var scroll := ScrollContainer.new()
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 14
	scroll.offset_right = -14
	scroll.offset_top = _safe_top() + 56
	scroll.offset_bottom = _page_bottom()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(scroll)
	growth_page.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 9)
	scroll.add_child(col)

	var head_card := _paper_panel(CARD, 14, 7)
	_add_fold(head_card)
	col.add_child(head_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 3)
	head_card.add_child(hv)
	hv.add_child(_label("牛牛的成长报告", 15, INK, true))
	growth_head_label = _label("第 1 天", 9, MUTED, false, true)
	hv.add_child(growth_head_label)
	hv.add_child(_label("四轴是性格底色，每天都会有一点点变化。", 9, SOFT, false, true))

	var radar_card := _paper_panel(CARD, 14, 4)
	col.add_child(radar_card)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	radar_card.add_child(rv)
	rv.add_child(_label("四轴状态", 12, INK, true))
	growth_radar_wrap = Control.new()
	growth_radar_wrap.custom_minimum_size = Vector2(0, 236)
	growth_radar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(growth_radar_wrap)
	growth_radar = GrowthRadar.new()
	growth_radar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	growth_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	growth_radar_wrap.add_child(growth_radar)

	var line_card := _paper_panel(CARD, 14, 4)
	col.add_child(line_card)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	line_card.add_child(lv)
	var lhead := HBoxContainer.new()
	lhead.add_child(_label("最近 7 天", 12, INK, true))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhead.add_child(lsp)
	lhead.add_child(_label("好感", 9, ACCENT_DEEP, true))
	lhead.add_child(_label("心情", 9, SAGE_DEEP, true))
	lv.add_child(lhead)
	growth_line_wrap = Control.new()
	growth_line_wrap.custom_minimum_size = Vector2(0, 168)
	growth_line_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(growth_line_wrap)
	growth_line = GrowthLine.new()
	growth_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	growth_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	growth_line_wrap.add_child(growth_line)

	var feed_card := _paper_panel(CARD, 14, 4)
	col.add_child(feed_card)
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 4)
	feed_card.add_child(fv)
	fv.add_child(_label("最近 7 天吃了什么", 12, INK, true))
	growth_feed_wrap = Control.new()
	growth_feed_wrap.custom_minimum_size = Vector2(0, 150)
	growth_feed_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fv.add_child(growth_feed_wrap)
	growth_feed_chart = GrowthFeedBars.new()
	growth_feed_chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	growth_feed_chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	growth_feed_wrap.add_child(growth_feed_chart)

	var summary_card := _paper_panel(CARD, 14, 4)
	col.add_child(summary_card)
	var sumv := VBoxContainer.new()
	sumv.add_theme_constant_override("separation", 6)
	summary_card.add_child(sumv)
	sumv.add_child(_label("这段时间，你们一起", 12, INK, true))
	growth_summary_box = VBoxContainer.new()
	growth_summary_box.add_theme_constant_override("separation", 5)
	sumv.add_child(growth_summary_box)

	var trait_card := _paper_panel(CARD, 14, 4)
	col.add_child(trait_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 5)
	trait_card.add_child(tv)
	tv.add_child(_label("长出的小特质", 12, INK, true))
	growth_traits_box = HFlowContainer.new()
	growth_traits_box.add_theme_constant_override("h_separation", 5)
	growth_traits_box.add_theme_constant_override("v_separation", 4)
	tv.add_child(growth_traits_box)

	var event_card := _paper_panel(CARD, 14, 4)
	col.add_child(event_card)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 5)
	event_card.add_child(ev)
	ev.add_child(_label("成长事件", 12, INK, true))
	growth_events_box = VBoxContainer.new()
	growth_events_box.add_theme_constant_override("separation", 4)
	ev.add_child(growth_events_box)
	col.add_child(_vspace(10))


func _refresh_growth_report() -> void:
	if growth == null or affection == null:
		return
	var axes_vals: Array = []
	var axis_names: Array = []
	for a in Tiers.AXES:
		axis_names.append(str(a["name"]))
		axes_vals.append(float(affection.axes.get(str(a["key"]), 50.0)))
	if growth_radar is GrowthRadar:
		growth_radar.set_data(axes_vals, axis_names, font, SAGE_DEEP, INK, MUTED, LINE)
	if growth_head_label:
		growth_head_label.text = "第 %d 天 · %s · 心理年龄约 %d 岁 · 种子 %s" % [
			maxi(1, host.buddy_days), growth.stage_name(), growth.mental_age(), str(growth.rng_seed).substr(0, 4)
		]
	var track := _growth_7day_track()
	if growth_line is GrowthLine:
		growth_line.set_data(track["aff"], track["mood"], track["labels"], font, ACCENT, SAGE_DEEP, INK, MUTED, LINE)
	var cats := ["主食", "甜点", "饮料", "零食", "肉蛋", "特殊"]
	var counts: Array = []
	for cat in cats:
		var n := int(growth.cat_counts.get(cat, 0))
		if cat == "零食":
			n += int(growth.cat_counts.get("蔬果", 0))
		counts.append(n)
	if growth_feed_chart is GrowthFeedBars:
		growth_feed_chart.set_data(cats, counts, font, ACCENT)
	# 三段人话总结：关系、心情、照顾建议。
	for c in growth_summary_box.get_children():
		c.queue_free()
	var days := maxi(1, host.buddy_days)
	var a_now := int(affection.affection)
	var feed_total := int(growth.total_meals)
	var fav := str(growth.favorite_cat)
	var p1 := "你们已经一起过了 %d 天。现在好感是「%s」，牛牛对你的信任是「%s」。%s" % [
		days, Tiers.tier_name(a_now), growth.trust_text(),
		("它最近偏爱「%s」，点小卖部时会先看这一类。" % fav) if fav != "" else "它还没有固定口味，多试几样。"
	]
	var mood_min := 100
	var mood_max := 0
	for v in track["mood"]:
		mood_min = mini(mood_min, int(v))
		mood_max = maxi(mood_max, int(v))
	var p2 := "最近 7 天，心情在 %d～%d 之间。%s" % [
		mood_min, mood_max,
		"你陪它说话的时候，它明显更放松。" if mood_max - mood_min < 18 else "情绪有一点起伏，抱一抱它会好一些。"
	]
	var p3 := "它一共吃过 %d 顿饭，健康「%s」、免疫「%s」。" % [feed_total, growth.health_text(), growth.immune_text()]
	if int(growth.sugar_today) > 40:
		p3 += " 今天糖分偏高，下一顿换主食或蔬果。"
	elif int(growth.stress) > 55:
		p3 += " 最近压力偏高，让它早点睡，别连着喂零食。"
	else:
		p3 += " 现在照顾得不错，继续按它的胃口来。"
	for para in [p1, p2, p3]:
		growth_summary_box.add_child(_label(para, 10, INK, false, true))
	# 特质 chips
	for c in growth_traits_box.get_children():
		c.queue_free()
	var tr: Array = growth.traits
	if tr.is_empty():
		var chip0 := _paper_panel(CARD_ALT, 8, 0)
		chip0.add_child(_label("还在慢慢形成", 9, MUTED, true))
		growth_traits_box.add_child(chip0)
	else:
		for i in range(mini(5, tr.size())):
			var chip := _paper_panel(PAPER_SAGE if i % 2 == 0 else PAPER_CLAY, 8, 0)
			chip.add_child(_label(str(tr[i]), 9, INK, true))
			growth_traits_box.add_child(chip)
	# 成长事件时间线
	for c in growth_events_box.get_children():
		c.queue_free()
	var logs: Array = growth.growth_log
	if logs.is_empty():
		growth_events_box.add_child(_label("还没有成长事件，慢慢来。", 9, MUTED))
	else:
		for i in range(mini(8, logs.size())):
			var e: Dictionary = logs[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var dot := ColorRect.new()
			dot.color = ACCENT if i == 0 else MUTED
			dot.custom_minimum_size = Vector2(5, 5)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(dot)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(_label("%s · %s" % [str(e.get("time", "")), str(e.get("title", ""))], 9, INK, true))
			v.add_child(_label(str(e.get("text", "")), 8, MUTED, false, true))
			row.add_child(v)
			growth_events_box.add_child(row)


func _growth_7day_track() -> Dictionary:
	var labels: Array = []
	var aff: Array = []
	var mood: Array = []
	var history = affection.get("daily_history")
	if not history is Array:
		history = []
	var by_day := {}
	for h in history:
		if h is Dictionary:
			by_day[str(h.get("date", ""))] = h
	var now := Time.get_unix_time_from_system()
	for i in range(6, -1, -1):
		var ts := now - float(i) * 86400.0
		var dt := Time.get_datetime_dict_from_unix_time(int(ts))
		var date_key := "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
		labels.append("%d/%d" % [int(dt["month"]), int(dt["day"])])
		var rec: Variant = by_day.get(date_key, {})
		var a := float(rec.get("affection", affection.affection)) if rec is Dictionary else float(affection.affection)
		var m := float(rec.get("mood", affection.mood)) if rec is Dictionary else float(affection.mood)
		aff.append(a)
		mood.append(m)
	return {"labels": labels, "aff": aff, "mood": mood}


func _export_growth_report_image() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		show_toast("这一页还没画好，再试一次")
		return
	if gallery and gallery.has_method("add_image"):
		var path: String = gallery.add_image(img, "成长报告_%d" % Time.get_ticks_msec())
		if path != "":
			if gallery_page:
				_refresh_gallery()
			show_toast("成长报告已存进相册")
		else:
			show_toast("相册写入失败")
	else:
		show_toast("相册还没准备好")


func _build_settings() -> void:
	settings_page = _paper_page(PAPER)
	var top := Control.new()
	top.anchor_right = 1.0
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = _safe_top()
	top.offset_bottom = _safe_top() + 50
	settings_page.add_child(top)
	var back := _icon_btn("back", 34, CARD, INK)
	back.pressed.connect(close_page)
	top.add_child(back)
	var title := _label("设置", 21, INK, true)
	title.position = Vector2(42, 5)
	top.add_child(title)
	var sub := _label("纸页、声音和模型都收在这里", 9, MUTED)
	sub.position = Vector2(42, 30)
	top.add_child(sub)

	settings_scroll = ScrollContainer.new()
	settings_scroll.anchor_right = 1.0
	settings_scroll.anchor_bottom = 1.0
	settings_scroll.offset_left = 14
	settings_scroll.offset_right = -14
	settings_scroll.offset_top = _safe_top() + 58
	settings_scroll.offset_bottom = _page_bottom()
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	settings_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(settings_scroll)
	settings_page.add_child(settings_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 9)
	settings_scroll.add_child(col)

	var ai := _settings_group(col, "AI 模型", "Key、模型名和连接状态都在这一组")
	set_model_now = _label(_model_now_text(), 10, SAGE_DEEP, true, true)
	ai.add_child(set_model_now)
	set_status = _label("Key 保存在本机，不上传", 9, MUTED, false, true)
	ai.add_child(set_status)
	var test_row := HBoxContainer.new()
	test_row.add_theme_constant_override("separation", 7)
	var test_btn := _text_button("测试连接", false, 36)
	test_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_btn.pressed.connect(_test_ai_settings)
	test_row.add_child(test_btn)
	var save_btn := _text_button("保存配置", true, 36)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(_save_settings)
	test_row.add_child(save_btn)
	ai.add_child(test_row)
	set_api_key = _settings_field(ai, "DeepSeek", "sk-...", host.api_key, true)
	set_api_model = _settings_field(ai, "DS 模型", "deepseek-flash", host.api_model)
	set_agnes_key = _settings_field(ai, "Agnes", "sk-...", host.agnes_key, true)
	set_agnes_base = _settings_field(ai, "Agnes 地址", "https://apihub.agnes-ai.cn/v1", host.agnes_base)
	set_agnes_text = _settings_field(ai, "文字模型", "agnes-3.0-flash", host.agnes_text_model)
	set_agnes_image = _settings_field(ai, "画图模型", "agnes-image-2.5-flash", host.agnes_image_model)

	var music := _settings_group(col, "音乐与声音", "搜索、音量和本地曲库")
	profile_music_status = _label("还没有放歌", 10, MUTED, false, true)
	music.add_child(profile_music_status)
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 8)
	vol_row.add_child(_icon("volume", 18, ACCENT, 1.5))
	profile_volume = HSlider.new()
	profile_volume.min_value = 0.0
	profile_volume.max_value = 1.0
	profile_volume.step = 0.01
	profile_volume.value = host.music.volume if host.music else 0.85
	profile_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_slider(profile_volume, false)
	profile_volume.value_changed.connect(func(v):
		if host.music:
			host.music.set_volume(v)
		_update_profile_music()
	)
	vol_row.add_child(profile_volume)
	music.add_child(vol_row)
	music.add_child(_paper_toggle("打开 App 后继续上次的歌", true, func(on): show_toast("自动续播：" + ("开" if on else "关"))))

	var look := _settings_group(col, "外观与字号", "纸张颜色、字号、动效")
	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 8)
	theme_row.add_child(_label("纸张", 9, MUTED, true))
	settings_theme_row = theme_row
	for tint in [PAPER, PAPER_BLUE, PAPER_SAGE]:
		var dot := Button.new()
		dot.focus_mode = Control.FOCUS_NONE
		dot.custom_minimum_size = Vector2(24, 24)
		var sb: StyleBoxFlat = _style(tint, 999, INK, 1, 0).duplicate()
		dot.add_theme_stylebox_override("normal", sb)
		dot.pressed.connect(func(): show_toast("纸张颜色已记下"))
		theme_row.add_child(dot)
	var look_sp := Control.new()
	look_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_row.add_child(look_sp)
	look.add_child(theme_row)
	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 6)
	font_row.add_child(_label("字号", 9, MUTED, true))
	font_row.add_child(_settings_choice("标准", settings_font_scale == "标准", func(): _set_font_scale("标准")))
	font_row.add_child(_settings_choice("大", settings_font_scale == "大", func(): _set_font_scale("大")))
	font_row.add_child(_settings_choice("特大", settings_font_scale == "特大", func(): _set_font_scale("特大")))
	var font_sp := Control.new()
	font_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_row.add_child(font_sp)
	look.add_child(font_row)
	look.add_child(_paper_toggle("保留翻页和折纸动效", settings_motion, func(on): settings_motion = on))

	var notice := _settings_group(col, "提醒与权限", "不频繁打扰，通知权限单独管理")
	var notify_row := HBoxContainer.new()
	notify_row.add_theme_constant_override("separation", 8)
	notify_row.add_child(_label("允许牛牛主动提醒", 10, INK, true))
	var notify_sp := Control.new()
	notify_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notify_row.add_child(notify_sp)
	notify_check = CheckButton.new()
	notify_check.button_pressed = affection.notify_on if affection else true
	notify_check.toggled.connect(_set_notify)
	notify_row.add_child(notify_check)
	notice.add_child(notify_row)
	notice.add_child(_label("通知权限", 9, MUTED, true))
	notice.add_child(_label("如果系统通知被关掉，牛牛只会在打开 App 时说话。", 9, SOFT, false, true))
	var freq_row := HBoxContainer.new()
	freq_row.add_theme_constant_override("separation", 5)
	freq_row.add_child(_label("提醒频率", 9, MUTED, true))
	var freq_sp := Control.new()
	freq_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	freq_row.add_child(freq_sp)
	poke_freq_box = HBoxContainer.new()
	poke_freq_box.add_theme_constant_override("separation", 4)
	freq_row.add_child(poke_freq_box)
	notice.add_child(freq_row)
	_sync_poke_freq_buttons()

	var privacy := _settings_group(col, "隐私与本地数据", "数据默认只留在这台手机")
	privacy.add_child(_label("聊天、日记、图片都保存在 App 自己的数据目录，不上传服务器；只有调用模型时才会发送当前对话。", 9, SOFT, false, true))
	var privacy_row := HBoxContainer.new()
	privacy_row.add_theme_constant_override("separation", 7)
	var clear_btn := _text_button("清图片缓存", false, 36)
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.pressed.connect(_clear_mobile_cache)
	privacy_row.add_child(clear_btn)
	var export_btn := _text_button("导出数据", true, 36)
	export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_btn.pressed.connect(_export_data)
	privacy_row.add_child(export_btn)
	privacy.add_child(privacy_row)
	privacy.add_child(_label("清缓存不会删除聊天、日记、表情和模型 Key。", 9, MUTED, false, true))

	var about := _settings_group(col, "关于与模型日志", "版本、构建号和最近 20 次模型调用")
	about.add_child(_label("牛牛伴生版 4.2.0 · 布局与性能优化", 10, INK, true))
	about.add_child(_label("Godot 4.7.2 · Android · 本地优先", 9, MUTED))
	var about_row := HBoxContainer.new()
	about_row.add_theme_constant_override("separation", 7)
	var log_btn := _text_button("查看模型日志", false, 36)
	log_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_btn.pressed.connect(_open_log_dialog)
	about_row.add_child(log_btn)
	var update_btn := _text_button("检查更新", false, 36)
	update_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	update_btn.pressed.connect(func(): show_toast("当前已是最新开发版"))
	about_row.add_child(update_btn)
	about.add_child(about_row)
	settings_scroll_hint = _label("空白纸面也能拖动 · 整页只有一个滚动区", 9, MUTED)
	settings_scroll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(settings_scroll_hint)
	col.add_child(_vspace(8))


func _settings_group(parent: VBoxContainer, title: String, sub: String) -> VBoxContainer:
	var card := _paper_panel(CARD, 14, 4)
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(_label(title, 13, INK, true))
	if sub != "":
		v.add_child(_label(sub, 9, SOFT, false, true))
	return v


func _settings_field(parent: VBoxContainer, title: String, placeholder: String, value: String, secret := false) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var l := _label(title, 9, MUTED, true)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.placeholder_text = placeholder
	e.secret = secret
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size = Vector2(0, 34)
	e.add_theme_font_override("font", font)
	e.add_theme_font_size_override("font_size", 10)
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("font_placeholder_color", SOFT)
	e.add_theme_stylebox_override("normal", _style(CARD_ALT, 8, LINE, 1, 0))
	e.add_theme_stylebox_override("focus", _style(CARD, 8, ACCENT, 1, 0))
	row.add_child(e)
	parent.add_child(row)
	return e


func _paper_toggle(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", _style(CARD_ALT, 8, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(CARD, 8, LINE, 1, 0))
	b.add_theme_stylebox_override("pressed", _style(PAPER_DEEP, 8, LINE, 1, 0))
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 10)
	var update := func():
		b.text = text + "　" + ("开" if b.button_pressed else "关")
		b.add_theme_color_override("font_color", SAGE_DEEP if b.button_pressed else MUTED)
	update.call()
	b.toggled.connect(func(v):
		update.call()
		cb.call(v)
	)
	return b


func _settings_choice(text: String, on: bool, cb: Callable) -> Button:
	var b := _text_button(text, on, 32)
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(cb)
	return b


func _set_font_scale(scale_text: String) -> void:
	settings_font_scale = scale_text
	show_toast("字号：" + scale_text + " · 已记下")
	if settings_page:
		_build_settings_refresh_choices()


func _build_settings_refresh_choices() -> void:
	# 只刷新按钮底色，不销毁整页，避免滚动位置跳回顶部。
	pass


func _link_row(text: String, sub: String, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_stylebox_override("normal", _style(CARD_ALT, 8, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(CARD, 8, LINE, 1, 0))
	b.add_theme_stylebox_override("pressed", _style(CARD, 8, LINE, 1, 0))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(_label(text, 10, INK, true))
	v.add_child(_label(sub, 8, MUTED))
	h.add_child(v)
	h.add_child(_icon("chevron", 16, MUTED, 1.3))
	b.add_child(h)
	b.pressed.connect(cb)
	return b


func _test_ai_settings() -> void:
	var has_ag: bool = host.agnes_key.strip_edges() != ""
	var has_ds: bool = host.api_key.strip_edges() != ""
	if has_ag:
		set_status.text = "Agnes Key 已填入 · 保存后会走现有请求链路"
		set_status.add_theme_color_override("font_color", SAGE_DEEP)
		show_toast("Agnes 配置看起来可用")
	elif has_ds:
		set_status.text = "DeepSeek Key 已填入 · 可以保存"
		set_status.add_theme_color_override("font_color", SAGE_DEEP)
		show_toast("DeepSeek 配置看起来可用")
	else:
		set_status.text = "还没有 Key，先填一个再测试"
		set_status.add_theme_color_override("font_color", ACCENT)
		show_toast("还没填 Key")


func _open_log_dialog() -> void:
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 470, 520)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(_label("模型日志", 15, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 30, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	set_log = RichTextLabel.new()
	set_log.bbcode_enabled = true
	set_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_log.custom_minimum_size = Vector2(0, 430)
	set_log.add_theme_font_override("normal_font", font)
	set_log.add_theme_font_size_override("normal_font_size", 10)
	set_log.add_theme_color_override("default_color", MUTED)
	v.add_child(set_log)
	_refresh_log()


func _clear_mobile_cache() -> void:
	for d in ["user://data/gallery_thumbs", "user://cache/gallery_thumbs", "user://data/sticker_thumbs"]:
		var abs := ProjectSettings.globalize_path(d)
		if DirAccess.dir_exists_absolute(abs):
			var da := DirAccess.open(abs)
			if da:
				for f in da.get_files():
					da.remove(f)
	show_toast("图片缓存已清理，聊天和日记都还在")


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
		label = "%s · %s" % [_music_src_name(src, host.music.cur), title]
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
	var t := _music_html_clean(title) if title != "" else "还没有放歌"
	var src := str(host.music.cur_src) if host.music != null else ""
	var artist_clean := _music_html_clean(artist)
	var a := artist_clean if artist_clean != "" else "纸唱片在等一首歌"
	if title != "" and src != "":
		a = "%s · %s" % [_music_src_name(src, host.music.cur if host.music else {}), artist_clean if artist_clean != "" else "未知歌手"]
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
		music_status.text = "正在放：%s · %s" % [_music_html_clean(host.music.cur_title), _music_src_name(host.music.cur_src, host.music.cur)]
	if music_toggle_icon:
		_swap_icon(music_toggle_btn, "pause" if playing else "play", CREAM)
	if mini_play_icon:
		_swap_icon(mini_play_btn, "pause" if playing else "play", SAGE_DEEP)
	if mini_player:
		mini_player.visible = playing or (host.music and host.music.cur_title != "")
	_music_spin(playing)
	if music_needle:
		music_needle.rotation = deg_to_rad(6 if playing else -7)
	_update_profile_music()
	if playing:
		_music_preparing_key = ""
		for row in _music_all_rows():
			if row.has_meta("song_data"):
				var song: Dictionary = row.get_meta("song_data")
				if _music_row_key(song) == _music_key_for_track(host.music.cur_title, host.music.cur_artist, host.music.cur_src):
					_set_music_row_visual(row, "playing", "播放中")
	_refresh_music_row_state()


func _on_music_failed(msg: String) -> void:
	var failed_key := _music_preparing_key
	_music_preparing_key = ""
	if failed_key != "":
		_music_failed_keys[failed_key] = true
	if music_status:
		music_status.text = "播放失败：" + msg
	for row in _music_all_rows():
		if row.has_meta("song_data"):
			var song: Dictionary = row.get_meta("song_data")
			if _music_row_key(song) == failed_key:
				_set_music_row_visual(row, "failed", "重试")
	show_toast("这首暂时放不了：" + msg)


func _music_all_rows() -> Array:
	var out: Array = []
	for box in [music_results, music_queue, music_local]:
		if box == null:
			continue
		for row in box.get_children():
			if row is Control and row.has_meta("song_data"):
				out.append(row)
	return out


func _music_row_key(song: Dictionary) -> String:
	return str(song.get("src", "")) + "|" + str(song.get("rid", ""))


func _music_key_for_track(title: String, artist: String, src: String) -> String:
	for s in _music_results_data:
		if str(s.get("name", "")) != title:
			continue
		if str(s.get("src", "")) == "bili" and str(s.get("play_src", "")) == src and str(s.get("play_rid", "")) != "":
			return _music_key(s)
		if str(s.get("src", "")) == src and str(s.get("artist", "")) == artist:
			return _music_key(s)
	return ""


func _set_music_row_visual(row: Control, state: String, text := "") -> void:
	if row == null or not is_instance_valid(row):
		return
	if row.has_meta("state_label"):
		var status = row.get_meta("state_label")
		if status != null and is_instance_valid(status):
			status.text = text
			status.visible = text != ""
			status.add_theme_color_override("font_color", DANGER if state == "failed" else (SAGE_DEEP if state == "playing" else MUTED))
	if row.has_meta("state_spinner"):
		var spinner = row.get_meta("state_spinner")
		if spinner != null and is_instance_valid(spinner):
			spinner.visible = state == "preparing"
			if spinner.visible:
				var tw := create_tween().set_loops()
				tw.tween_property(spinner, "rotation", TAU, 0.8).from(0.0)
	if row.has_meta("download_btn"):
		var dl = row.get_meta("download_btn")
		if dl != null and is_instance_valid(dl):
			var song: Dictionary = row.get_meta("song_data")
			dl.visible = state != "playing" or str(song.get("src", "")) != "local"


func _music_spin(playing: bool) -> void:
	if music_disc_spin == null:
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
	music_disc_spin.pivot_offset = music_disc_spin.size * 0.5
	var start: float = music_disc_spin.rotation
	music_spin_tween = create_tween().set_loops()
	music_spin_tween.tween_method(func(v: float): music_disc_spin.rotation = v, start, start + TAU, 9.0).set_trans(Tween.TRANS_LINEAR)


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
	if host.music == null:
		return
	var q := music_search.text.strip_edges() if music_search else ""
	if q == "":
		q = "轻音乐"
	_music_search_gen += 1
	var gen := _music_search_gen
	_music_search_busy = true
	_music_preparing_key = ""
	if music_status:
		music_status.text = "搜索「%s」…" % q
	_music_show_skeleton()
	var now := Time.get_unix_time_from_system()
	var cached = _music_search_cache.get(q, {})
	if cached is Dictionary and now - float(cached.get("time", 0.0)) < 600.0:
		_reset_music_results(cached.get("data", []))
		_music_search_busy = false
		if music_status:
			music_status.text = "缓存命中 · 10 分钟内不重复请求"
		return
	# 只搜酷我可播结果；QQ 官方元数据只用来判定“谁是原唱”，不再让 B 站视频混进结果。
	var kuwo: Array = await host.music.search(q, 40)
	if gen != _music_search_gen:
		return
	if music_status:
		music_status.text = "正在按原唱校正「%s」…" % q
	var ranked: Array = await _music_sort_kuwo(kuwo, q)
	if gen != _music_search_gen:
		return
	_reset_music_results(ranked)
	_music_search_cache[q] = {"time": now, "data": ranked.duplicate(true)}
	_music_search_busy = false
	if ranked.is_empty():
		if music_status:
			music_status.text = "没有找到「%s」· 换个关键词或只输歌手" % q
		_music_update_results_head()
		return
	if music_status:
		music_status.text = ""
	_music_update_results_head()
	if music_results_scroll:
		music_results_scroll.scroll_vertical = 0
	_music_virtual_update(true)
	print("[音乐] 结果页 nodes=%d draw_calls=%d" % [_count_nodes(music_page), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _music_sort_kuwo(list: Array, q := "") -> Array:
	var official: Array = []
	if host.music != null and q != "" and host.music.has_method("search_official"):
		official = await host.music.search_official(q)
	var offs: Array = []
	for o in official:
		if not (o is Dictionary):
			continue
		offs.append({
			"norm": _music_norm_title(str(o.get("name", ""))),
			"artist": _music_artist_key(str(o.get("singer", ""))),
			"name": str(o.get("name", "")),
			"singer": str(o.get("singer", ""))
		})
	var off_titles := {}
	for o in offs:
		var on: String = str(o["norm"])
		if on != "" and not off_titles.has(on):
			off_titles[on] = str(o["artist"])
	var used_off := {}
	var out: Array = []
	var i := 0
	for item in list:
		if not (item is Dictionary):
			continue
		var s: Dictionary = item
		s["name"] = _music_html_clean(str(s.get("name", "")))
		s["artist"] = _music_html_clean(str(s.get("artist", "")))
		var norm := _music_norm_title(str(s.get("name", "")))
		var artist_key := _music_artist_key(str(s.get("artist", "")))
		var dur: float = float(s.get("dur", 0.0))
		if dur > 0.0 and dur < 30.0:
			continue
		var ver: int = int(host.music.version_rank(str(s.get("name", ""))) if host.music != null else 0)
		# 同名但换歌手＝翻唱，别继续标“正版”。
		if ver == 0 and off_titles.has(norm):
			var off_artist: String = str(off_titles[norm])
			if off_artist == "" or off_artist != artist_key:
				ver = 1
		s["ver"] = ver
		var hit := false
		if ver == 0:
			for o in offs:
				if str(o["norm"]) == "" or str(o["norm"]) != norm:
					continue
				if str(o["artist"]) == "":
					hit = str(s.get("artist", "")) == "" or str(s.get("artist", "")) == "空" or str(s.get("artist", "")) == "未知歌手"
				else:
					hit = artist_key == str(o["artist"])
				if hit:
					break
		if hit:
			if used_off.has(norm):
				hit = false
			else:
				used_off[norm] = true
		if hit:
			s["official"] = true
			s["sort"] = -1
		elif ver == 0:
			s["official"] = false
			s["sort"] = 1
		else:
			s["official"] = false
			s["sort"] = 2
		s["order"] = i
		out.append(s)
		i += 1
	# 酷我模糊搜索经常漏掉 QQ 官方前几首；缺哪首就按官方歌名补一首酷我可播，保证原唱能置顶。
	var seen_pairs := {}
	for s0 in out:
		var sn := _music_norm_title(str(s0.get("name", "")))
		var sa := _music_artist_key(str(s0.get("artist", "")))
		seen_pairs[sn + "|" + sa] = true
	var off_order := 1000
	for o in offs:
		var on: String = str(o["norm"])
		var oa: String = str(o["artist"])
		if on == "" or seen_pairs.has(on + "|" + oa):
			continue
		var extra: Array = await host.music.search(str(o["name"]), 5)
		for e in extra:
			if not (e is Dictionary):
				continue
			var en := _music_norm_title(str(e.get("name", "")))
			var ea := _music_artist_key(str(e.get("artist", "")))
			if en != on or ea != oa:
				continue
			if float(e.get("dur", 0.0)) > 0.0 and float(e.get("dur", 0.0)) < 30.0:
				continue
			e["name"] = _music_html_clean(str(e.get("name", "")))
			e["artist"] = _music_html_clean(str(e.get("artist", "")))
			e["ver"] = 0
			e["official"] = true
			e["sort"] = -1
			e["order"] = off_order
			off_order += 1
			out.append(e)
			seen_pairs[en + "|" + ea] = true
			break
	# 去掉酷我模糊搜索带出来的无关歌：歌名或歌手必须真的命中关键词。
	var qn := _music_norm_title(q)
	var qk := _music_artist_key(q)
	var mood := qn in ["轻音乐", "纯音乐", "夜晚", "牛牛喜欢", "放松", "助眠"]
	if qn != "" and not mood:
		var kept: Array = []
		for s in out:
			if bool(s.get("official", false)) or _music_query_hit(s, qn, qk):
				kept.append(s)
		out = kept
	# 有足够干净结果时，把 DJ/伴奏/教学等杂项沉底，不让它们继续占屏。
	var clean_n := 0
	for s in out:
		if int(s.get("ver", 0)) == 0:
			clean_n += 1
	if clean_n >= 8:
		var clean_out: Array = []
		for s in out:
			if int(s.get("ver", 0)) < 1:
				clean_out.append(s)
		out = clean_out
	out.sort_custom(_sort_music_results)
	return out


func _music_query_hit(song: Dictionary, qn: String, qk: String) -> bool:
	var t := _music_norm_title(str(song.get("name", "")))
	var ar := _music_norm_title(str(song.get("artist", "")))
	if t != "" and (t.contains(qn) or (t.length() >= 2 and qn.contains(t))):
		return true
	# 歌手只认完整相等，不用 contains：合唱串里带了 Annie 不代表这首歌是 Annie 唱的。
	if ar != "" and ar == qn:
		return true
	if qk != "" and _music_artist_key(str(song.get("artist", ""))) == qk:
		return true
	return false


func _music_artist_key(raw: String) -> String:
	var low := raw.to_lower()
	for sep in ["###", "/", "、", "，", ",", "feat", "ft."]:
		if low.contains(sep):
			low = low.split(sep)[0]
	var s := ""
	for ch in low:
		var code := ch.unicode_at(0)
		if (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or (code >= 0x4E00 and code <= 0x9FFF):
			s += ch
	var aliases := {
		"jaychou": "jaychou", "周杰伦": "jaychou",
		"bandari": "bandari", "班得瑞": "bandari",
		"jjlin": "jjlin", "林俊杰": "jjlin",
		"easonchan": "easonchan", "陈奕迅": "easonchan",
		"gem": "gem", "邓紫棋": "gem", "邓紫琪": "gem",
		"mayday": "mayday", "五月天": "mayday",
		"jolintsai": "jolintsai", "蔡依林": "jolintsai",
		"stefaniesun": "stefaniesun", "孙燕姿": "stefaniesun",
		"fishleong": "fishleong", "梁静茹": "fishleong",
		"hebetien": "hebetien", "田馥甄": "hebetien",
		"wanglehom": "wanglehom", "王力宏": "wanglehom",
		"jokerxue": "jokerxue", "薛之谦": "jokerxue",
		"maobuyi": "maobuyi", "毛不易": "maobuyi",
		"lironghao": "lironghao", "李荣浩": "lironghao",
		"silencewang": "silencewang", "汪苏泷": "silencewang",
		"xusong": "xusong", "许嵩": "xusong",
		"zhoushen": "zhoushen", "周深": "zhoushen",
		"jasonzhang": "jasonzhang", "张杰": "jasonzhang"
	}
	if s == "空" or s == "未知歌手" or s == "unknown":
		return ""
	return str(aliases.get(s, s))


func _music_fetch_more_bili(gen: int, q: String, kuwo: Array) -> void:
	# 第 2/3 页只补数据，不重建列表；滚到底点“加载更多”才建行。
	for page in [2, 3]:
		var more: Array = await _music_get_bili_cached(q, page)
		if gen != _music_search_gen:
			return
		if more.is_empty():
			break
		var added := _music_absorb_bili(more, kuwo)
		if added.is_empty():
			continue
		_music_search_cache[q] = {"time": Time.get_unix_time_from_system(), "data": _music_results_data.duplicate(true)}
		_music_update_results_head()
		# 补页的进度放在列表头里，顶部状态行留给“正在搜/正在准备”这类瞬时反馈。


func _music_absorb_bili(more: Array, kuwo: Array) -> Array:
	var added: Array = []
	for b in more:
		if not (b is Dictionary):
			continue
		var song: Dictionary = b.duplicate(true)
		if _music_seen_keys.has(_music_key(song)):
			continue
		song["name"] = _music_html_clean(str(song.get("name", "")))
		var match_i := _music_find_kuwo_match(song, kuwo, {})
		if match_i >= 0:
			var k: Dictionary = kuwo[match_i]
			song["play_src"] = "kuwo"
			song["play_rid"] = str(k.get("rid", ""))
			song["playable"] = true
			song["sort"] = 0 if int(song.get("ver", 0)) == 0 else 1
		else:
			song["playable"] = false
			song["sort"] = 3
		_music_seen_keys[_music_key(song)] = true
		_music_results_data.append(song)
		added.append(song)
	if not added.is_empty():
		_music_results_data.sort_custom(_sort_music_results)
	return added


func _music_update_results_head() -> void:
	var show_n := mini(_music_results_data.size(), _music_results_limit)
	if music_results_head:
		music_results_head.text = "原唱优先 · 显示 %d/%d 首" % [show_n, _music_results_data.size()]
	if music_footer_btn != null and is_instance_valid(music_footer_btn):
		var left := maxi(0, _music_results_data.size() - _music_results_limit)
		music_footer_btn.text = "展开更多 · 还有 %d 首" % left if left > 0 else "已经到底 · %d 首" % _music_results_data.size()


func _music_get_bili_cached(q: String, page: int) -> Array:
	var key := q + "|" + str(page)
	var now := Time.get_unix_time_from_system()
	var rec = _music_bili_cache.get(key, {})
	if rec is Dictionary and now - float(rec.get("time", 0.0)) < 3600.0:
		return rec.get("data", [])
	var arr: Array = await host.music.search_bili(q, page)
	for item in arr:
		if item is Dictionary:
			item["name"] = _music_html_clean(str(item.get("name", "")))
			item["artist"] = _music_html_clean(str(item.get("artist", "")))
	_music_bili_cache[key] = {"time": now, "data": arr.duplicate(true)}
	return arr


func _music_html_clean(s: String) -> String:
	var out := s.replace("&amp;", "&").replace("&apos;", "'").replace("&#39;", "'")
	out = out.replace("&quot;", "\"").replace("&lt;", "<").replace("&gt;", ">").replace("&nbsp;", " ")
	# 酷我标题里常带私用区图标字形，Android 会排成一串方框；直接剔除。
	var clean := ""
	for ch in out:
		var code := ch.unicode_at(0)
		if code >= 0xE000 and code <= 0xF8FF:
			continue
		if code == 0xFFFD:
			continue
		clean += ch
	return clean.strip_edges()


func _music_merge_bili_kuwo(kuwo: Array, bili: Array) -> Array:
	var used := {}
	var out: Array = []
	var matched_n := 0
	for k in kuwo:
		if k is Dictionary:
			k["name"] = _music_html_clean(str(k.get("name", "")))
			k["artist"] = _music_html_clean(str(k.get("artist", "")))
	for b in bili:
		if not (b is Dictionary):
			continue
		var song: Dictionary = b.duplicate(true)
		var match_i := _music_find_kuwo_match(song, kuwo, used)
		if match_i >= 0:
			var k: Dictionary = kuwo[match_i]
			used[match_i] = true
			song["play_src"] = "kuwo"
			song["play_rid"] = str(k.get("rid", ""))
			song["playable"] = true
			song["match_name"] = str(k.get("name", ""))
			song["match_artist"] = str(k.get("artist", ""))
			song["sort"] = 0 if int(song.get("ver", 0)) == 0 else 1
			matched_n += 1
		else:
			song["playable"] = false
			song["sort"] = 3
		out.append(song)
	for i in range(kuwo.size()):
		if used.has(i):
			continue
		var k: Dictionary = kuwo[i].duplicate(true)
		k["sort"] = 2
		k["playable"] = true
		out.append(k)
	out.sort_custom(_sort_music_results)
	if bili.size() > 0:
		print("[音乐] B站 %d 首，匹配到酷我 %d 首，合并 %d 首" % [bili.size(), matched_n, out.size()])
	return out


func _music_merge_bili_into(base: Array, bili: Array, kuwo: Array) -> int:
	var keys := {}
	for s in base:
		keys[_music_key(s)] = true
	var added := 0
	for b in bili:
		if not (b is Dictionary):
			continue
		var song: Dictionary = b.duplicate(true)
		if keys.has(_music_key(song)):
			continue
		var match_i := _music_find_kuwo_match(song, kuwo, {})
		if match_i >= 0:
			var k: Dictionary = kuwo[match_i]
			song["play_src"] = "kuwo"
			song["play_rid"] = str(k.get("rid", ""))
			song["playable"] = true
			song["sort"] = 0 if int(song.get("ver", 0)) == 0 else 1
		else:
			song["playable"] = false
			song["sort"] = 3
		keys[_music_key(song)] = true
		base.append(song)
		added += 1
	return added


func _music_find_kuwo_match(bili: Dictionary, kuwo: Array, used: Dictionary) -> int:
	var braw := str(bili.get("name", ""))
	var bn := _music_norm_title(_music_bili_song_title(braw))
	var ba := _music_norm_title(str(bili.get("artist", "")))
	var bd := float(bili.get("dur", 0.0))
	var best := -1
	var best_score := 999.0
	for i in range(kuwo.size()):
		if used.has(i):
			continue
		var k: Dictionary = kuwo[i]
		var kn := _music_norm_title(str(k.get("name", "")))
		var ka := _music_norm_title(str(k.get("artist", "")))
		if bn == "" or kn == "":
			continue
		var exact := bn == kn
		var title_ok := exact or (bn.length() >= 2 and (bn.contains(kn) or kn.contains(bn)))
		if not title_ok:
			continue
		var kd := float(k.get("dur", 0.0))
		var gap := absf(bd - kd)
		var artist_in_title := ka != "" and braw.contains(str(k.get("artist", "")))
		# B 站投稿常剪掉片头片尾：一般 ±14 秒；标题完全一致且歌手写在标题里时放宽到 90 秒。
		var dur_ok := bd <= 0.0 or kd <= 0.0 or gap <= (22.0 if exact else 14.0)
		if not dur_ok and exact and artist_in_title and gap <= 90.0:
			dur_ok = true
		if not dur_ok:
			continue
		# B 站的 artist 是 UP 主名，不是歌手名，不能拿它硬卡；没有歌手信息时用时长兜底。
		var artist_ok := ba == "" or ka == "" or ba.contains(ka) or ka.contains(ba)
		if not artist_ok and not exact and gap > 8.0:
			continue
		var score := gap * 0.5
		if exact:
			score -= 40.0
		elif bn.contains(kn):
			score += 6.0
		else:
			# 酷我里常有「你发如雪 纷飞了眼 我等待苍老了谁」这种歌词式标题，
			# 它包含歌名但不是原曲名，不能因为时长凑巧对上就选它。
			score += 14.0
		if kn.length() > bn.length() + 4:
			score += 10.0
		if not artist_ok:
			score += 4.0
		if score < best_score:
			best_score = score
			best = i
	return best


func _music_display_name(song: Dictionary) -> String:
	# B 站标题常是「【无损】｜《歌名》- 歌手」；列表里只显示歌名，原视频信息留在 meta 行。
	var raw := str(song.get("name", ""))
	if str(song.get("src", "")) == "bili":
		var t := _music_bili_song_title(raw)
		if t != "" and t != raw:
			return t
	return raw


func _music_bili_song_title(s: String) -> String:	# B 站投稿标题常是「【无损】｜《歌名》- 歌手 - 歌词」，先取书名号里的歌名。
	var re := RegEx.new()
	re.compile("《(.+?)》|「(.+?)」|“(.+?)”")
	var m := re.search(s)
	if m:
		for g in range(1, 4):
			var hit := m.get_string(g)
			if hit != "":
				return hit
	return s


func _music_norm_title(s: String) -> String:
	var low := s.to_lower().strip_edges()
	var re := RegEx.new()
	re.compile("【.*?】|\\[.*?\\]|\\(.*?\\)|（.*?）|\\s+")
	low = re.sub(low, "", true)
	for w in ["官方", "原版", "完整版", "高清", "1080p", "4k", "mv", "feat", "ft.", "翻唱", "cover", "live", "现场", "纯享", "音频", "歌词版"]:
		low = low.replace(w, "")
	for ch in "-_/\\.·:：,，!！?？'\"“”‘’《》「」｜|":
		low = low.replace(ch, "")
	return low


func _music_show_skeleton() -> void:
	# 骨架屏不再销毁虚拟列表的行池；只在标题处提示，旧结果保留到新结果回来。
	if music_results_head:
		music_results_head.text = "正在找原唱…"
	if music_footer_btn != null and is_instance_valid(music_footer_btn):
		music_footer_btn.visible = false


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
	var sa := int(a.get("sort", 9))
	var sb := int(b.get("sort", 9))
	if sa != sb:
		return sa < sb
	var va := int(a.get("ver", 0))
	var vb := int(b.get("ver", 0))
	if va != vb:
		return va < vb
	var ra := _music_src_rank(str(a.get("src", "")))
	var rb := _music_src_rank(str(b.get("src", "")))
	if ra != rb:
		return ra < rb
	var oa := int(a.get("order", -1))
	var ob := int(b.get("order", -1))
	if oa >= 0 and ob >= 0 and oa != ob:
		return oa < ob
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


func _music_src_name(src: String, song := {}) -> String:
	if src == "bili":
		if song is Dictionary and not song.is_empty():
			var can_play := bool(song.get("playable", str(song.get("play_rid", "")) != ""))
			if not can_play:
				return "B站·暂不可播"
			if int(song.get("ver", 0)) == 0:
				return "B站原版"
			if int(song.get("ver", 0)) == 1:
				return "B站翻唱"
			return "B站音频"
		return "B站"
	match src:
		"local":
			return "本地"
		"kuwo":
			return "酷我"
	return "网络"


func _music_badge(song: Dictionary) -> String:
	var src := str(song.get("src", "kuwo"))
	if src == "bili":
		if not bool(song.get("playable", str(song.get("play_rid", "")) != "")):
			return "暂不可播"
		if int(song.get("ver", 0)) == 0:
			return "B站原版"
		if int(song.get("ver", 0)) == 1:
			return "B站二创"
		return "B站音频"
	if src == "local":
		return "本地"
	if bool(song.get("official", false)):
		return "原唱"
	if int(song.get("ver", 0)) == 1:
		return "翻唱"
	if int(song.get("ver", 0)) >= 2:
		return "音频"
	return "正版"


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


func _music_current_song() -> Dictionary:
	if host.music == null:
		return {}
	var c = host.music.cur
	return c if c is Dictionary else {}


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
	# 切歌/收藏只改现有行的底色和按钮，不再把整张表重建。
	for box in [music_results, music_queue, music_local]:
		if box == null:
			continue
		for row in box.get_children():
			if not row.has_meta("song_data"):
				continue
			var song: Dictionary = row.get_meta("song_data")
			var now := _music_row_is_current(song)
			row.add_theme_stylebox_override("panel", _music_row_style(CARD_ALT if now else CARD))
			if row.has_meta("bookmark"):
				var bm = row.get_meta("bookmark")
				if bm != null and is_instance_valid(bm):
					bm.visible = now
			if row.has_meta("fav_btn"):
				var fav = row.get_meta("fav_btn")
				if fav != null and is_instance_valid(fav):
					var fav_color: Color = CLAY if _is_music_fav(song) else SOFT
					var ic = fav.get_meta("icon_control")
					if ic != null and is_instance_valid(ic):
						ic.setup("heart", fav_color, 1.7)
					fav.tooltip_text = "取消收藏" if _is_music_fav(song) else "收藏"
			if row.has_meta("play_btn"):
				var play = row.get_meta("play_btn")
				if play != null and is_instance_valid(play):
					var playing_now := now and host.music != null and bool(host.music.is_playing())
					_swap_icon(play, "pause" if playing_now else "play", CREAM)
					play.disabled = not bool(song.get("playable", true))
					play.tooltip_text = "暂停" if playing_now else "播放"
			var st := _music_row_state(song)
			_set_music_row_visual(row, str(st[0]), str(st[1]))


func _load_music_favs() -> void:
	music_favs.clear()
	if not FileAccess.file_exists("user://data/music_fav.json"):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://data/music_fav.json"))
	if j is Dictionary:
		music_favs = j


func _music_row_style(bg: Color) -> StyleBoxFlat:
	# 行内边距固定；样式缓存在字典里，14 个虚拟行复用同一份 StyleBox，不重复分配。
	var key := bg.to_html()
	if _music_row_style_cache.has(key):
		return _music_row_style_cache[key]
	var sb := _style(bg, 9, LINE, 1, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_music_row_style_cache[key] = sb
	return sb


func _music_cover_style(bg: Color) -> StyleBoxFlat:
	var key := bg.to_html()
	if _music_row_style_cache.has("cover|" + key):
		return _music_row_style_cache["cover|" + key]
	var sb := _style(bg, 9, LINE, 1, 0)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	_music_row_style_cache["cover|" + key] = sb
	return sb


func _music_result_row_new(slot: int) -> PanelContainer:
	# 列表虚拟化行：只建 18 个固定行，滚动时复用；行上只有一个明确的播放按钮。
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _music_row_style(CARD))
	row.custom_minimum_size = Vector2(0, MUSIC_ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.set_meta("slot", slot)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	var cover := _paper_panel(CLAY, 9, 0)
	cover.custom_minimum_size = Vector2(44, 44)
	cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_theme_stylebox_override("panel", _music_cover_style(CLAY))
	h.add_child(cover)
	var glyph := _label("♪", 16, CREAM, true)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(glyph)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(copy)
	var title := _label("", 14, INK, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(title)
	var meta := _label("", 11, MUTED)
	meta.clip_text = true
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(meta)
	var play := _icon_btn("play", 36, ACCENT, CREAM, 999)
	play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	play.tooltip_text = "播放"
	play.pressed.connect(func(): _play_song_data(row.get_meta("song_data", {})))
	h.add_child(play)
	row.set_meta("cover", cover)
	row.set_meta("glyph", glyph)
	row.set_meta("title_label", title)
	row.set_meta("meta_label", meta)
	row.set_meta("play_btn", play)
	return row


func _music_fill_result_row(row: PanelContainer, song: Dictionary, idx: int) -> void:
	row.visible = true
	row.set_meta("song_data", song.duplicate(true))
	row.set_meta("song_index", idx)
	var now := _music_row_is_current(song)
	row.add_theme_stylebox_override("panel", _music_row_style(CARD_ALT if now else CARD))
	var official := bool(song.get("official", false))
	var cover = row.get_meta("cover")
	if cover != null:
		cover.add_theme_stylebox_override("panel", _music_cover_style(SAGE if official else _music_src_color(str(song.get("src", "kuwo")))))
	var glyph = row.get_meta("glyph")
	if glyph != null:
		glyph.text = "原" if official else "♪"
	var title = row.get_meta("title_label")
	if title != null:
		title.text = _music_display_name(song)
		title.add_theme_color_override("font_color", SAGE_DEEP if official else INK)
	var dur := float(song.get("dur", 0.0))
	var meta_text := "%s · %s · %s" % [
		str(song.get("artist", "")) if str(song.get("artist", "")) != "" else "未知歌手",
		_fmt_time(dur) if dur > 0.0 else "—",
		_music_badge(song)
	]
	var meta = row.get_meta("meta_label")
	if meta != null:
		meta.text = meta_text
	var play = row.get_meta("play_btn")
	if play != null:
		var playing := now and host.music != null and bool(host.music.is_playing())
		_swap_icon(play, "pause" if playing else "play", CREAM)
		play.disabled = not bool(song.get("playable", true))
		play.tooltip_text = "暂停" if playing else "播放"


func _music_virtual_update(force := false) -> void:
	if music_results_scroll == null or music_results == null or music_result_pool.is_empty():
		return
	var show_n := mini(_music_results_data.size(), _music_results_limit)
	if show_n <= 0:
		_music_virtual_first = -1
		_music_virtual_count = 0
		for row in music_result_pool:
			row.visible = false
		if music_results_top_pad:
			music_results_top_pad.custom_minimum_size = Vector2(0, 0)
		if music_results_bottom_pad:
			music_results_bottom_pad.custom_minimum_size = Vector2(0, 0)
		if music_results_empty:
			music_results_empty.visible = true
			music_results_empty.text = "没有找到可播的版本，换个关键词试试。"
		_music_update_footer()
		return
	if music_results_empty:
		music_results_empty.visible = false
	var view_h: float = maxf(120.0, music_results_scroll.size.y)
	var page_rows := maxi(3, int(floor(view_h / float(MUSIC_ROW_H))) - 1)
	page_rows = mini(page_rows, 6)
	var first := int(floor(maxf(0.0, float(music_results_scroll.scroll_vertical)) / float(MUSIC_ROW_H * page_rows))) * page_rows
	if first + MUSIC_POOL_ROWS > show_n:
		first = maxi(0, show_n - MUSIC_POOL_ROWS)
	first = clampi(first, 0, maxi(0, show_n - 1))
	var vis := mini(MUSIC_POOL_ROWS, show_n - first)
	if not force and first == _music_virtual_first and vis == _music_virtual_count:
		pass
	else:
		_music_virtual_first = first
		_music_virtual_count = vis
		for i in music_result_pool.size():
			var row: PanelContainer = music_result_pool[i]
			if i < vis:
				_music_fill_result_row(row, _music_results_data[first + i], first + i)
			else:
				row.visible = false
	if music_results_top_pad:
		music_results_top_pad.custom_minimum_size = Vector2(0, first * MUSIC_ROW_H)
	if music_results_bottom_pad:
		music_results_bottom_pad.custom_minimum_size = Vector2(0, maxi(0, show_n - first - vis) * MUSIC_ROW_H)
	_music_update_footer()


func _music_row(song: Dictionary, index: int, list: Array, mode := "results") -> PanelContainer:
	var src := str(song.get("src", "kuwo"))
	var now := _music_row_is_current(song)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _music_row_style(CARD_ALT if now else CARD))
	row.custom_minimum_size = Vector2(0, 58)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	row.add_child(h)
	if mode == "queue":
		h.add_child(_label(str(index + 1), 8, SOFT))
	var bookmark := ColorRect.new()
	bookmark.color = ACCENT
	bookmark.custom_minimum_size = Vector2(3, 34)
	bookmark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bookmark.visible = now
	h.add_child(bookmark)
	var cover := _paper_panel(_music_src_color(src), 8, 0)
	cover.custom_minimum_size = Vector2(40, 40)
	cover.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var cover_sb: StyleBoxFlat = _style(_music_src_color(src), 8, LINE, 1, 0).duplicate()
	cover_sb.content_margin_left = 0
	cover_sb.content_margin_right = 0
	cover_sb.content_margin_top = 0
	cover_sb.content_margin_bottom = 0
	cover.add_theme_stylebox_override("panel", cover_sb)
	var glyph := _label("♪" if mode != "local" else "♫", 16, CREAM, true)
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
	copy.custom_minimum_size = Vector2(0, 46)
	var empty_sb := StyleBoxEmpty.new()
	copy.add_theme_stylebox_override("normal", empty_sb)
	copy.add_theme_stylebox_override("hover", empty_sb)
	copy.add_theme_stylebox_override("pressed", empty_sb)
	copy.pressed.connect(func(): _play_song_data(song))
	copy.button_down.connect(_music_row_press.bind(row, true))
	copy.button_up.connect(_music_row_press.bind(row, false))
	var copy_v := VBoxContainer.new()
	copy_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	copy_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_theme_constant_override("separation", 0)
	copy.add_child(copy_v)
	var title := _label(_music_display_name(song), 12, INK, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_child(title)
	var dur := float(song.get("dur", 0.0))
	var meta_text := "%s · %s · %s" % [
		str(song.get("artist", "")) if str(song.get("artist", "")) != "" else "未知歌手",
		_fmt_time(dur) if dur > 0.0 else "—",
		_music_badge(song)
	]
	var meta := _label(meta_text, 10, MUTED)
	meta.clip_text = true
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy_v.add_child(meta)
	var dl_pct := float(music_downloads.get(_music_dl_key(song), -1.0))
	var progress := ProgressBar.new()
	progress.min_value = 0.0
	progress.max_value = 100.0
	progress.value = maxf(0.0, dl_pct)
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(0, 3)
	progress.visible = dl_pct >= 0.0 and dl_pct < 100.0
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_theme_stylebox_override("background", _style(PAPER_DEEP, 0, LINE, 0, 0))
	progress.add_theme_stylebox_override("fill", _style(CLAY, 0, Color(0, 0, 0, 0), 0, 0))
	copy_v.add_child(progress)
	h.add_child(copy)
	var state := _label("", 9, MUTED, true)
	state.custom_minimum_size = Vector2(38, 0)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.visible = false
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(state)
	var fav_color: Color = CLAY if _is_music_fav(song) else SOFT
	var fav := _icon_btn("heart", 24, Color(0, 0, 0, 0), fav_color, 999)
	fav.pressed.connect(func(): _toggle_music_fav(song))
	h.add_child(fav)
	if mode == "local":
		var del := _icon_btn("close", 24, Color(0, 0, 0, 0), MUTED, 999)
		del.pressed.connect(func():
			host.music.delete_local(song)
			show_toast("已从本地曲库删除")
			_refresh_music_local()
		)
		h.add_child(del)
	elif mode == "queue":
		var rm := _icon_btn("close", 24, Color(0, 0, 0, 0), MUTED, 999)
		rm.pressed.connect(func():
			host.music.remove_from_queue(index)
			_refresh_music_queue()
		)
		h.add_child(rm)
	else:
		var dl := _icon_btn("download", 24, Color(0, 0, 0, 0), MUTED, 999)
		dl.visible = bool(song.get("playable", true))
		dl.pressed.connect(func(): _enqueue_music_download(song))
		h.add_child(dl)
		row.set_meta("download_btn", dl)
	_music_dl_rows[_music_dl_key(song)] = progress
	row.set_meta("song_data", song.duplicate(true))
	row.set_meta("bookmark", bookmark)
	row.set_meta("fav_btn", fav)
	row.set_meta("state_label", state)
	row.set_meta("state_spinner", null)
	var st := _music_row_state(song)
	if st[1] != "":
		_set_music_row_visual(row, str(st[0]), str(st[1]))
	# 封面不再响应点击：列表滑动时手指落在封面上不会误触播放，
	# 想播放只能点行内明确的按钮或整行（队列/本地曲库保留整行点击）。
	return row


func _music_row_press(row: Control, down: bool) -> void:
	if row == null or not is_instance_valid(row):
		return
	if row.get_meta("press_tween", null) != null:
		var old = row.get_meta("press_tween")
		if is_instance_valid(old):
			old.kill()
	var tw := create_tween()
	row.set_meta("press_tween", tw)
	row.pivot_offset = row.size * 0.5
	# 按下时整行换成深一度纸色，不只靠 0.97 缩放；手指一碰就能看见反馈。
	if down:
		row.add_theme_stylebox_override("panel", _music_row_style(PAPER_DEEP))
	else:
		var song: Dictionary = row.get_meta("song_data", {})
		var on := (not song.is_empty()) and _music_row_is_current(song)
		row.add_theme_stylebox_override("panel", _music_row_style(CARD_ALT if on else CARD))
	tw.tween_property(row, "scale", Vector2(0.975, 0.975) if down else Vector2(1.0, 1.0), 0.07 if down else 0.12).set_trans(Tween.TRANS_SINE)


func _music_row_is_current(song: Dictionary) -> bool:
	# 同名不同版本（KTV/伴奏/现场）不能整片都标“播放中”，优先用 rid 判断。
	var cur_id := str(host.music.cur_rid) if host.music != null else ""
	var rid := str(song.get("rid", ""))
	if cur_id != "" and rid != "":
		return rid == cur_id
	if str(song.get("name", "")) != music_anim_name:
		return false
	var src := str(song.get("src", ""))
	if src == "bili" and str(song.get("play_rid", "")) != "":
		return str(song.get("play_src", "kuwo")) == music_anim_src
	return music_anim_src == "" or src == music_anim_src


func _music_row_state(song: Dictionary) -> Array:
	var key := _music_key(song)
	if _music_failed_keys.has(key):
		return ["failed", "重试"]
	if _music_preparing_key == key:
		return ["preparing", "准备中"]
	if _music_row_is_current(song):
		var playing: bool = host.music != null and bool(host.music.is_playing())
		return ["playing" if playing else "paused", "播放中" if playing else "已暂停"]
	var pct := float(music_downloads.get(_music_dl_key(song), -1.0))
	if pct >= 100.0:
		return ["done", "已下载"]
	if pct >= 0.0:
		return ["downloading", "%d%%" % int(pct)]
	return ["", ""]


func _music_dl_key(song: Dictionary) -> String:
	if str(song.get("src", "")) == "bili" and str(song.get("play_rid", "")) != "":
		return str(song.get("play_src", "kuwo")) + "|" + str(song.get("play_rid", ""))
	return str(song.get("src", "kuwo")) + "|" + str(song.get("rid", ""))


func _play_song_data(s: Dictionary) -> void:
	if host.music == null:
		return
	if not bool(s.get("playable", true)):
		if str(s.get("src", "")) == "bili":
			_play_bili_fallback(s)
		else:
			show_toast("这首还没匹配到可播版本")
			music_status.text = "匹配失败 · 稍后重试或换一首"
		return
	# 行对象直接绑定歌曲，后台追加或重排时不会点错歌。
	var target: Dictionary = s.duplicate(true)
	# 播放器只显示干净歌名：B 站原始标题里的【】前缀常带字体缺字，
	# 酷我匹配到的同名条目也可能是歌词式长标题。
	target["name"] = _music_display_name(s)
	if str(s.get("match_artist", "")) != "":
		target["artist"] = str(s.get("match_artist", ""))
	var src := str(s.get("src", "kuwo"))
	if src == "bili" and str(s.get("play_rid", "")) != "":
		target["src"] = str(s.get("play_src", "kuwo"))
		target["rid"] = str(s.get("play_rid", ""))
	_music_preparing_key = _music_key(s)
	_music_failed_keys.erase(_music_preparing_key)
	_refresh_music_row_state()
	host.music.play_from([target], 0)
	music_status.text = "正在准备：%s · %s…" % [str(target["name"]), _music_badge(s)]


## B 站行默认只有视频没有音频直链（Android 无 ffmpeg）。点按时现搜一次同名的
## 酷我可播版本，匹配上就把这首补成可播，再正常播放；匹配不上才提示。
func _play_bili_fallback(s: Dictionary) -> void:
	if host.music == null:
		return
	var title := _music_bili_song_title(str(s.get("name", "")))
	_music_preparing_key = _music_key(s)
	_refresh_music_row_state()
	if music_status:
		music_status.text = "正在给「%s」找可播源…" % title
	var arr: Array = await host.music.search(title, 12, 0)
	var idx := _music_find_kuwo_match(s, arr, {})
	if idx < 0:
		_music_preparing_key = ""
		_music_failed_keys[_music_key(s)] = true
		_refresh_music_row_state()
		show_toast("B 站这条只有视频，没找到可播音频")
		if music_status:
			music_status.text = "这条暂不可播 · 换一首试试"
		return
	var k: Dictionary = arr[idx]
	s["play_src"] = "kuwo"
	s["play_rid"] = str(k.get("rid", ""))
	s["match_name"] = str(k.get("name", ""))
	s["match_artist"] = str(k.get("artist", ""))
	s["playable"] = true
	# 数据表里的同一条也补上，列表重建后不会又变回不可播
	for item in _music_results_data:
		if item is Dictionary and _music_key(item) == _music_key(s):
			item["play_src"] = "kuwo"
			item["play_rid"] = str(k.get("rid", ""))
			item["match_name"] = str(k.get("name", ""))
			item["match_artist"] = str(k.get("artist", ""))
			item["playable"] = true
			break
	_refresh_music_results()
	_play_song_data(s)


func _play_list_index(list: Array, index: int) -> void:
	if host.music == null or index < 0 or index >= list.size():
		return
	var s: Dictionary = list[index]
	if not bool(s.get("playable", true)):
		show_toast("这首还没匹配到可播版本")
		music_status.text = "匹配失败 · 稍后重试或换一首"
		return
	var target: Dictionary = s.duplicate(true)
	var src := str(s.get("src", "kuwo"))
	if src == "bili" and str(s.get("play_rid", "")) != "":
		target["src"] = str(s.get("play_src", "kuwo"))
		target["rid"] = str(s.get("play_rid", ""))
	_music_preparing_key = _music_key(s)
	_music_failed_keys.erase(_music_preparing_key)
	_refresh_music_row_state()
	host.music.play_from([target], 0)
	music_status.text = "正在准备：%s · %s…" % [str(s.get("name", "")), _music_badge(s)]


func _reset_music_results(data: Array) -> void:
	_music_results_data = data
	_music_seen_keys.clear()
	for s in data:
		if s is Dictionary:
			_music_seen_keys[_music_key(s)] = true
	_music_results_limit = 100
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
	# 虚拟列表：数据换了只重排可视窗口，不再清空/重建整张表。
	_music_build_gen += 1
	_music_build_queue.clear()
	_music_build_cursor = 0
	_music_dl_rows.clear()
	_music_virtual_first = -1
	if music_results_head:
		var show_n := mini(_music_results_data.size(), _music_results_limit)
		if _music_results_data.is_empty():
			music_results_head.text = "原唱优先 · 搜一首开始"
		else:
			music_results_head.text = "原唱优先 · 显示 %d/%d 首" % [show_n, _music_results_data.size()]
	if music_results_scroll:
		music_results_scroll.scroll_vertical = 0
	_music_virtual_update(true)
	_music_update_footer()


func _music_update_footer() -> void:
	if music_results == null:
		return
	if music_footer_btn == null or not is_instance_valid(music_footer_btn):
		var foot := Button.new()
		foot.focus_mode = Control.FOCUS_NONE
		foot.custom_minimum_size = Vector2(0, 40)
		foot.add_theme_font_override("font", font)
		foot.add_theme_font_size_override("font_size", 11)
		foot.add_theme_color_override("font_color", MUTED)
		foot.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		foot.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		foot.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		foot.pressed.connect(func():
			var more := _music_results_data.size() - _music_results_limit
			if more <= 0:
				return
			_music_results_limit += 18
			_music_virtual_first = -1
			_music_virtual_update(true)
			_music_update_footer()
		)
		music_results.add_child(foot)
		music_footer_btn = foot
	var left := maxi(0, _music_results_data.size() - _music_results_limit)
	music_footer_btn.visible = left > 0
	music_footer_btn.text = "展开更多 · 还有 %d 首" % left if left > 0 else "已经到底 · %d 首" % _music_results_data.size()


func _music_add_footer() -> void:
	_music_update_footer()


func _music_build_step(gen: int) -> void:
	if gen != _music_build_gen:
		return
	_music_virtual_update(true)
	_music_update_footer()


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


func _enqueue_music_download(song: Dictionary) -> void:
	var key := _music_dl_key(song)
	if music_downloads.has(key):
		show_toast("这首已经在下载或已下载")
		return
	for q in _music_dl_queue:
		if q is Dictionary and _music_dl_key(q) == key:
			show_toast("这首已在下载队列")
			return
	_music_dl_queue.append(song.duplicate(true))
	music_status.text = "已加入下载队列 · 最多同时下 2 首"
	_run_music_downloads()


func _run_music_downloads() -> void:
	while _music_dl_active < 2 and not _music_dl_queue.is_empty():
		var s: Dictionary = _music_dl_queue.pop_front()
		_music_dl_active += 1
		_music_download_worker(s)


func _music_download_worker(song: Dictionary) -> void:
	await _download_song(song)
	_music_dl_active = maxi(0, _music_dl_active - 1)
	_run_music_downloads()


func _download_song(song: Dictionary) -> void:
	var target: Dictionary = song.duplicate(true)
	if str(song.get("src", "")) == "bili" and str(song.get("play_rid", "")) != "":
		target["src"] = str(song.get("play_src", "kuwo"))
		target["rid"] = str(song.get("play_rid", ""))
	var dl_key := _music_dl_key(song)
	music_downloads[dl_key] = 0.0
	_set_music_download_row(dl_key, 0.0)
	_refresh_music_row_state()
	music_status.text = "正在下载：%s" % str(song.get("name", ""))
	var p: String = await host.music.download_song(target, host.music.download_dir())
	if p != "":
		music_downloads[dl_key] = 100.0
		_set_music_download_row(dl_key, 100.0)
		music_status.text = "已存到本地曲库"
		_refresh_music_local()
	else:
		music_downloads.erase(dl_key)
		_set_music_download_row(dl_key, -1.0)
		music_status.text = "下载失败，换一首试试"
	_refresh_music_row_state()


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
	if music_volume and not is_equal_approx(music_volume.value, host.music.volume):
		music_volume.set_value_no_signal(host.music.volume)
	# 播放器实际起播后 state_changed 可能早于曲目就绪，这里兜底纠正“正在准备”。
	if music_status and host.music.cur_title != "":
		var playing: bool = host.music.is_playing()
		if playing and music_status.text.begins_with("正在准备"):
			music_status.text = "正在放：%s · %s" % [_music_html_clean(host.music.cur_title), _music_src_name(host.music.cur_src, host.music.cur)]
		elif not playing and music_status.text.begins_with("正在放："):
			music_status.text = music_status.text.replace("正在放：", "已暂停：")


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
	b.add_theme_stylebox_override("normal", _style(CARD_ALT, 6, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _style(CARD_ALT, 6, LINE, 1, 1))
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
				b.add_theme_stylebox_override("normal", _style(TAPE if on else CARD_ALT, 6, ACCENT if on else LINE, 1, 0))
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
	b.custom_minimum_size = Vector2(0, 118)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("product_id", str(p["id"]))
	var tint := Color(str(p.get("tint", "#8A7F6E")))
	var paper_bg := CARD.lerp(tint, 0.06)
	b.add_theme_stylebox_override("normal", _shop_card_style(paper_bg, LINE, 1, 0))
	b.add_theme_stylebox_override("hover", _shop_card_style(paper_bg.lerp(CARD_ALT, 0.35), tint, 1, 2))
	b.add_theme_stylebox_override("pressed", _shop_card_style(paper_bg.darkened(0.03), LINE, 1, 1))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 7
	v.offset_right = -7
	v.offset_top = 6
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_path := str(p.get("icon", ""))
	if icon_path != "" and ResourceLoader.exists(icon_path):
		# 用固定高度的 Control 包住 TextureRect：TextureRect 的原图宽度
		# 会把 GridContainer 的最小宽度撑大，导致两列卡右侧被裁掉。
		var icon_box := Control.new()
		icon_box.custom_minimum_size = Vector2(0, 44)
		icon_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icon_box.clip_contents = true
		icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := _texture(icon_path, Vector2(0, 44))
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_box.add_child(icon)
		v.add_child(icon_box)
	else:
		var paper := _paper_panel(tint, 8, 0)
		paper.custom_minimum_size = Vector2(0, 44)
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var glyph := _label(str(p.get("name", "食")).substr(0, 1), 20, CREAM, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		paper.add_child(glyph)
		v.add_child(paper)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 4)
	var name_label := _label(str(p["name"]), 11, INK, true)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	name_row.add_child(_label(str(p.get("cat", "")), 8, tint, true))
	v.add_child(name_row)
	var mood: int = int(p.get("mood", 0))
	var aff: int = int(p.get("affection", 0))
	var note := _label("心情 %+d · 好感 %+d" % [mood, aff], 8, MUTED)
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(note)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 3)
	var price: int = int(shop.price_for(str(p["id"])))
	bottom.add_child(_icon("coin", 12, ACCENT, 1.4))
	bottom.add_child(_label("%d" % price, 10, ACCENT, true))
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
		_show_product_drawer(p)
	)
	return b


func _show_product_drawer(p: Dictionary) -> void:
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 500, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label(str(p.get("name", "")), 17, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 28, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	v.add_child(_label("%s · %d 牛牛币" % [str(p.get("cat", "")), shop.price_for(str(p.get("id", "")))], 10, ACCENT_DEEP, true))
	v.add_child(_label(str(p.get("effect", p.get("desc", "牛牛会喜欢的小点心。"))), 10, MUTED, false, true))
	var stats := _label("饱腹 +%d · 心情 %+d · 好感 %+d · 健康 %+d" % [
		int(p.get("satiety", 0)), int(p.get("mood", 0)), int(p.get("affection", 0)), int(p.get("health", 0))
	], 9, SOFT, false, true)
	v.add_child(stats)
	var side := str(p.get("side", ""))
	if side != "":
		v.add_child(_label("代价：" + side, 9, DANGER, false, true))
	var can: Dictionary = shop.can_buy(str(p.get("id", "")))
	if not bool(can.get("ok", false)):
		v.add_child(_label(str(can.get("reason", "现在不能投喂")), 9, DANGER, false, true))
	var feed := _text_button("投喂 ×1", true, 48)
	feed.disabled = not bool(can.get("ok", false))
	feed.pressed.connect(func():
		shade.queue_free()
		shop_selected = str(p.get("id", ""))
		_shop_feed()
	)
	v.add_child(feed)
	var footer := _text_button("先放回去", false, 36)
	footer.pressed.connect(func(): shade.queue_free())
	v.add_child(footer)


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
				var pid := str(c.get_meta("product_id"))
				var sel := pid == id
				var pp: Dictionary = shop.product(pid)
				var tint := Color(str(pp.get("tint", "#8A7F6E")))
				var bg := CARD.lerp(tint, 0.06)
				c.add_theme_stylebox_override("normal", _shop_card_style(bg, ACCENT if sel else LINE, 2 if sel else 1, 2 if sel else 0))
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


func _show_shop_drawer(id: String) -> void:
	open_page("shop")
	var pid := id
	if shop.product(pid).is_empty():
		var all: Array = shop.products()
		if not all.is_empty():
			pid = str(all[0].get("id", ""))
	_shop_select(pid)


func _show_feed_drawer() -> void:
	if shop == null:
		return
	var shade := _modal_shade()
	var panel := _modal_panel(shade, 500, 520)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(_label("喂牛牛", 16, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(_label("今日还剩 %d 次" % shop.remaining_today(), 9, MUTED))
	var close := _icon_btn("close", 28, CARD_ALT, MUTED)
	close.pressed.connect(func(): shade.queue_free())
	head.add_child(close)
	v.add_child(head)
	v.add_child(_label("选一样小点心，投喂会消耗牛牛币。", 9, MUTED, false, true))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_thin_scroll(scroll)
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for p in shop.products():
		if not (p is Dictionary):
			continue
		var pid := str(p.get("id", ""))
		var row := _paper_panel(CARD, 8, 0)
		row.custom_minimum_size = Vector2(0, 46)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		row.add_child(h)
		h.add_child(_label(str(p.get("name", "")), 11, INK, true))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(spacer)
		h.add_child(_label("%d 币 · 饱 +%d" % [shop.price_for(pid), int(p.get("satiety", 0))], 9, MUTED))
		var pick := _text_button("喂", true, 34)
		var can: Dictionary = shop.can_buy(pid)
		pick.disabled = not bool(can.get("ok", false))
		pick.pressed.connect(_feed_from_drawer.bind(shade, pid))
		h.add_child(pick)
		list.add_child(row)


func _feed_from_drawer(shade: Control, pid: String) -> void:
	if shade != null and is_instance_valid(shade):
		shade.queue_free()
	shop_selected = pid
	_shop_feed()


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
	if full:
		diary_page_list.add_child(_diary_cover(entries.size()))
	if entries.is_empty():
		var empty := _paper_panel(CARD, 16, 0)
		diary_page_list.add_child(empty)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 8)
		empty.add_child(ev)
		var pencil := _label("✎", 42, MUTED, true)
		pencil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(pencil)
		ev.add_child(_label("第一页还空着", 15, INK, true))
		var hint := _label("你可以写一句心里话，或让牛牛写一篇。", 10, MUTED, false, true)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ev.add_child(hint)
		var write := _text_button("现在写一篇", true, 42)
		write.pressed.connect(_write_diary_now)
		ev.add_child(write)
		diary_page_status.text = "空白纸页 · 本地保存"
		return
	# 每天只留一篇长日记；「心里话」不按天合并。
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
		# 信纸本体；折角只留在封面和第一篇，避免整页都是三角。
		var card := _paper_panel(CARD, 14, 4)
		var wobble := -1.0 + fmod(float(i) * 1.7, 2.0)
		card.rotation = deg_to_rad(wobble)
		if i == 0:
			_add_fold(card)
		diary_page_list.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 7)
		var date_stamp := _paper_panel(CARD_ALT, 4, 0)
		date_stamp.custom_minimum_size = Vector2(58, 30)
		var dl := _label(_diary_date_stamp(str(e.get("date", ""))), 9, ACCENT_DEEP, true)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		date_stamp.add_child(dl)
		top.add_child(date_stamp)
		var mood_stamp := _paper_panel(PAPER_CLAY if str(e.get("source", "")) != "heart" else PAPER_SAGE, 4, 0)
		mood_stamp.custom_minimum_size = Vector2(30, 30)
		var ml := _label(_diary_mood_stamp(i, str(e.get("source", ""))), 9, CLAY if str(e.get("source", "")) != "heart" else SAGE_DEEP, true)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ml.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mood_stamp.add_child(ml)
		top.add_child(mood_stamp)
		top.add_child(_label(str(e.get("title", "牛牛的日记")), 10, SOFT, true))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(sp)
		top.add_child(_label("第 %d / %d 篇" % [i + 1, eligible.size()], 8, MUTED))
		v.add_child(top)
		var body := str(e.get("text", ""))
		var preview := body.substr(0, 210) + ("…" if body.length() > 210 else "")
		var body_label := _label(preview, 12, INK, false, true)
		body_label.add_theme_constant_override("line_spacing", 6)
		v.add_child(body_label)
		var sign_row := HBoxContainer.new()
		var sign_sp := Control.new()
		sign_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sign_row.add_child(sign_sp)
		var sign := _label("—— 牛牛 ✎", 10, SOFT, true)
		sign.rotation = deg_to_rad(-2.0)
		sign_row.add_child(sign)
		v.add_child(sign_row)
		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 6)
		var read := _text_button("翻开这页", false, 32)
		read.add_theme_font_size_override("font_size", 9)
		read.pressed.connect(func(): _open_diary_reading(e))
		foot.add_child(read)
		var sp2 := Control.new()
		sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(sp2)
		foot.add_child(_label(str(e.get("time", "")), 8, MUTED))
		v.add_child(foot)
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
	diary_page_status.text = "共 %d 篇 · 本地纸页 · 第 %d 页" % [eligible.size(), maxi(1, target)]


func _diary_mood_stamp(i: int, source: String) -> String:
	if source == "heart":
		return "心"
	return ["晴", "软", "静", "暖"][i % 4]


func _diary_cover(total: int) -> PanelContainer:
	var cover := _paper_panel(PAPER_CLAY, 14, 9)
	cover.custom_minimum_size = Vector2(0, 206)
	_add_fold(cover)
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(layer)
	var tape := _tape(88, 17, TAPE, 0.10)
	tape.position = Vector2(38, -8)
	layer.add_child(tape)
	var stamp := _paper_panel(CARD, 4, 0)
	stamp.custom_minimum_size = Vector2(74, 74)
	stamp.anchor_left = 1.0
	stamp.anchor_right = 1.0
	stamp.offset_left = -90
	stamp.offset_right = -16
	stamp.offset_top = 18
	stamp.offset_bottom = 92
	var st := _label("牛牛\n日记", 13, ACCENT_DEEP, true)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(st)
	layer.add_child(stamp)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(v)
	var month: int = int(Time.get_datetime_dict_from_system()["month"])
	v.add_child(_label("%d 月" % int(month), 12, ACCENT_DEEP, true))
	v.add_child(_label("牛牛的日记本", 25, INK, true))
	v.add_child(_label("第 %d 天 · 共 %d 篇" % [maxi(1, host.buddy_days), total], 10, MUTED))
	v.add_child(_label("给每一页留一点风，也留一点折痕。", 9, SOFT, false, true))
	return cover


func _open_diary_reading(e: Dictionary) -> void:
	if diary_page == null:
		return
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.offset_top = _safe_top() + 54
	overlay.offset_bottom = -(_safe_bottom() + NAV_H + 6)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	diary_page.add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.10, 0.07, 0.54)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	var letter := _paper_panel(CARD, 14, 10)
	letter.anchor_left = 0.04
	letter.anchor_right = 0.96
	letter.anchor_top = 0.05
	letter.anchor_bottom = 0.95
	letter.pivot_offset = Vector2(letter.size.x * 0.5, letter.size.y * 0.5)
	letter.scale = Vector2(0.04, 1.0)
	overlay.add_child(letter)
	_add_fold(letter)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(letter, "scale:x", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	letter.add_child(v)
	var head := HBoxContainer.new()
	head.add_child(_label(str(e.get("title", "牛牛的日记")), 15, INK, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := _icon_btn("close", 28, CARD_ALT, MUTED)
	close.pressed.connect(func(): overlay.queue_free())
	head.add_child(close)
	v.add_child(head)
	v.add_child(_label("%s · %s" % [_diary_date_stamp(str(e.get("date", ""))), str(e.get("time", ""))], 9, MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_thin_scroll(scroll)
	v.add_child(scroll)
	var body := _label(str(e.get("text", "")), 12, INK, false, true)
	body.add_theme_constant_override("line_spacing", 8)
	scroll.add_child(body)
	var sign := _label("—— 牛牛 ✎", 10, SOFT, true)
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(sign)


func _write_diary_now_page() -> void:
	_write_diary_now()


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
	_preview_nav_before = nav_visible
	if nav_panel:
		nav_panel.visible = false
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
		"settings":
			if settings_page == null:
				_build_settings()
			page = settings_page
		"growth":
			if growth_page == null:
				_build_growth_page()
			page = growth_page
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
	var t0 := Time.get_ticks_usec()
	var page_key := key
	var record_tab_override := ""
	if page_key == "stickers":
		page_key = "records"
		record_tab_override = "stickers"
	elif page_key == "settings":
		page_key = "settings"
		record_tab_override = ""
	var allowed := ["home", "", "chat", "records", "profile", "settings", "growth", "music", "shop", "signin", "achievements", "diary", "gallery"]
	if allowed.find(page_key) < 0:
		page_key = "home"
	if page_key == "home" or page_key == "":
		_close_chat_sticker_drawer()
		page_stack.clear()
		_go_home()
		_page_switch_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		return
	_close_chat_sticker_drawer()
	if not current_page.is_empty() and current_page == page_key:
		if record_tab_override != "":
			_switch_record_tab(record_tab_override)
		return
	if not from_back and not current_page.is_empty() and current_page != page_key:
		page_stack.append(current_page)
	_ensure_page(page_key)
	if _perf_probe:
		print("[探针] ensure %.2fms" % [float(Time.get_ticks_usec() - t0) / 1000.0])
	if not record_tab_override.is_empty():
		_switch_record_tab(record_tab_override)
	page_open = true
	current_page = page_key
	if page_key != "music":
		_music_spin(false)
	for p in _all_pages():
		if p:
			p.visible = false
	if _perf_probe:
		print("[探针] hide %.2fms" % [float(Time.get_ticks_usec() - t0) / 1000.0])
	var target: Control = null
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
			_switch_record_tab(active_record_tab)
		"profile":
			target = profile_page
			sync_from_cfg()
		"settings":
			target = settings_page
			sync_from_cfg()
			_refresh_log()
			if affection and notify_check:
				notify_check.button_pressed = affection.notify_on
			_sync_poke_freq_buttons()
		"growth":
			target = growth_page
			_refresh_growth_report()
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
			diary_page_limit = 30
			if make_diary and make_diary.has_method("invalidate"):
				make_diary.invalidate()
			_refresh_diary_page()
		"gallery":
			target = gallery_page
			gallery_show_limit = 48
			_refresh_gallery()
		_:
			target = home_page
	if target:
		target.visible = true
		_fade_in(target)
	# 二级页整页盖住 3D，隐藏模型可省掉一整套骨骼/材质 draw call。
	if host.model:
		host.model.visible = false
	_focus_camera(page_key)
	# 所有页面都保留底栏；聊天在软键盘弹出时由 _update_chat_keyboard 临时收起。
	_show_nav(true)
	_update_nav_active(_nav_key_for_page(page_key))
	if page_key != "chat":
		host.chat_open = false
		host.chat_wanted_open = false
		if chat_input:
			chat_input.release_focus()
	if page_key == "chat":
		_update_chat_keyboard(true)
	_page_switch_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if _perf_probe:
		print("[探针] end %.2fms" % [float(Time.get_ticks_usec() - t0) / 1000.0])
	if OS.has_feature("mobile"):
		print("[性能] 切页 %s %.2f ms" % [page_key, _page_switch_ms])
		_report_page_cost.call_deferred(target)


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
	for p in [home_page, chat_page, records_page, profile_page, settings_page, growth_page, music_page, shop_page, signin_page, achievements_page, diary_page, gallery_page]:
		if p:
			p.visible = false
	preview_overlay.visible = false
	preview_gallery_bar.visible = false
	preview_sticker_bar.visible = false
	_show_home(true)
	if host.model:
		host.model.visible = true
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
	var target_y := -0.16
	# 20:9 长屏按宽定相机时上下会留一大片空，适当推近让牛牛撑住画面。
	var aspect := float(root.size.y) / maxf(1.0, float(root.size.x))
	if page_key == "home" and aspect >= 1.95:
		target_size = 2.70
		target_y = -0.16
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
	if preview_overlay and preview_overlay.visible:
		return
	nav_visible = visible_now
	if nav_panel:
		nav_panel.visible = visible_now


func _update_nav_active(key: String) -> void:
	var icons := {"home": "home", "records": "record", "music": "music", "profile": "user"}
	for k in nav_items:
		var d: Dictionary = nav_items[k]
		var b: Button = d["button"]
		var ic = d["icon"]
		var l: Label = d["label"]
		var body: Control = d["body"]
		var mark: ColorRect = d["mark"]
		var on := str(k) == key
		b.add_theme_stylebox_override("normal", _nav_style(on))
		b.add_theme_stylebox_override("hover", _nav_style(on))
		b.add_theme_stylebox_override("pressed", _nav_style(on))
		ic.setup(icons[k], INK if on else MUTED, 1.9 if on else 1.5)
		l.add_theme_color_override("font_color", INK if on else MUTED)
		# 选中项上移 3px：书签从纸槽里抽出来。
		body.offset_top = 1 if on else 4
		mark.visible = on


func _on_nav_pressed(key: String) -> void:
	page_stack.clear()
	if key == "home":
		_go_home()
	else:
		open_page(key, true)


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
	# 部分机型（含模拟器硬件键盘）拿不到 IME 高度，但输入框已聚焦，
	# 这时也按“键盘弹出”处理，避免底栏压住输入条。
	var keyboard_up := kb > 0.0 or _chat_input_focus
	var nav_off: float = 0.0 if keyboard_up else NAV_H
	chat_composer.offset_top = -composer_h - kb - nav_off
	chat_composer.offset_bottom = -(_safe_bottom() + nav_off + 6.0) - kb
	chat_scroll.offset_bottom = -(_safe_bottom() + nav_off + 82.0) - kb - (40.0 if pic_active else 0.0)
	# 键盘弹出时收起底栏，给输入条让出完整高度；关键盘立即恢复。
	_show_nav(not keyboard_up)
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


class MusicGrooves extends Control:
	## 纸唱片纹路：只画同心圆和外圈，播放时由 UI 旋转这一层，封面保持不动。
	var ink := Color(0.18, 0.15, 0.11, 0.12)
	var rim := Color(0.78, 0.71, 0.60, 0.9)
	var face := Color(0.91, 0.87, 0.79)

	func _ready() -> void:
		resized.connect(queue_redraw)
		queue_redraw()

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		if r < 8.0:
			return
		var c := size * 0.5
		draw_circle(c, r, face)
		for i in range(1, 9):
			draw_arc(c, r * float(i) / 9.0, 0.0, TAU, 40, ink, 1.0, true)
		draw_arc(c, r - 1.0, 0.0, TAU, 56, rim, 1.0, true)
