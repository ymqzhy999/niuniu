extends Node

## 本地图片收藏夹。图片只存在 user://data/gallery/，不上传。
## 牛牛可以“看”这里的图：聊天里把图片设为待发送图，走现有视觉请求。

const DIR := "user://data/gallery"
const STICKER_DIR := "user://data/stickers"


func setup(_owner) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_DIR))


func files() -> Array:
	var out: Array = []
	var d := DirAccess.open(ProjectSettings.globalize_path(DIR))
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and _is_image(f):
			out.append({"name": f.get_basename(), "file": f, "path": ProjectSettings.globalize_path(DIR).path_join(f)})
		f = d.get_next()
	d.list_dir_end()
	out.sort_custom(func(a, b): return str(a["file"]) > str(b["file"]))
	return out


func add_image(img: Image, base_name := "") -> String:
	if img == null or img.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var n := base_name.strip_edges()
	if n == "":
		n = "niuniu_" + str(Time.get_unix_time_from_system()).replace(".", "")
	n = n.replace("/", "_").replace("\\", "_")
	var path := ProjectSettings.globalize_path(DIR).path_join(n + ".png")
	img.save_png(path)
	return path


func add_file(path: String) -> String:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return ""
	# Android SAF 给的是 content:// URI，get_file() 会带 %2F 编码和超长路径；
	# 收藏夹里统一用短名字，避免聊天预览显示成 URL。
	return add_image(img, "gallery_" + str(Time.get_unix_time_from_system()).replace(".", ""))


func remove_file(path: String) -> bool:
	if path == "" or not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK


func make_sticker(path: String) -> String:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return ""
	# 表情包输出成方形 512，保留原图比例，加一圈纸边。
	var side := 512
	var scale := minf(float(side) / float(maxi(1, img.get_width())), float(side) / float(maxi(1, img.get_height())))
	var nw := maxi(1, int(round(img.get_width() * scale)))
	var nh := maxi(1, int(round(img.get_height() * scale)))
	img.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(side, side, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#FFFBF2"))
	canvas.blend_rect(img, Rect2i(0, 0, nw, nh), Vector2i((side - nw) / 2, (side - nh) / 2))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_DIR))
	var out := ProjectSettings.globalize_path(STICKER_DIR).path_join("gallery_" + str(Time.get_unix_time_from_system()).replace(".", "") + ".png")
	canvas.save_png(out)
	return out


func _is_image(f: String) -> bool:
	var l := f.to_lower()
	return l.ends_with(".png") or l.ends_with(".jpg") or l.ends_with(".jpeg") or l.ends_with(".webp")
