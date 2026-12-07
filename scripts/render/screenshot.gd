extends RefCounted
## 截图工具：只负责从 Viewport 取图并落盘。

static func save_viewport(vp: Viewport, path: String) -> Image:
	if vp == null or path == "":
		return null
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty():
		return null
	if img.save_png(path) != OK:
		return null
	return img
