extends Node
## 数据目录解析：首次启动把旧的 F 盘 data 复制到 user://data。
## 之后所有运行时读写都走 user://，不再把用户数据绑死在项目盘符上。
## 保留旧目录不删除，方便回滚。

const LEGACY_DIR := "F:/新建游戏项目/data"
const USER_DIR := "user://data"

var data_dir := ""
var sticker_dir := ""
var generated_dir := ""
var peek_dir := ""
var cfg_path := ""
var chat_path := ""
var memory_path := ""
var alive_path := ""

func _ready() -> void:
	data_dir = ProjectSettings.globalize_path(USER_DIR)
	sticker_dir = data_dir.path_join("stickers")
	generated_dir = data_dir.path_join("generated")
	peek_dir = data_dir.path_join("peek")
	cfg_path = data_dir.path_join("pet.cfg")
	chat_path = data_dir.path_join("chat_log.jsonl")
	memory_path = data_dir.path_join("pet_memory.json")
	alive_path = data_dir.path_join("pet.alive")
	DirAccess.make_dir_recursive_absolute(data_dir)
	DirAccess.make_dir_recursive_absolute(sticker_dir)
	DirAccess.make_dir_recursive_absolute(generated_dir)
	DirAccess.make_dir_recursive_absolute(peek_dir)
	_migrate_legacy()
	EventBus.data_dir_ready.emit(data_dir)

func _migrate_legacy() -> void:
	if FileAccess.file_exists(cfg_path):
		return
	if not DirAccess.dir_exists_absolute(LEGACY_DIR):
		return
	_copy_tree(LEGACY_DIR, data_dir)
	print("[数据] 已从旧目录迁移到 ", data_dir)

func _copy_tree(src: String, dst: String) -> void:
	if not DirAccess.dir_exists_absolute(src):
		return
	DirAccess.make_dir_recursive_absolute(dst)
	var d := DirAccess.open(src)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".import"):
			continue
		var to := dst.path_join(f)
		if FileAccess.file_exists(to):
			continue
		var err := DirAccess.copy_absolute(src.path_join(f), to)
		if err != OK:
			push_warning("[数据] 迁移失败 " + f + " err=" + str(err))
	for sub in d.get_directories():
		_copy_tree(src.path_join(sub), dst.path_join(sub))

func abs_path(relative: String) -> String:
	if relative.begins_with("user://"):
		return ProjectSettings.globalize_path(relative)
	return relative
