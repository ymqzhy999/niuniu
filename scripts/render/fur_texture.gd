extends RefCounted
## 贴图加载：支持 res:// 与绝对路径，统一返回 ImageTexture。

static func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if path.begins_with("res://"):
		if not FileAccess.file_exists(path):
			return null
		var bytes := FileAccess.get_file_as_bytes(path)
		var img2 := Image.new()
		if img2.load_png_from_buffer(bytes) != OK:
			return null
		return ImageTexture.create_from_image(img2)
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)
