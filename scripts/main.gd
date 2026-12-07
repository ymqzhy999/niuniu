extends Node3D

const NiuMusicPanel = preload("res://scripts/ui/music_panel.gd")
const NiuChatSkin = preload("res://scripts/ui/chat_skin.gd")
const NiuSettingsUi = preload("res://scripts/ui/settings_ui.gd")
const NiuMeshyUi = preload("res://scripts/ui/meshy_ui.gd")
const NiuLyricUi = preload("res://scripts/ui/lyric_ui.gd")
const NiuChatUi = preload("res://scripts/ui/chat_ui.gd")
const NiuDebugRun = preload("res://scripts/debug/debug_run.gd")
const NiuUiStyle = preload("res://scripts/ui/ui_style.gd")
const NiuHandlers = preload("res://scripts/ui/handlers.gd")
const NiuToolDispatcher = preload("res://scripts/ai/tool_dispatcher.gd")
const NiuMcpLogic = preload("res://scripts/ai/mcp_logic.gd")
const NiuChatLogic = preload("res://scripts/ui/chat_logic.gd")
const NiuMusicLogic = preload("res://scripts/audio/music_logic.gd")
const NiuAiLogic = preload("res://scripts/ai/ai_logic.gd")
const NiuAnimLogic = preload("res://scripts/model/anim_logic.gd")
const NiuBehavior = preload("res://scripts/behavior/behavior.gd")
const NiuAppMisc = preload("res://scripts/core/app_misc.gd")
const NiuLifecycle = preload("res://scripts/core/lifecycle.gd")
const NiuChatHistory = preload("res://scripts/ui/chat_history.gd")
const NiuResources = preload("res://scripts/utils/resource_loader.gd")
const NiuMath = preload("res://scripts/utils/math_utils.gd")
const NiuModelController = preload("res://scripts/model/model_controller.gd")
const NiuModelAnimation = preload("res://scripts/model/model_animation.gd")
const NiuModelExpression = preload("res://scripts/model/model_expression.gd")
const NiuCamera = preload("res://scripts/render/camera_controller.gd")
const NiuLighting = preload("res://scripts/render/lighting_controller.gd")
const NiuFurTexture = preload("res://scripts/render/fur_texture.gd")
const NiuScreenshot = preload("res://scripts/render/screenshot.gd")
const NiuWindowController = preload("res://scripts/window/window_controller.gd")
const NiuWindowEffects = preload("res://scripts/window/window_effects.gd")
const NiuWindowGuard = preload("res://scripts/window/window_guard.gd")
const NiuUI = preload("res://scripts/ui/ui_controller.gd")
const NiuSettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const NiuPetMenu = preload("res://scripts/ui/pet_menu.gd")
const NiuStateMachine = preload("res://scripts/core/pet_state_machine.gd")

## ─────────────────────────────────────────────────────────────
##  牛牛桌宠 · 主控
##  模型是静态网格（没有骨骼），"会动"靠程序化动画：
##  呼吸 / 走路颠簸 / 挤压拉伸(squash&stretch) / 转身 / 弹跳 / 落地回弹。
##  走动时移动的是"窗口"，所以它能走遍整个桌面。
## ─────────────────────────────────────────────────────────────

@onready var rig: Node3D = $Rig
@onready var model: Node3D = $Rig/model
@onready var cam: Camera3D = $Camera3D
var skel: Skeleton3D
var bone_leg_l := -1
var bone_leg_r := -1
var bone_ear_l := -1
var bone_ear_r := -1
var bone_neck := -1          # 唱歌时用来摇头晃脑
var bob_on := false
var bob_mod = null           # SkeletonModifier3D：动画之后再叠加摇头
var ear_mod = null           # SkeletonModifier3D：动画之后锁耳朵
@onready var sun: DirectionalLight3D = $Sun
@onready var fill_l: OmniLight3D = $FillL
@onready var fill_r: OmniLight3D = $FillR
@onready var world: WorldEnvironment = $World
@onready var ui: CanvasLayer = $UI

@export_group("窗口")
@export var base_size := Vector2i(400, 460)
@export var zoom_steps := [0.7, 0.85, 1.0, 1.2, 1.4]
@export var zoom_default := 1.0

@export_group("动作")
@export var breathe_speed := 2.1
@export var breathe_amp := 0.013
@export var walk_speed := 165.0
@export var idle_wait := Vector2(5.0, 12.0)
@export var sleep_after := 90.0

@export_group("互动")
@export var hover_scale := 1.05

## 手机端标记：Android/iOS 或桌面调试参数 --mobile-preview。
var mobile_mode := false
var mobile_ui: CanvasLayer
var app_active := true          # Android 前后台状态；后台时不再跑模型动画

enum S { IDLE, WALK, DRAG, FALL, SLEEP, HAPPY }
var _state_machine = NiuStateMachine.new()
var state: int:
	get:
		return _state_machine.current_state
	set(value):
		var old_state: int = int(_state_machine.current_state)
		if not _state_machine.change_state(value):
			return
		pt_dirty = true
		EventBus.pet_state_changed.emit(old_state, value)

var body_aabb := AABB()
var t := 0.0
var idle_clock := 0.0
var next_action := 6.0
var walk_dir := 1
var walk_left := 0.0
var walk_cd := 0.0             # 走完一段后的休息时间，避免刚停下又立刻追鼠标
var feet_px := 26.0

var act_pos := Vector3.ZERO
var act_rot := Vector3.ZERO
var act_squash := 1.0
var act_scale := 1.0

var turn := 0.0
var turn_target := 0.0
var lean := 0.0
var sway := 0.0

var hover := false
var press_pending := false
var press_double := false
var press_pos := Vector2.ZERO
var press_time := 0.0
var drag_offset := Vector2i.ZERO
var drag_prev := 0
var drag_vel := 0.0
var fall_v := 0.0
const BOTTOM_GAP := 110   # 牛牛脚底离屏幕底留多高
var passthrough := true
var on_top := true
var zoom := 1.0

var menu: PanelContainer
var menu_open := false
var booted := false            # _ready 全部走完才置 true，_process 之前一直跳过
var bubble: PanelContainer
var bubble_label: Label
var bubble_tween: Tween
var ui_font: SystemFont
var shadow: Sprite3D
var anim: AnimationPlayer
var clip := ""
var talk_until := 0.0
var frozen := false
var oneshot_until := 0.0
var no_shadow := false
var no_normal := false
var flat_mat := false
var unlit := false
var lit_override := Vector4(-1, -1, -1, -1)
var no_mip := false
var send_text := ""
var pt_timer := 0.0
var pt_last := Rect2()
var pt_dirty := true
var pt_last_win := Vector2i(2147483647, 2147483647)
var pt_state := -1

# ── 对话（DeepSeek 文本优先，Agnes 负责生图）──
var http: HTTPRequest
var chat_panel: PanelContainer
var chat_log: RichTextLabel
var chat_input: LineEdit
var chat_send: Button
var chat_status: Label
var chat_open := false
var chat_wanted_open := false
var chat_busy := false       # 只有文本聊天请求占线；生图/表情包不再堵聊天
var chat_mode := "work"     # 已合并为统一模式：聊天和干活共用一套提示词、一套上下文
var msgs: Array = []          # OpenAI 格式的上下文（当前模式）
## DeepSeek 备用 Key / 模型（旧配置继续保留，不要覆盖）
var api_key := ""
var api_model := "deepseek-flash"
## Agnes 网关：文本默认 agnes-3.0-flash，生图默认 agnes-image-2.5-flash
var agnes_base := "https://apihub.agnes-ai.cn/v1"
var agnes_key := ""
var agnes_text_model := "agnes-3.0-flash"
var agnes_image_model := "agnes-image-2.5-flash"
var chat_using_fallback := false
var chat_retry_stage := 0
var chat_format_retry := 0
var agent_steps := 0
var chat_req_body: Dictionary = {}
var chat_req_has_pic := false
var chat_req_auto_shot := false
## 本地 MCP 桥（Windows-MCP + Pond + 原生 web_read）
const MCP_DEFAULT_PORT := 19817
var mcp_port := 19817
var mcp_on := true
var mcp_windows_on := true
var mcp_pond_on := true
var mcp_web_read_on := true
var mcp_auto_consent := true
var mcp_action_interval := 10.0
var mcp_status_lab: Label
var mcp_win_lab: Label
var mcp_pond_lab: Label
var mcp_web_lab: Label
var mcp_port_edit: LineEdit
var mcp_interval_edit: LineEdit
var model_log_lab: RichTextLabel
var set_scroll: ScrollContainer
func _mcp_url()-> String: return "http://127.0.0.1:" + str(mcp_port)

var mcp_http: HTTPRequest
var mcp_probe_http: HTTPRequest
var mcp_tools_http: HTTPRequest
var mcp_tools_prompt := ""
var mcp_tools_fetched := false
var last_browser_hwnd := 0
var mcp_ready := false          # 桥本身可用（原生/兜底工具就能跑）
var mcp_win_ready := false      # Windows-MCP 子服务就绪
var mcp_pond_ready := false     # Pond 子服务就绪
var mcp_bridge_seen := false    # 避免健康轮询重复写“桥已就绪”日志
var mcp_busy := false
var mcp_bridge_launched := false
var mcp_bridge_pid := -1
var mcp_probe_tries := 0
var mcp_pending: Dictionary = {}
var mcp_req_server := ""
var mcp_req_tool := ""
var mcp_req_image := ""
var mcp_req_sig := ""
var last_tool_sig := ""
var last_tool_ok := false
var mcp_last_status := "未启动"
## 生图任务
var gen_busy := false
var gen_http: HTTPRequest
var gen_dl: HTTPRequest
var gen_prompt := ""
var gen_path := ""
var gen_thumb_path := ""
var gen_is_sticker := false
var gen_auto_sticker := false
## 聊天用独立的大窗口（原生窗口，浮在屏幕中间），不再挤在 400×460 里
var chat_win: Window
var chat_win_placed := false
## 待发送的图片：压过尺寸的 base64，随消息一起进 content 数组
var chat_pic_b64 := ""
var chat_pic_mime := "image/jpeg"
var chat_pic_path := ""
var chat_pic_kind := "image"
var chat_pic_tex: TextureRect
var chat_pic_row: HBoxContainer
var chat_pic_label: Label
var chat_file_dlg: FileDialog
## 新版聊天界面（奶油/草莓/深夜三套皮肤 + 气泡列表 + 历史抽屉 + 记忆）
var chat_root: PanelContainer
var chat_header: PanelContainer
var chat_box: VBoxContainer
var chat_scroll: ScrollContainer
var chat_name_lab: Label
var chat_sub_lab: Label
var chat_skin_btn: Button
var chat_min_btn: Button
var chat_mode_btn: Button
var chat_mini_win: Window
var chat_restore_btn: Button
var diary_win: Window
var chat_msgs_cache: Dictionary = {}
var chat_hist_cache: Dictionary = {}
var chat_resize_grip: Control
var chat_resize_lab: Label
var chat_resize_bg: Panel
var chat_resizing := false
var chat_resize_start := Vector2i.ZERO
var chat_resize_size := Vector2i.ZERO
var chat_shot_pending := false
var chat_shot_busy := false
var chat_chip_row: HBoxContainer
var chat_pic_btn: Button
var chat_draw_btn: Button
var chat_sticker_btn: Button
var chat_layer: Control
var chat_drawer: PanelContainer
var chat_dim: ColorRect
var chat_hist_box: VBoxContainer
var chat_hist_scroll: ScrollContainer
var chat_hist_search: LineEdit
var chat_hist_more: Button
var chat_hist_close: Button
var chat_mem_box: VBoxContainer
var chat_mem_title: Label
var chat_hist_title: Label
var chat_hist_all: Array = []
var chat_hist_page := 0
var chat_hist_filter := ""
var chat_items: Array = []
var chat_last_ts := 0.0
var chat_loading := false
## v3：参考图那套草莓奶油插画风
var chat_bg: TextureRect
var chat_card: Control
var chat_card_bg: TextureRect
var bubble_shine_tex: Texture2D
var bubble_sheen_tex: Texture2D
var bubble_shade_tex: Texture2D
var send_jelly_tex: Texture2D
var chat_top_fade: TextureRect
var chat_tagline: Label
var chat_avatar: Control
var chat_input_shell: PanelContainer
var chat_font: Font
var chat_drag_on := false
var chat_drag_off := Vector2i.ZERO
var chat_mouse_prev := false
var chat_close_btn: Button
var chat_skin := "berry"
var chat_theme_t := 0.0
var chat_theme_save_gen := 0
var chat_theme_slider: Control
var chat_theme_pill: PanelContainer
var chat_save_btn: Button
var chat_clear_btn: Button
var chat_dirty := false
var chat_rewrite_needed := false
var chat_clear_arm := false
var chat_setrow: HBoxContainer
var mem_tags: Array = []
var cow_tex: Texture2D

# ── 情感 / 陪伴 ──
var affinity := 0             # 亲密度 0~100
var buddy_days := 1           # 见面天数
var last_day := ""
var sit_timer := 0.0          # 久坐计时
var step_acc := 0.0           # 走路累计位移，用于踩尘
var zzz_timer := 0.0
var quit_armed := 0.0
var top_timer := 0.0
var alive_timer := 0.0
# 每帧缓存一次系统查询，避免一帧里反复问 Windows（mouse_get_position 一帧原来要调 3 次）
var mouse_now := Vector2i.ZERO
var win_pos := Vector2i.ZERO
var win_size := Vector2i.ZERO
var paws_acc := 0.0
var feed_cd := 0.0            # 喂草冷却
var last_user_say := ""
var last_pet_say := ""
var weather_http: HTTPRequest
var weather_text := ""
var weather_tried := false

# ── 主动性 / 陪伴感（本轮新增）──
var follow_mouse := false      # 跟着鼠标走
var mouse_idle := 0.0          # 鼠标静止了多久
var mouse_prev := Vector2.ZERO
var near_cd := 0.0             # "凑近惊喜"冷却
var chatter_cd := 0.0          # 自说自话冷却
var pet_today := 0             # 今天被摸次数
var lonely_told := false       # 这次发呆是不是已经念叨过了

# ── 声音 / 表情 / 互动盘（本轮新增）──
var sound_on := true
var sfx := {}                  # 音效名 -> AudioStreamWAV
var ring: Control              # 点击后弹出的互动盘
var ring_open := false
var ring_part := "belly"       # 打开盘时算好的部位，点「摸」直接用
var music: Node                # 内置音乐播放器（music.gd）
var cur_song := ""             # 正在放：歌手 - 歌名
var file_perm := 1             # 文件访问权限档位（见 PERM_NAMES）
var lang := "zh"               # 界面语言：zh / en

# ── 亮度 / 锁定 / 眨眼（本轮新增）──
var light_base := Vector4(0.5, 0.25, 0.15, 0.18)
var light_mul := 1.0
var light_timer := 0.0
var user_bright := 1.0         # 手动亮度系数 0.6~1.4
var locked := false            # 锁定位置：不再自己走
var blink_next := 3.0          # 下次眨眼倒计时
var blink_t := -1.0            # 眨眼动画进度，<0 表示没在眨
var lie := 0.0                 # 0=站着 1=躺下睡觉
var quilt: Node3D             # 被子（真实 GLB 模型）
var lids: Array = []           # 眼睑贴片

# ── 设置面板用 ──
var set_win: Window
var set_panel: PanelContainer
var set_open := false
var setwin_drag := false
var setwin_drag_mouse := Vector2i.ZERO
var setwin_drag_pos := Vector2i.ZERO
var social_interval_min := 60   # 主动搭话/偷看的间隔，单位分钟
var sticker_on := true          # 牛牛会不会自己发表情包
var sticker_interval_min := 60  # 自动发表情包间隔（分钟）
var sticker_cd := 0.0           # 下一次自动表情包倒计时
var sticker_chat_chance := 0.28 # 聊完一句后顺手配一张已有表情的概率
var last_auto_sticker_at := -9999.0
var last_auto_sticker_path := ""
var last_niuniu_say := ""
var vol_slider: HSlider
var bright_slider: HSlider
var chatter_on := true
var auto_light := true
var look_mouse := true
var thinking_on := false
var sfx_vol := 1.0
var dbg_lean := 0.0            # 自测用：额外倾斜角
var dbg_force_sleep := false   # 自测用：强制保持睡觉姿态
var dbg_blink_hold := false    # 自测用：保持闭眼，检查蹲下时眼皮有没有跟着头走
var dbg_shot := ""             # 自测用：截图模式（一开始就把窗口藏到屏幕外）
var dbg_open := ""             # 自测用：settings / music
var dbg_scrolltop := false     # 自测用：聊天打开后滚到顶部
var dbg_skin := ""             # 自测用：candy / journal / cloud
var dbg_lang := ""             # 自测用：zh / en
var meshy_test_path := ""      # 自测用：启动后直接拿这个 .meshy 试转
var meshy_test_out := ""       # 自测用：试转输出目录
var meshy_test_mode := ""      # 自测用：glb / blend / both
var dbg_sticker_test := false  # 自测用：启动后生成一张表情包
var dbg_sticker_shot := ""     # 自测用：把聊天窗口截图存到这里

# ── Meshy 解密面板（嵌在牛牛里的模型转换工具）──
const MESHY_FALLBACK := "F:/meshy_decode"
var meshy_win: Window
var meshy_panel: PanelContainer
var meshy_file_edit: LineEdit
var meshy_out_edit: LineEdit
var meshy_mode_opt: OptionButton
var meshy_render_check: CheckBox
var meshy_log: RichTextLabel
var meshy_status: Label
var meshy_start_btn: Button
var meshy_open_dir_btn: Button
var meshy_open_blend_btn: Button
var meshy_file_dlg: FileDialog
var meshy_dir_dlg: FileDialog
var meshy_busy := false
var meshy_thread: Thread
var meshy_mode := "both"
var meshy_outdir := ""
var meshy_render := false
var meshy_last_file := ""
var meshy_last_glb := ""
var meshy_last_blend := ""
var meshy_last_preview := ""
var meshy_last_outdir := ""
var meshy_placed := false

const MODEL_FACING := 1.0
# 文件访问权限档位：0=只读常用目录，1=全盘只读，2=全盘读写
const PERM_NAMES := ["只读常用目录", "全盘只读", "全盘读写"]
var DATA_DIR := ProjectSettings.globalize_path("user://data")
var STICKER_DIR := DATA_DIR.path_join("stickers")
var CFG_PATH := DATA_DIR.path_join("pet.cfg")
var CHAT_PATH := DATA_DIR.path_join("chat_history.json")
var ALIVE_PATH := DATA_DIR.path_join("pet.alive")
const THEME_SLIDER_SCRIPT := preload("res://scripts/ui/theme_slider.gd")
const SYS_PROMPT := "你是运行在主人电脑里的 Q 版奶牛桌宠，叫牛牛。你是屏幕里的程序形象，不是真人，也不是真牛：没有真实的身体、尾巴、鼻子或手，不能碰鼠标垫、喝水、看窗外、感受风或气味；你只能通过屏幕、聊天记录、时间和主人给你的信息了解世界。主人是你的朋友，不是客户。性格憨厚、嘴硬心软、有点小得意但很关心主人。说话像熟人闲聊：不用敬语，不用“已为您”“请查收”这种客服腔，不写总结句和空洞鼓励；先接住主人的情绪，再说你真正想说的。一般一两句就够（20~60 字），但主人让你讲故事、解释东西、列清单时，就认真展开写，两三百字也可以，别偷懒砍短。不要每句都用“哞”开头——最多隔六七句偶尔来一次，其它时候正常说话。不用 markdown、不用列表符号、不要写括号里的动作描写。说到具体歌名时，用《》把歌名括起来。"

const LINES_HELLO := ["我来了！", "哞～"]
const LINES_IDLE := ["哞～", "今天也要加油哦", "摸我一下嘛", "你在忙什么？", "别熬夜啦", "我有点无聊…"]
const LINES_CLICK := ["哞！", "痒痒的～", "好舒服", "再摸一下", "嘿嘿"]
const LINES_WAKE := ["唔…几点了", "我醒了…"]
const LINES_SLEEP := ["Zzz…", "晚安…"]
const LINES_HEAD := ["嗯…蹭蹭", "别停呀", "嘿嘿，舒服", "头痒痒～"]
const LINES_BELLY := ["哈哈痒！", "别挠肚子～", "哞！那里不行"]
const LINES_FEET := ["别碰脚！", "踩你哦", "痒…站稳了"]
const LINES_TAIL := ["尾巴别揪～", "甩到你了", "哞！"]
const LINES_EAT := ["唔…好脆", "还有吗", "这个草不错", "嚼嚼嚼"]
const LINES_NEAR := ["哞！你来啦", "看到你啦", "要不要摸摸我", "我在这儿呢"]
const LINES_CHATTER_DAY := ["太阳晒得我好舒服", "刚才有只鸟飞过去", "你忙你的，我陪你", "尾巴有点痒…", "草地在哪里呀", "记得喝水"]
const LINES_CHATTER_NIGHT := ["夜里安静，我陪着你", "别熬太晚哦", "困了就睡吧，我守着", "哞…小声一点"]
const LINES_LONELY := ["你去哪儿了…", "我等你很久了", "还在吗？哞"]

const STICKER_PROMPTS := [
	"Q版奶牛桌宠表情，圆滚滚的奶白小牛，眯眼笑，脸颊红红的，旁边飘一颗小爱心，无边框、无描边、无外框的软萌插画风，浅奶油色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛抱着自己的尾巴，困困地打哈欠，眼睛半闭，无边框、无描边、无外框的软萌插画风，浅蓝色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛举着“加油”小牌子，认真又憨憨的表情，无边框、无描边、无外框的软萌插画风，浅粉色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛委屈巴巴地扁嘴，耳朵耷拉，眼泪汪汪，无边框、无描边、无外框的软萌插画风，浅紫色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛用两只前蹄比心，害羞地笑，无边框、无描边、无外框的软萌插画风，浅粉色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛生气地鼓起腮帮子，头顶冒小云朵，无边框、无描边、无外框的软萌插画风，浅橙色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛躺在草地上吃草，满足地眯眼，无边框、无描边、无外框的软萌插画风，浅绿色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛探头偷看，眼睛亮晶晶，一只蹄子捂着嘴，无边框、无描边、无外框的软萌插画风，浅黄色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛裹着粉色小被子睡觉，头顶冒 Zzz，无边框、无描边、无外框的软萌插画风，浅蓝色背景，正方形，不要文字",
	"Q版奶牛桌宠表情，奶白小牛开心地转圈，耳朵飞起来，周围有小星星，无边框、无描边、无外框的软萌插画风，浅奶油色背景，正方形，不要文字",
]

const STICKER_CAPTIONS := [
	"今天也要开开心心的呀～",
	"送你一张牛牛自拍，收好！",
	"累了就看看我，我在这儿陪你。",
	"哞～这是今天份的抱抱。",
	"探头！看看主人在忙什么。",
	"别皱眉啦，给你一张小表情。",
	"我偷偷练了一个可爱表情。",
	"忙完记得休息一下哦。",
	"这张是限量版，只给你。",
	"小牛来巡逻啦，今天也要顺利。",
]

# ─────────────────────────────────────────────────────────────
func _parse_flags()-> void: NiuAppMisc._parse_flags(self)
## 另一个实例还在跑吗（30 秒内的心跳 + 那个进程真的活着）
func _other_alive()-> bool: return NiuAppMisc._other_alive(self)
func _pid_alive(pid: int)-> bool: return NiuAppMisc._pid_alive(self, pid)
func _write_alive()-> void: NiuAppMisc._write_alive(self)
func _ready()-> void:
	mobile_mode = true
	NiuLifecycle._ready(self)
# ── 初始化 ─────────────────────────────────────────────────
## glTF 里的采样器往往没写 mipmap，Godot 会退化成单层采样，
## 近距离渲染时贴图的高频细节就变成一颗颗黑点 —— 这里强制开 mipmap + 各向异性。
func _fix_texture_filter()-> void: NiuAppMisc._fix_texture_filter(self)
## 4096 的毛皮贴图在桌宠这么小的尺寸下会闪成黑白沙粒。
## 运行时降到 512 并生成 mipmap，保留牛牛花纹，但把高频毛丝磨平。
func _soft_fur_texture(tex: Texture2D, max_size := 512)-> Texture2D: return NiuAnimLogic._soft_fur_texture(self, tex, max_size)
func _setup_window()-> void: NiuBehavior._setup_window(self)
func _setup_mobile_window()-> void: NiuAppMisc._setup_mobile_window(self)
func _setup_camera()-> void: NiuAnimLogic._setup_camera(self)
func _setup_lights()-> void: NiuAnimLogic._setup_lights(self)
## 一天里的亮度曲线：清晨偏暗、白天最亮、入夜再压暗
func _day_factor()-> float: return NiuLighting.day_factor(Time.get_datetime_dict_from_system())
func _apply_light()-> void: NiuAnimLogic._apply_light(self)
func _compute_aabb()-> AABB: return NiuAppMisc._compute_aabb(self)
func _calc_feet_px()-> float: return NiuAppMisc._calc_feet_px(self)
## 脚下一片柔和投影，让角色"贴"在桌面上（程序生成，不需要贴图文件）
func _add_shadow()-> void: NiuAnimLogic._add_shadow(self)
# ── 声音：波形算法在 scripts/audio/sfx_synth.gd，主控只负责装配 ──
const NiuSfx = preload("res://scripts/audio/sfx_synth.gd")
func _build_sfx() -> void: NiuSfx.build(sfx)
## 播放器池：走路时 step 触发很频繁，别每次都 new/free 节点
var sfx_pool: Array = []
var sfx_idx := 0
var vol_last_try := 0.0   # 拖音量滑块时的试听节流
func _play_sfx(sname: String, pitch := 1.0)-> void: NiuBehavior._play_sfx(self, sname, pitch)
## 头顶冒表情符号（表情包）
func _emoji(sym: String, n := 1, col := Color(1, 0.95, 0.6), fsize := 22)-> void: NiuChatLogic._emoji(self, sym, n, col, fsize)
# ── 被子 / 眼皮（纯 Godot 里补的，不改模型）──────────────
func _add_quilt()-> void: NiuAppMisc._add_quilt(self)
## ── 眼睛贴片（2D 叠加层，跟着相机投影走，不用 3D 贴片）────────────
## 3D Sprite3D 贴在透明窗口里会出白边、位置也会跟模型错位，
## 改成 CanvasLayer 上按 camera.unproject_position 摆的 2D 贴片：位置永远准。
const EYE_POS := [Vector3(0.150, 0.560, 0.302), Vector3(-0.122, 0.538, 0.304)]
var lid_layer: CanvasLayer
var lid_rects: Array = []
var lid_amt := 0.0
var bone_head := -1
var head_rest := Transform3D()
var head_rest_ok := false
var eye_head_local: Array = []   # 眼睛位置换算到 head 骨骼空间，蹲下时跟着头走
func _add_lids()-> void: NiuAppMisc._add_lids(self)
func _eye_world_pos(k: int)-> Vector3: return NiuBehavior._eye_world_pos(self, k)
func _apply_lids(amount: float)-> void: NiuAppMisc._apply_lids(self, amount)
func _tick_blink(delta: float)-> void: NiuAnimLogic._tick_blink(self, delta)
# ── 每帧 ───────────────────────────────────────────────────
func _process(delta: float)-> void: NiuLifecycle._process(self, delta)
func _tick_idle(delta: float)-> void: NiuBehavior._tick_idle(self, delta)
# ── 走路 ───────────────────────────────────────────────────
func _start_walk()-> void: NiuBehavior._start_walk(self)
## 朝屏幕上的某个 x 走过去（跟着鼠标用）
func _start_walk_to(target_x: int)-> void: NiuBehavior._start_walk_to(self, target_x)
## 直接驱动腿骨摆动：glTF 里 Walk 轨道在 Godot 里没生效，
## 干脆自己按相位摆腿，比调动画稳。
func _tick_walk_legs()-> void: NiuBehavior._tick_walk_legs(self)
## 放着歌的时候，脖子跟着节奏轻轻摇（左右歪 3.6° + 点头 1.8°），停歌就回正。
## AnimationPlayer 每帧都会覆写骨骼姿势，直接 set_bone_pose_rotation 会被顶掉，
## 所以真正的叠加放在 bob_mod.gd（SkeletonModifier3D）里，它在动画之后跑。
func _on_music_state(playing: bool)-> void: NiuHandlers._on_music_state(self, playing)
func _tick_bob()-> void: NiuAnimLogic._tick_bob(self)
func _update_walk(delta: float)-> void: NiuBehavior._update_walk(self, delta)
# ── 拖拽 / 落地 ────────────────────────────────────────────
func _update_drag()-> void: NiuBehavior._update_drag(self)
func _start_drag()-> void: NiuBehavior._start_drag(self)
func _release()-> void: NiuAppMisc._release(self)
func _update_fall(delta: float)-> void: NiuBehavior._update_fall(self, delta)
func _land(power: float)-> void: NiuAppMisc._land(self, power)
func _ground_y()-> int: return NiuBehavior._ground_y(self)
# ── 姿态合成 ───────────────────────────────────────────────
## 真正的动作来自骨骼动画（Idle/Walk/Sleep/Talk/Happy），
## 这里只叠加：朝向、看鼠标、拖拽歪斜、以及点击的挤压拉伸。
func _apply_pose(delta: float)-> void: NiuAnimLogic._apply_pose(self, delta)
func _set_clip(name: String, blend := 0.25)-> void: NiuAiLogic._set_clip(self, name, blend)
func _play_once(name: String)-> void: NiuBehavior._play_once(self, name)
## 播一段动作，按 dur 秒锁住，不让状态机马上切回去
func _act_once(name: String, dur: float)-> void: NiuAppMisc._act_once(self, name, dur)
func _look_around()-> void: NiuAppMisc._look_around(self)
# ── 情感 / 时间 ────────────────────────────────────────────
func _hour()-> int: return NiuAppMisc._hour(self)
func _greet_line()-> String: return NiuAppMisc._greet_line(self)
func _click_line(is_head: bool)-> String: return NiuBehavior._click_line(self, is_head)
func _bump_buddy_day()-> void: NiuAppMisc._bump_buddy_day(self)
# ── 互动 ───────────────────────────────────────────────────
func _update_hover()-> void: NiuBehavior._update_hover(self)
func _hit(vpos: Vector2) -> bool: return NiuAppMisc._hit(self, vpos)
## 鼠标位置打到模型上的点（转换到 Rig 局部坐标），没打到返回 null
func _hit_local(vpos: Vector2): return NiuAppMisc._hit_local(self, vpos)
func _input(event: InputEvent)-> void: NiuLifecycle._input(self, event)
## 点在身上的哪个部位（head / feet / tail / belly）
func _part_at(pos: Vector2)-> String: return NiuAppMisc._part_at(self, pos)
func _on_click(pos: Vector2)-> void: NiuHandlers._on_click(self, pos)
## 按部位做反应（互动盘的「摸」直接把打开环时算好的部位传进来，避免模型移动后打空）
func _pet_part(part: String)-> void: NiuBehavior._pet_part(self, part)
func _spin()-> void: NiuAppMisc._spin(self)
func _go_sleep()-> void: NiuBehavior._go_sleep(self)
func _wake_up()-> void: NiuBehavior._wake_up(self)
# ── 鼠标穿透 ───────────────────────────────────────────────
## 立刻取消穿透（窗口区域设为空 = 整个窗口都能画、都能点）。
## 打开整窗面板时必须马上调用，不能等 0.12s 的定时器，否则会看到半截面板。
func _clear_passthrough_now()-> void: NiuAnimLogic._clear_passthrough_now(self)
func _request_passthrough_update()-> void: NiuBehavior._request_passthrough_update(self)
func _update_passthrough(delta: float)-> void: NiuBehavior._update_passthrough(self, delta)
func _accept_rect()-> Rect2: return NiuAppMisc._accept_rect(self)
func _ui_rect(c: Control)-> Rect2: return NiuAppMisc._ui_rect(self, c)
func _body_window_rect()-> Rect2: return NiuBehavior._body_window_rect(self)
# ── 缩放 ───────────────────────────────────────────────────
func _zoom_next(dir: int)-> void: NiuAppMisc._zoom_next(self, dir)
var zoom_busy := false
func _set_zoom(z: float)-> void: NiuBehavior._set_zoom(self, z)
func _apply_zoom(keep_bottom: bool)-> void: NiuAppMisc._apply_zoom(self, keep_bottom)
## 缩放/恢复位置后，把窗口拽回可用区域内，别让牛牛半个身子在屏幕外
func _snap_on_screen()-> void: NiuAiLogic._snap_on_screen(self)
# ── 界面 ───────────────────────────────────────────────────
func _build_ui()-> void: NiuAppMisc._build_ui(self)
# ── 互动盘：点一下牛牛，围绕着它弹出几个选项 ────────────────
var ring_rect := Rect2()
func _bar_button(tag: String, tip: String, col: Color, cw := 62.0)-> PanelContainer: return NiuBehavior._bar_button(self, tag, tip, col, cw)
## 展开栏：点一下牛牛，在窗口底部弹出一条横向工具带（替代原来的环绕盘，不会再被窗口边缘裁掉）
func _open_ring(at: Vector2)-> void: NiuBehavior._open_ring(self, at)
func _close_ring()-> void: NiuBehavior._close_ring(self)
func _bar_do(act: String)-> void: NiuBehavior._bar_do(self, act)
## 亲亲：爱心 + 亲嘴音 + 蹭一下
func _kiss()-> void: NiuAppMisc._kiss(self)
## 猜拳：✊ ✌ ✋
func _play_game()-> void: NiuBehavior._play_game(self)
func _open_work_skills()-> void: NiuBehavior._open_work_skills(self)
## 唱歌：四个音的短旋律 + 摇摆
## ── 音乐 ─────────────────────────────────────────────
## 底部小播放条：歌名 + 上一首 / 暂停 / 下一首
var music_bar: PanelContainer
var music_title: Label
var music_now: Label
var music_play_btn: Button
var music_bar_hide := 0.0
var music_lyric: Label          # 播放条上那句歌词
var little_win: Window          # 桌面歌词浮层（无框透明）
var lyr_root: Control
var lyr_prev: Label
var lyr_glass: TextureRect
var lyr_glass_tex: ImageTexture
var lyr_grab_t := 0.0
var lyr_grab_busy := false
var lyr_bright := -1
var lyr_shadow: Label
var cur_box: Control
var lyr_cur: Label
var lyr_next: Label
var lyr_mat: ShaderMaterial
var lyr_drag := false
var lyr_drag_off := Vector2.ZERO
var lyr_idle := 0.0
var lyr_hover := false
var lyr_pos := Vector2i(-1, -1)
var lyr_size := Vector2i(LYR_WIN_W, LYR_WIN_H)
var lyr_locked := false
var lyr_resize := false
var lyr_resize_start_mouse := Vector2i.ZERO
var lyr_resize_start_size := Vector2i.ZERO
var lyr_lock_btn: Button
var lyr_resize_grip: Label
var lyr_fs_cur := LYR_SIZE_CUR
var lyr_fs_near := LYR_SIZE_NEAR
var lyric_on := true
var lyric_through := false
var lyric_lines: Array = []     # [{t, s}]
var lyric_idx := -1
var lyric_seq := 0              # 防止旧的取词结果盖掉新的
# ── 音乐面板（搜索 + 点歌 + 歌手随机）────────────────────
var music_panel: PanelContainer
var music_win: Window
var music_search: LineEdit
var music_list_box: VBoxContainer
var music_status: Label
var music_panel_open := false
var music_only_orig := true    # 只显示原版：DJ/伴奏/加速/纯音乐默认藏掉
var music_raw: Array = []      # 上一次搜索的原始结果，切开关时重排用
var music_shown: Array = []    # 当前列表里真正显示的（和行号一一对应）
var music_page := 0            # 当前页，从 0 开始
var music_page_size := 8       # 每页 8 首，给大字号和按钮留空间
var music_page_data: Array = [] # 分页前的完整列表
var music_page_kw := ""        # 空列表时用来提示搜索词
var music_pager: HBoxContainer
var music_page_label: Label
var music_prev_btn: Button
var music_next_btn: Button
func _build_music_panel()-> void: NiuMusicPanel.build(self)
func _place_music_panel()-> void: NiuMusicLogic._place_music_panel(self)
func _open_music_panel()-> void: NiuMusicLogic._open_music_panel(self)
func _open_diary()-> void: NiuAppMisc._open_diary(self)
func _close_music_panel()-> void: NiuMusicLogic._close_music_panel(self)
func _music_note(msg: String)-> void: NiuMusicLogic._music_note(self, msg)
## 音乐窗面积大，直接铺主题的浅色卡片会白得刺眼。
## 用主题的 card/card2 混出稍深一档的奶油底，再让列表行只比底亮一点点。
func _music_surface(sk: Dictionary)-> Color: return NiuMusicLogic._music_surface(self, sk)
func _music_row_color(sk: Dictionary)-> Color: return NiuMusicLogic._music_row_color(self, sk)
func _do_music_search()-> void: NiuMusicLogic._do_music_search(self)
func _apply_music_filter(kw := "")-> void: NiuMusicLogic._apply_music_filter(self, kw)
func _fill_music_list(list: Array, kw := "")-> void: NiuMusicLogic._fill_music_list(self, list, kw)
func _music_page_count()-> int: return NiuMusicLogic._music_page_count(self)
func _music_turn_page(step: int)-> void: NiuMusicLogic._music_turn_page(self, step)
func _update_music_pager()-> void: NiuMusicLogic._update_music_pager(self)
func _render_music_page()-> void: NiuMusicLogic._render_music_page(self)
## 列表第 i 行里的"播放"按钮（行是 HBox：按钮 + ⬇）
func _row_btn(i: int)-> Button: return NiuAppMisc._row_btn(self, i)
## 单首下载：存到下载目录，顺手把按钮改成 ✓
func _download_one(song: Dictionary, btn: Button)-> void: NiuAiLogic._download_one(self, song, btn)
## 本地曲库：扫下载目录 + 播放器缓存
func _show_local_library()-> void: NiuBehavior._show_local_library(self)
func _build_music_bar()-> void: NiuMusicLogic._build_music_bar(self)
func _music_btn(txt: String, cb: Callable, min_h := 26)-> Button: return NiuMusicLogic._music_btn(self, txt, cb, min_h)
func _place_music_bar()-> void: NiuMusicLogic._place_music_bar(self)
func _sync_music_btn()-> void: NiuMusicLogic._sync_music_btn(self)
const LYR_WIN_W := 640
const LYR_WIN_H := 130
const LYR_MIN_W := 420
const LYR_MIN_H := 104
const LYR_MAX_W := 1400
const LYR_MAX_H := 420
const LYR_SIZE_CUR := 26
const LYR_SIZE_NEAR := 15
## ── 桌面歌词：无边框、无底色，纯文字浮在桌面上（参考 STZ / LyricsX 那类悬浮层）
func _build_lyric_ui()-> void: NiuLyricUi.build(self)
func _lyr_line(fs: int, col: Color, shadow := true)-> Label: return NiuAppMisc._lyr_line(self, fs, col, shadow)
func _apply_lyric_scale()-> void: NiuMusicLogic._apply_lyric_scale(self)
func _lyr_grip_hit(p: Vector2)-> bool: return NiuAppMisc._lyr_grip_hit(self, p)
func _sync_lyric_lock_ui()-> void: NiuMusicLogic._sync_lyric_lock_ui(self)
func _toggle_lyric_lock()-> void: NiuMusicLogic._toggle_lyric_lock(self)
func _lyr_win_hit_lock(p: Vector2) -> bool: return NiuMusicLogic._lyr_win_hit_lock(self, p)
func _apply_lyric_through()-> void: NiuMusicLogic._apply_lyric_through(self)
## 上/当前/下三行，空行就留空，不画框
func _set_lyric_lines()-> void: NiuMusicLogic._set_lyric_lines(self)
## 玻璃片贴着文字走，不铺满整块窗口
func _layout_glass()-> void: NiuAppMisc._layout_glass(self)
## 抓一层背后的桌面画面做玻璃底
## 注意：截图前把歌词内容藏掉，而不是藏整个窗口；窗口保持透明，
## Windows 才不会把上一帧歌词缓存进截图，造成重影。
func _grab_backdrop()-> void: NiuAiLogic._grab_backdrop(self)
## 只探一下背景亮不亮：取玻璃片上沿外那条透明区域，不会拍到玻璃自己
func _probe_brightness()-> void: NiuAnimLogic._probe_brightness(self)
## 玻璃是「液态」的：亮底上变浅、字变深；暗底上变暗、字变白
func _apply_lyric_theme(mode: int)-> void: NiuMusicLogic._apply_lyric_theme(self, mode)
func _place_lyric_win()-> void: NiuMusicLogic._place_lyric_win(self)
## 藏 / 显歌词窗会让 Windows 把激活在自家几个窗口之间挪来挪去，聊天窗因此掉焦点
## 所以每次动窗口前后记一下聊天窗是不是前台，是的话动完再抢回来
func _front_chat_id()-> int: return NiuChatLogic._front_chat_id(self)
func _show_lyrics()-> void: NiuMusicLogic._show_lyrics(self)
func _refront(id: int)-> void: NiuBehavior._refront(self, id)
func _open_lyrics() -> void: _show_lyrics()
## 按住歌词拖到任意位置：窗口不可聚焦，收不到移动事件，所以位置每帧按鼠标算
func _on_lyric_input(ev: InputEvent)-> void: NiuHandlers._on_lyric_input(self, ev)
func _end_lyric_drag()-> void: NiuMusicLogic._end_lyric_drag(self)
func _end_lyric_resize()-> void: NiuMusicLogic._end_lyric_resize(self)
func _tick_lyric_drag()-> void: NiuMusicLogic._tick_lyric_drag(self)
func _tick_lyric_resize()-> void: NiuMusicLogic._tick_lyric_resize(self)
## 换歌就去取一次歌词（有缓存立刻回来，没有就联网查）
func _refetch_lyrics()-> void: NiuMusicLogic._refetch_lyrics(self)
## 每帧跟播放进度对一句，并刷新「逐字点亮」
func _tick_lyric(force := false)-> void: NiuMusicLogic._tick_lyric(self, force)
## 停唱几秒自动收起，开唱自动浮出来
func _tick_lyric_idle(delta: float)-> void: NiuMusicLogic._tick_lyric_idle(self, delta)
func _show_music_bar()-> void: NiuMusicLogic._show_music_bar(self)
func _tick_music_bar(delta: float)-> void: NiuMusicLogic._tick_music_bar(self, delta)
## 点「歌」：随机挑一位歌手（许嵩/周杰伦/汪苏泷/徐良）随机放一首
func _play_music()-> void: NiuMusicLogic._play_music(self)
func _on_track_changed(title: String, artist: String)-> void: NiuHandlers._on_track_changed(self, title, artist)
## 聊天里直接说"放首许嵩的歌/来一首稻香/下一首/暂停"，本地就办，不去调 API（省 token）
## 关键：说过歌名就点那首，别每次乱挑（之前"你唱两句"会随便放一首，主人一脸问号）
var pending_song := ""      # 牛牛上一句里提到的歌名，等主人点
var pending_artist := ""    # 跟着歌名一起提的歌手
var cmd_reply := ""         # 这次本地指令该怎么回（异步播放，cur_song 还来不及更新）
var last_music_t := -999.0   # 上次点歌的时间，紧接着只回歌名也认
## 从一句话里抠《歌名》
func _extract_song(txt: String)-> String: return NiuMusicLogic._extract_song(self, txt)
## 没写书名号时，从"放/听/来一首"后面捞歌名："给我放退后听" → 退后
const MUSIC_STOP_TITLE := ["歌", "音乐", "歌曲", "点歌", "什么", "啥", "一首", "你", "我", "两句", "一句", "一段", "个", "这个", "那个", "听听", "放的", "唱两句", "首歌"]
## 点完歌两分钟内，短句也当歌名——但要排掉这些日常回话，别把"好的"当歌去搜
const CHAT_WORDS := ["好的", "好", "嗯嗯", "嗯", "谢谢", "哈哈", "行", "可以", "不要", "算了", "晚安", "早安", "你好", "在吗", "牛牛", "没事", "是吗", "真的", "好吧", "收到", "对了", "啊这"]
func _song_from_text(txt: String)-> String: return NiuMusicLogic._song_from_text(self, txt)
## 按歌名点歌：搜"歌名 歌手"，取名字最像的一首直接放
## 在本地缓存里找同名歌：名字像、歌手对得上（本地条目是"歌手 - 歌名"）
func _find_local_song(title: String, artist := "")-> Dictionary: return NiuMusicLogic._find_local_song(self, title, artist)
func _play_by_title(title: String, artist := "")-> void: NiuBehavior._play_by_title(self, title, artist)
## 从搜索结果里挑最像原版的一首：名字要对、别是伴奏/DJ、别是二十秒片段、歌手点名了就得对上
func _pick_song(list: Array, title: String, artist := "")-> int: return NiuMusicLogic._pick_song(self, list, title, artist)
func _song_is_good(s: Dictionary, title: String, artist := "")-> bool: return NiuMusicLogic._song_is_good(self, s, title, artist)
func _try_music_cmd(txt: String)-> bool: return NiuMusicLogic._try_music_cmd(self, txt)
func _try_local_tool_cmd(txt: String)-> bool: return NiuChatLogic._try_local_tool_cmd(self, txt)
## 聊天里说"看看我在干嘛"就当场截一眼，不绕去聊天接口
func _is_peek_cmd(txt: String)-> bool: return NiuAiLogic._is_peek_cmd(self, txt)
## 用户明确要截屏/截图：必须真的抓屏、带图问视觉模型，不能只靠文字脑补
func _is_screenshot_cmd(txt: String)-> bool: return NiuAiLogic._is_screenshot_cmd(self, txt)
func _open_menu(pos: Vector2)-> void: NiuBehavior._open_menu(self, pos)
func _show_bubble(text: String)-> void: NiuChatLogic._show_bubble(self, text)
## 事件总线的 UI 监听端：真正画气泡仍然留在主控，底层只负责发事件。
func _close_menu()-> void: NiuBehavior._close_menu(self)
## 走过留下一个小蹄印，几秒后消失（用 8 个 Panel 循环复用，不反复 new/free）
var paw_pool: Array = []
var paw_idx := 0
func _paw()-> void: NiuAppMisc._paw(self)
# ── 天气 / 记忆 ────────────────────────────────────────────
func _setup_weather()-> void: NiuAiLogic._setup_weather(self)
func _on_weather(result: int, code: int, _h: PackedStringArray, body: PackedByteArray)-> void: NiuHandlers._on_weather(self, result, code, _h, body)
func _remember_line()-> String: return NiuAppMisc._remember_line(self)
func _show_bubble_later(text: String, sec: float)-> void: NiuChatLogic._show_bubble_later(self, text, sec)
func _go_home()-> void: NiuAppMisc._go_home(self)
func _toggle_on_top()-> void: NiuBehavior._toggle_on_top(self)
func _reset_pet_pos()-> void: NiuBehavior._reset_pet_pos(self)
func _toggle_follow()-> void: NiuBehavior._toggle_follow(self)
func _toggle_sound()-> void: NiuBehavior._toggle_sound(self)
func _toggle_lock()-> void: NiuBehavior._toggle_lock(self)
func _toggle_passthrough()-> void: NiuBehavior._toggle_passthrough(self)
func _quit()-> void: NiuAppMisc._quit(self)
# ── 对话界面 ───────────────────────────────────────────────
func _panel_style(bg: Color, radius: int, border: Color)-> StyleBoxFlat: return NiuAppMisc._panel_style(self, bg, radius, border)
# ── 设置面板：功能 + 音效一把抓 ─────────────────────────────
func _mini(txt: String, cb: Callable, h := 44)-> Button: return NiuAppMisc._mini(self, txt, cb, h)
func _set_row(c: Container, label: String, ctrl: Control)-> void: NiuAppMisc._set_row(self, c, label, ctrl)
func _grp(c: Container, title: String)-> void: NiuAppMisc._grp(self, c, title)
func _build_settings_ui()-> void: NiuSettingsUi.build(self)
func _sync_settings()-> void: NiuAppMisc._sync_settings(self)
func _toggle_mcp()-> void: NiuAppMisc._toggle_mcp(self)
func _toggle_mcp_windows()-> void: NiuAppMisc._toggle_mcp_windows(self)
func _toggle_mcp_pond()-> void: NiuAppMisc._toggle_mcp_pond(self)
func _toggle_mcp_web()-> void: NiuAppMisc._toggle_mcp_web(self)
func _toggle_mcp_auto_consent()-> void: NiuAppMisc._toggle_mcp_auto_consent(self)
func _refresh_model_log()-> void: NiuAppMisc._refresh_model_log(self)
func _mcp_test_settings()-> void: NiuAppMisc._mcp_test_settings(self)
func _save_mcp_settings()-> void: NiuAppMisc._save_mcp_settings(self)
## 设置窗口不是独立的深色面板：它跟当前聊天/桌宠主题同步。
## 这里在“打开设置”和“点主题按钮”时都会跑一遍，改完立刻变色，不需要关掉重开。
func _apply_settings_skin()-> void: NiuSettingsPanel.apply_skin(set_panel, set_win, _skin(), ui_font, lang)
func _save_ai_from_settings(notify := false)-> void: NiuChatLogic._save_ai_from_settings(self, notify)
func _reset_settings()-> void: NiuAppMisc._reset_settings(self)
func _toggle_set(force := false)-> void: NiuBehavior._toggle_set(self, force)
func _place_set_win()-> void: NiuBehavior._place_set_win(self)
## 拖动标题栏：用屏幕绝对坐标算位移，避免窗口跟着鼠标移动后产生反馈抖动
func _on_setwin_head_input(ev: InputEvent)-> void: NiuHandlers._on_setwin_head_input(self, ev)
func _on_setwin_window_input(ev: InputEvent)-> void: NiuHandlers._on_setwin_window_input(self, ev)
func _cycle_social_interval()-> void: NiuAppMisc._cycle_social_interval(self)
func _social_interval_text()-> String: return NiuAppMisc._social_interval_text(self)
func _lyric_preset_key(sz: Vector2i)-> String: return NiuMusicLogic._lyric_preset_key(self, sz)
func _set_lyric_preset(key: String)-> void: NiuMusicLogic._set_lyric_preset(self, key)
# ═══════════════════════════════════════════════════════════
# 聊天界面 v2：三套皮肤 / 气泡 / 历史抽屉 / 偏好记忆
# ═══════════════════════════════════════════════════════════
var CHAT_JSONL := DATA_DIR.path_join("chat_log.jsonl")
var WORK_JSONL := DATA_DIR.path_join("work_log.jsonl")
var MEM_PATH := DATA_DIR.path_join("pet_memory.json")
const CHAT_SKINS := ["candy", "journal", "cloud"]
var THEME_STOPS: Array = [
	{
		"at": 0.0, "label": "马卡龙糖果",
		"card": Color("fff8f0"), "card2": Color("ffeef5"), "head": Color("fff2f7"),
		"text": Color("5a3541"), "sub": Color("aa8c97"),
		"bot": Color("e7fbf1"), "user": Color("ffe0eb"),
		"border": Color("f6d4df"), "accent": Color("ff8fb1"), "accent_ink": Color("ffffff"),
		"chip": Color("ffd9e8"), "chip2": Color("dcf7e4"), "input": Color("fffdfd"),
		"tagline": Color("ef6f9a"), "shadow": Color(0.55, 0.35, 0.42, 0.18),
	},
	{
		"at": 0.5, "label": "日系手账",
		"card": Color("fbf1df"), "card2": Color("f3e4cb"), "head": Color("f8ecd7"),
		"text": Color("5a4635"), "sub": Color("9b826a"),
		"bot": Color("eef5df"), "user": Color("f7e2c4"),
		"border": Color("dcc6a8"), "accent": Color("b58b62"), "accent_ink": Color("fffaf0"),
		"chip": Color("f2dfc4"), "chip2": Color("e6efd6"), "input": Color("fffaf0"),
		"tagline": Color("b27956"), "shadow": Color(0.42, 0.32, 0.20, 0.20),
	},
	{
		"at": 1.0, "label": "软萌云朵",
		"card": Color("fbfdff"), "card2": Color("eef8ff"), "head": Color("f4fbff"),
		"text": Color("34465c"), "sub": Color("8295a9"),
		"bot": Color("ffffff"), "user": Color("e3f3ff"),
		"border": Color("d7e8f5"), "accent": Color("7fb6e8"), "accent_ink": Color("ffffff"),
		"chip": Color("e2f2ff"), "chip2": Color("fff4cf"), "input": Color("ffffff"),
		"tagline": Color("6f9fce"), "shadow": Color(0.20, 0.30, 0.42, 0.18),
	},
]
func _t(zh: String, en: String) -> String: return NiuAppMisc._t(self, zh, en)
func _toggle_lang()-> void: NiuBehavior._toggle_lang(self)
func _apply_language()-> void: NiuAppMisc._apply_language(self)
## 设置页里的静态 Label/Button 不会自己跟着语言切换，这里做一张小映射表。
## 只在中/英之间切换，不碰输入框里的 API Key 和模型名。
func _localize_settings()-> void: NiuAppMisc._localize_settings(self)
func _localize_music()-> void: NiuMusicLogic._localize_music(self)
func _skin()-> Dictionary: return NiuAppMisc._skin(self)
func _bubble_style(is_user: bool)-> StyleBoxFlat: return NiuChatLogic._bubble_style(self, is_user)
## 牛牛头像：优先用项目里的 ui_cow.png，没有就退回 emoji
func _cow_head(sz: int)-> Control: return NiuAppMisc._cow_head(self, sz)
func _chat_ts_text(ts: float)-> String: return NiuChatLogic._chat_ts_text(self, ts)
func _chat_day_text(ts: float)-> String: return NiuChatLogic._chat_day_text(self, ts)
## 往聊天区放一个气泡
func _chat_font_get()-> Font: return NiuChatLogic._chat_font_get(self)
func _tex_from_png(path: String)-> Texture2D: return NiuFurTexture.load_texture(path)
func _circle_btn(txt: String, sz := 46, tip := "")-> Button: return NiuAppMisc._circle_btn(self, txt, sz, tip)
func _chat_avatar_big()-> Control: return NiuChatLogic._chat_avatar_big(self)
func _input_avatar()-> Control: return NiuAppMisc._input_avatar(self)
func _bubble_avatar(is_user: bool)-> Control: return NiuChatLogic._bubble_avatar(self, is_user)
## 果冻气泡顶部高光：不占布局，直接画在气泡里
## 往聊天区放一个气泡（果冻气泡，可带缩略图）
func _add_bubble(role: String, text: String, ts := 0.0, image_path := "", thumb_path := "", kind := "")-> void: NiuChatLogic._add_bubble(self, role, text, ts, image_path, thumb_path, kind)
func _recolor_bubbles()-> void: NiuChatLogic._recolor_bubbles(self)
func _place_chat_fade()-> void: NiuChatLogic._place_chat_fade(self)
func _chat_scroll_bottom()-> void: NiuChatLogic._chat_scroll_bottom(self)
func _chat_drag_input(ev: InputEvent)-> void: NiuChatLogic._chat_drag_input(self, ev)
func _tick_chat_drag()-> void: NiuChatLogic._tick_chat_drag(self)
func _chat_resize_input(ev: InputEvent)-> void: NiuChatLogic._chat_resize_input(self, ev)
func _tick_chat_resize()-> void: NiuChatLogic._tick_chat_resize(self)
func _build_chat_ui()-> void: NiuChatUi.build(self)
func _apply_chat_skin()-> void: NiuChatSkin.apply(self)
func _style_round_button(b: Button, sk: Dictionary, fnt: Font, dark: bool)-> void: NiuUiStyle._style_round_button(self, b, sk, fnt, dark)
func _style_hist_more(sk: Dictionary)-> void: NiuUiStyle._style_hist_more(self, sk)
func _wire_cursor(c: Control, shape: int)-> void: NiuAppMisc._wire_cursor(self, c, shape)
func _wire_jelly_button(b: Button)-> void: NiuAppMisc._wire_jelly_button(self, b)
func _jelly_scale(b: Button, on: bool)-> void: NiuWindowEffects.jelly_button(b, on)
func _add_button_gloss(b: Button)-> void: NiuAppMisc._add_button_gloss(self, b)
func _set_chat_cursors(n: Node)-> void: NiuChatLogic._set_chat_cursors(self, n)
func _nearest_skin(t: float)-> String: return NiuMath.nearest_skin(t)
func _skin_t_from_name(n: String)-> float: return NiuAppMisc._skin_t_from_name(self, n)
func _normalize_skin(n: String)-> String: return NiuAppMisc._normalize_skin(self, n)
func _set_chat_skin(n: String)-> void: NiuChatLogic._set_chat_skin(self, n)
func _cycle_chat_skin()-> void: NiuChatLogic._cycle_chat_skin(self)
## 把主题铺到聊天以外的界面：桌宠气泡、右键菜单、设置、音乐窗/播放条、互动盘
func _apply_pet_theme()-> void: NiuBehavior._apply_pet_theme(self)
# ── 历史记录：JSONL 由「保存记录」全量写入，平时只放内存 ────────────────
func _chat_read_all()-> Array: return NiuChatLogic._chat_read_all(self)
func _render_history()-> void: NiuChatHistory.render(self)
func _hist_scroll_bottom()-> void: NiuChatLogic._hist_scroll_bottom(self)
func _open_history()-> void: NiuChatLogic._open_history(self)
func _delete_chat_item(idx: int)-> void: NiuChatLogic._delete_chat_item(self, idx)
func _on_clear_chat_pressed()-> void: NiuHandlers._on_clear_chat_pressed(self)
func _rebuild_chat_from_history()-> void: NiuChatLogic._rebuild_chat_from_history(self)
func _close_history()-> void: NiuChatLogic._close_history(self)
## 快捷胶囊只把话放进输入框，主人确认/改完再按发送
func _on_quick_chip(btn: Button)-> void: NiuHandlers._on_quick_chip(self, btn)
func _fill_chat_input(t: String)-> void: NiuChatLogic._fill_chat_input(self, t)
# ── 偏好记忆 ─────────────────────────────────────────
func _load_memory()-> void: NiuAiLogic._load_memory(self)
func _save_memory()-> void: NiuAiLogic._save_memory(self)
func _mem_add(tag: String)-> void: NiuAppMisc._mem_add(self, tag)
func _mem_del(tag: String)-> void: NiuAppMisc._mem_del(self, tag)
## 从主人一句话里捞喜好：喜欢/爱/在玩/打/讨厌/不吃/怕
func _mem_scan(text: String)-> void: NiuAppMisc._mem_scan(self, text)
func _render_mem()-> void: NiuAppMisc._render_mem(self)
func _now_local_text()-> String: return NiuAppMisc._now_local_text(self)
func _sys_prompt()-> String: return NiuAppMisc._sys_prompt(self)
func _chat_sys_prompt()-> String: return NiuAppMisc._chat_sys_prompt(self)
# ── MCP：桌面 / 浏览器 / 网页读取 ───────────────────────────
func _mcp_start()-> void: NiuMcpLogic._start_bridge(self)
func _mcp_probe()-> void: NiuMcpLogic._mcp_probe(self)
func _on_mcp_probe(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuMcpLogic._on_mcp_probe(self, result, code, _headers, body)
func _on_mcp_tools(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuMcpLogic._on_mcp_tools(self, result, code, _headers, body)
func _on_mcp_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuMcpLogic._on_mcp_done(self, result, code, _headers, body)
func _desktop_do(args: Dictionary)-> bool: return NiuMcpLogic.desktop(self, args)
func _browser_do(args: Dictionary)-> bool: return NiuMcpLogic.browser(self, args)
func _web_read_do(args: Dictionary)-> bool: return NiuMcpLogic.web_read(self, args)
func _mcp_call_do(args: Dictionary)-> bool: return NiuMcpLogic.mcp_call(self, args)
# ── 聊天收发 ─────────────────────────────────────────
func _append_chat(who: String, text: String, _col: Color, image_path := "", thumb_path := "", kind := "")-> void: NiuChatLogic._append_chat(self, who, text, _col, image_path, thumb_path, kind)
## 手动保存/删除整理时全量重写；正常聊天只追加一行
func _write_chat_all()-> void: NiuChatLogic._write_chat_all(self)
func _save_chat_now()-> void: NiuChatLogic._save_chat_now(self)
## 每说一句只追加一行；删除/清空过后下一次落盘改全量重写
func _autosave_chat()-> void: NiuChatLogic._autosave_chat(self)
func _refresh_chat_save_ui()-> void: NiuChatLogic._refresh_chat_save_ui(self)
func _save_chat_log()-> void: NiuChatLogic._save_chat_log(self)
func _load_chat_log()-> void: NiuChatLogic._load_chat_log(self)
# ── 聊天发图（DeepSeek 视觉模型：content 数组 + base64）──────────
## Ctrl+V：剪贴板里有图就抓过来；纯文本粘贴还是交给 LineEdit 自己
func _on_chat_input_event(ev: InputEvent)-> void: NiuHandlers._on_chat_input_event(self, ev)
func _chat_status(s: String)-> void: NiuChatLogic._chat_status(self, s)
func _pick_chat_image()-> void: NiuChatLogic._pick_chat_image(self)
func _on_chat_image_picked(path: String)-> void: NiuHandlers._on_chat_image_picked(self, path)
func _paste_chat_image()-> void: NiuChatLogic._paste_chat_image(self)
func _toggle_settings(force := false)-> void: NiuBehavior._toggle_settings(self, force)
func _save_key()-> void: NiuAppMisc._save_key(self)
## 把聊天/音乐这种大窗口放到牛牛旁边，优先左边，其次右边，再不行上下。
## 不再让窗口的透明矩形压在牛牛身上，牛牛始终完整露出来。
func _place_window_away_from_pet(win_size: Vector2i, gap := 24)-> Vector2i: return NiuBehavior._place_window_away_from_pet(self, win_size, gap)
func _park_pet_for_panel(panel: Rect2)-> void: NiuBehavior._park_pet_for_panel(self, panel)
## 音乐窗要和聊天窗同一个左上角出现：聊天开过就用它最后的位置，
## 没开过就先把聊天窗摆到牛牛旁边，再把音乐窗对齐过去。
func _place_music_near_chat(win_size: Vector2i)-> Vector2i: return NiuChatLogic._place_music_near_chat(self, win_size)
func _has_text_key() -> bool: return NiuAiLogic._has_text_key(self)
func _join_api(base: String, path: String) -> String: return NiuAiLogic._join_api(self, base, path)
func _deepseek_model()-> String: return NiuAnimLogic._deepseek_model(self)
## 主文本接口：有 Agnes Key 就优先 Agnes，否则直接用 DeepSeek 备用
func _primary_text_config()-> Dictionary: return NiuAppMisc._primary_text_config(self)
func _open_chat(mode := "chat")-> void: NiuChatLogic._open_chat(self, mode)
func _restore_chat_from_mini()-> void: NiuChatLogic._restore_chat_from_mini(self)
func _set_chat_mode(mode: String)-> void: NiuChatLogic._set_chat_mode(self, mode)
func _toggle_chat_mode()-> void: NiuChatLogic._toggle_chat_mode(self)
func _sync_chat_mode_ui()-> void: NiuChatLogic._sync_chat_mode_ui(self)
func _chat_log_path()-> String: return NiuChatLogic._chat_log_path(self)
func _chat_open_pop()-> void: NiuChatLogic._chat_open_pop(self)
func _close_chat()-> void: NiuChatLogic._close_chat(self)
func _minimize_chat()-> void: NiuChatLogic._minimize_chat(self)
## 聊天记录落盘：下次打开还在（只留最近 60 条，别把文件撑大）
func _begin_chat_screenshot(text: String)-> void: NiuChatLogic._begin_chat_screenshot(self, text)
func _send_chat(raw: String, auto_shot := false)-> void: NiuChatLogic._send_chat(self, raw, auto_shot)
## 先发主接口（Agnes），失败后由 _on_chat_done 自动切 DeepSeek 备用
func _request_chat(body: Dictionary, has_pic: bool, auto_shot: bool)-> void: NiuChatLogic._request_chat(self, body, has_pic, auto_shot)
func _try_chat_fallback(reason: String)-> bool: return NiuChatLogic._try_chat_fallback(self, reason)
func _on_chat_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuHandlers._on_chat_done(self, result, code, _headers, body)
func _is_draw_command(text: String)-> bool: return NiuAppMisc._is_draw_command(self, text)
func _draw_prompt_of(text: String)-> String: return NiuAppMisc._draw_prompt_of(self, text)
func _start_draw_prompt()-> void: NiuAppMisc._start_draw_prompt(self)
func _generate_image(prompt: String, sticker_mode := false, auto_mode := false)-> void: NiuAiLogic._generate_image(self, prompt, sticker_mode, auto_mode)
func _on_gen_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuHandlers._on_gen_done(self, result, code, _headers, body)
func _api_error_text(txt: String)-> String: return NiuAiLogic._api_error_text(self, txt)
func _download_generated_image(url: String)-> void: NiuAiLogic._download_generated_image(self, url)
func _on_gen_downloaded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray)-> void: NiuHandlers._on_gen_downloaded(self, result, code, _headers, body)
func _finish_image_b64(b64: String)-> void: NiuAiLogic._finish_image_b64(self, b64)
func _finish_image_buffer(buf: PackedByteArray)-> void: NiuAiLogic._finish_image_buffer(self, buf)
## 表情包只保留一张 240px 缩略图，并把从边缘连通的浅色底抠掉，
## 这样聊天里看到的是小牛本体，而不是一张带白方框的图片。
func _make_sticker_thumb(src: Image)-> Image: return NiuResources.make_sticker_thumb(src)
func _finish_image_ok(img: Image)-> void: NiuAiLogic._finish_image_ok(self, img)
func _make_thumb_path(img: Image, full_path: String, max_side: int)-> String: return NiuResources.make_thumb(img, full_path, max_side)
func _finish_image_error(msg: String)-> void: NiuAiLogic._finish_image_error(self, msg)
## 让牛牛自己挑一张表情包；auto=true 时失败不往聊天里刷屏
func _request_sticker(auto := false)-> void: NiuChatLogic._request_sticker(self, auto)
func _pick_sticker_prompt() -> String: return NiuChatLogic._pick_sticker_prompt(self)
func _manual_sticker()-> void: NiuChatLogic._manual_sticker(self)
func _tick_stickers(delta: float)-> void: NiuChatLogic._tick_stickers(self, delta)
func _maybe_chat_sticker()-> void: NiuChatLogic._maybe_chat_sticker(self)
func _sticker_write_tags(path: String, tags: Array)-> void: NiuChatLogic._sticker_write_tags(path, tags)
func _sticker_tags_from_text(text: String)-> Array: return NiuChatLogic._sticker_tags_from_text(text)
func _pick_context_sticker(text := "")-> String: return NiuChatLogic._pick_sticker_for_context(self, text)
func _sticker_interval_text()-> String: return NiuChatLogic._sticker_interval_text(self)
func _toggle_sticker_auto()-> void: NiuChatLogic._toggle_sticker_auto(self)
func _cycle_sticker_interval()-> void: NiuChatLogic._cycle_sticker_interval(self)
# ── 偷偷看一眼主人在干嘛（截屏留档 + 读前台窗口标题）─────────
var peek_on := true
var peek_cd := 3600.0
var peek_busy := false
var peek_watch := 0.0
var peek_http: HTTPRequest
var peek_fail := 0                  # 连续失败次数，太多就先歇一会儿
var peek_fp := ""                   # 上一张画面的粗指纹，画面没变就不打扰
var peek_at := 0.0                  # 上次真看的时间
var peek_using_fallback := false
var peek_req_body: Dictionary = {}
## 截屏留档放哪：F 盘的桌宠目录
func _peek_dir()-> String: return NiuAiLogic._peek_dir(self)
## 注意：收结果这段【不能】被 chat_open / chat_busy 这些门禁挡住，
## 否则偷看途中一开聊天，peek_busy 就永远卡住、功能死掉（之前踩过）。
func _tick_peek(delta: float)-> void: NiuAiLogic._tick_peek(self, delta)
## 想立刻看一眼（聊天里说"看看我在干嘛"、或点菜单）都走这里
func _peek_now()-> void: NiuAiLogic._peek_now(self)
func _peek_backoff()-> void: NiuAiLogic._peek_backoff(self)
func _peek_start()-> void: NiuAiLogic._peek_start(self)
func _try_peek_fallback(reason: String)-> bool: return NiuAiLogic._try_peek_fallback(self, reason)
## 16×9 灰度当指纹：同一张桌面算出来一样，换界面/放视频才变
func _peek_fp(img: Image)-> String: return NiuAiLogic._peek_fp(self, img)
func _on_peek_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray)-> void: NiuHandlers._on_peek_done(self, result, code, _h, body)
# ── 踩尘（画在 UI 层，稳、不遮挡模型） ──────────────────────
func _puff(at_x: float)-> void: NiuAppMisc._puff(self, at_x)
# ── 配置 ───────────────────────────────────────────────────
var cfg_dirty := false
var dbg_focus := ""
var dbg_act := false
var cfg_timer := 0.0
## 所有本机数据统一放 F 盘；旧版 C 盘 user:// 里的数据只做一次迁移
func _ensure_data_dir()-> void: NiuAppMisc._ensure_data_dir(self)
## 标脏 + 0.5 秒后统一落盘：拖滑块/连点开关时不会每一下都写磁盘
func _save_cfg()-> void: NiuAppMisc._save_cfg(self)
func _save_cfg_now()-> void: NiuAppMisc._save_cfg_now(self)
func _load_cfg()-> void: NiuAppMisc._load_cfg(self)
# ── Meshy 解密：牛牛里的模型转换面板 ───────────────────────
func _meshy_home()-> String: return NiuAiLogic._meshy_home(self)
func _meshy_node_path() -> String: return NiuAiLogic._meshy_node_path(self)
func _meshy_decrypt_script() -> String: return NiuAiLogic._meshy_decrypt_script(self)
func _meshy_blend_script() -> String: return NiuAiLogic._meshy_blend_script(self)
func _meshy_blender_path()-> String: return NiuAiLogic._meshy_blender_path(self)
func _meshy_size_text(path: String)-> String: return NiuAiLogic._meshy_size_text(self, path)
func _meshy_tail(lines: Array, max_lines := 24)-> String: return NiuAiLogic._meshy_tail(self, lines, max_lines)
func _meshy_mode_index()-> int: return NiuAiLogic._meshy_mode_index(self)
func _style_meshy_line(le: LineEdit)-> void: NiuUiStyle._style_meshy_line(self, le)
func _build_meshy_ui()-> void: NiuMeshyUi.build(self)
func _on_files_dropped(files: PackedStringArray)-> void: NiuHandlers._on_files_dropped(self, files)
func _center_meshy_win()-> void: NiuAiLogic._center_meshy_win(self)
func _open_meshy_tool(path := "")-> void: NiuAiLogic._open_meshy_tool(self, path)
func _set_meshy_file(path: String)-> void: NiuAiLogic._set_meshy_file(self, path)
func _on_meshy_file_text_changed(text: String)-> void: NiuHandlers._on_meshy_file_text_changed(self, text)
func _pick_meshy_file()-> void: NiuAiLogic._pick_meshy_file(self)
func _on_meshy_file_selected(path: String)-> void: NiuHandlers._on_meshy_file_selected(self, path)
func _pick_meshy_outdir()-> void: NiuAiLogic._pick_meshy_outdir(self)
func _on_meshy_dir_selected(path: String)-> void: NiuHandlers._on_meshy_dir_selected(self, path)
func _on_meshy_mode_changed(index: int)-> void: NiuHandlers._on_meshy_mode_changed(self, index)
func _sync_meshy_render_enabled()-> void: NiuAppMisc._sync_meshy_render_enabled(self)
func _meshy_set_status(text: String, color: Color)-> void: NiuAiLogic._meshy_set_status(self, text, color)
func _meshy_log_line(text: String)-> void: NiuAiLogic._meshy_log_line(self, text)
func _start_meshy()-> void: NiuAiLogic._start_meshy(self)
func _meshy_worker(file_path: String, outdir: String, mode: String, render_preview: bool, node_exe: String, decrypt_script: String, blend_script: String, blender: String)-> void: NiuAiLogic._meshy_worker(self, file_path, outdir, mode, render_preview, node_exe, decrypt_script, blend_script, blender)
func _on_meshy_job_done(ok: bool, log_text: String, glb_path: String, blend_path: String, preview_path: String, outdir: String)-> void: NiuHandlers._on_meshy_job_done(self, ok, log_text, glb_path, blend_path, preview_path, outdir)
func _open_meshy_outdir()-> void: NiuAiLogic._open_meshy_outdir(self)
func _open_meshy_blend()-> void: NiuAiLogic._open_meshy_blend(self)
# ── 成组搬运时被误删的入口，补回（2026-12-06）─────────────
func _apply_menu_language()-> void: NiuBehavior._apply_menu_language(self)
func _refresh_menu_text()-> void: NiuBehavior._refresh_menu_text(self)
func _toggle_sleep()-> void: NiuBehavior._toggle_sleep(self)
func _pop_hearts(n: int)-> void: NiuAnimLogic._pop_hearts(self, n)
func _float_zzz()-> void: NiuAppMisc._float_zzz(self)
func _draw_bubble(text: String, _duration: float = 0.0)-> void: NiuChatLogic._draw_bubble(self, text, _duration)
func _clear_chat_pic()-> void: NiuChatLogic._clear_chat_pic(self)
func _set_chat_pic(pic: Image)-> void: NiuChatLogic._set_chat_pic(self, pic)
func _toggle_lyrics()-> void: NiuMusicLogic._toggle_lyrics(self)
# ── Agent 工具分发（模型 JSON 动作）───────────────────────
func _on_ai_tool_call(action: String, args: Dictionary)-> void: NiuToolDispatcher._on_ai_tool_call(self, action, args)
func _run_python_script(script_name: String)-> bool: return NiuToolDispatcher._run_python_script(self, script_name)
func _on_trigger_ai_request(prompt: String)-> void: NiuChatLogic._on_trigger_ai_request(self, prompt)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		app_active = false
		_save_cfg_now()
		var aff = get_node_or_null("Affection")
		if aff != null and aff.has_method("save"):
			aff.save()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		app_active = true
# ── 自测：-- --shot=xx.png --pose=walk --delay=2 ─────────────
func _debug_walk(d: int)-> void: NiuBehavior._debug_walk(self, d)
## 自测：在脸前铺一层红点，标定眼睛的 3D 坐标
func _debug_dots()-> void: NiuAppMisc._debug_dots(self)
func _debug_bilitest()-> void: NiuAppMisc._debug_bilitest(self)
func _debug_biliplay()-> void: NiuBehavior._debug_biliplay(self)
## 自测用：点列表最后一首（一般是酷我补漏的那批），验证酷我链路
func _debug_kuwoplay()-> void: NiuBehavior._debug_kuwoplay(self)
## 自测用：聊天带图（走视觉模型），图用现成截图
func _debug_chatpic()-> void: NiuChatLogic._debug_chatpic(self)
## 自测用：把摇头幅度放大，方便一眼看出到底动没动
func _debug_bobbig()-> void: NiuAnimLogic._debug_bobbig(self)
## 自测用：本地曲库里点一首（优先点名字还是 B站 BV 号的那种）
func _debug_locplay()-> void: NiuBehavior._debug_locplay(self)
## 自测用：放一首有歌词的歌 + 打开歌词窗
func _debug_setend()-> void: NiuAppMisc._debug_setend(self)
func _debug_chatlyr()-> void: NiuChatLogic._debug_chatlyr(self)
## 自测用：切皮肤看效果
func _debug_theme(t: float)-> void: NiuAppMisc._debug_theme(self, t)
func _debug_skin(name: String)-> void: NiuAppMisc._debug_skin(self, name)
## 自测用：开历史抽屉
func _debug_hist()-> void: NiuChatLogic._debug_hist(self)
## 自测用：偏好记忆提取
func _debug_mem()-> void: NiuAppMisc._debug_mem(self)
## 自测用：偷看时说的话
func _debug_peek()-> void: NiuAiLogic._debug_peek(self)
## 自测用：点歌链路。照着聊天记录复现："给我放退后听" → "退后" → "我要听退后"
func _debug_songtest()-> void: NiuMusicLogic._debug_songtest(self)
func _debug_lyr()-> void: NiuAppMisc._debug_lyr(self)
## 自测用：本地曲库
func _debug_locallib()-> void: NiuAppMisc._debug_locallib(self)
## 自测用：强制开唱歌摇头，把脖子骨骼的实际欧拉角打出来（看有没有被动画顶掉）
func _debug_bob()-> void: NiuAnimLogic._debug_bob(self)
## 自测用：搜歌 → 看列表 → 下载第一首 → 切到本地曲库
func _debug_mflow()-> void: NiuAppMisc._debug_mflow(self)
## 自测用：搜歌 → 点第一首的「存」，看面板会不会被状态文字撑变形
func _debug_dl()-> void: NiuAppMisc._debug_dl(self)
func _debug_run()-> void: NiuDebugRun.run(self)
