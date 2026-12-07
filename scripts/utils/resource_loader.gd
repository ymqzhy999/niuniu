extends RefCounted
## 资源加载、缩略图、表情包抠图/裁剪。
## 纯函数模块：不保存节点状态，主控制器只需要把 Image 交给它。

static func make_thumb(src: Image, full_path: String, max_side: int) -> String:
	if src == null or src.is_empty() or full_path == "":
		return ""
	var dir := full_path.get_base_dir() + "/thumbs"
	DirAccess.make_dir_recursive_absolute(dir)
	var out := dir + "/" + full_path.get_file().get_basename() + "_thumb.png"
	var t: Image = src.duplicate()
	var w := maxi(1, t.get_width())
	var h := maxi(1, t.get_height())
	var sc := minf(1.0, float(max_side) / float(maxi(w, h)))
	if sc < 1.0:
		t.resize(maxi(1, int(w * sc)), maxi(1, int(h * sc)), Image.INTERPOLATE_LANCZOS)
	if t.save_png(out) != OK:
		return ""
	return out

static func make_sticker_thumb(src: Image) -> Image:
	if src == null or src.is_empty():
		return null
	var img: Image = src.duplicate()
	var w := maxi(1, img.get_width())
	var h := maxi(1, img.get_height())
	var sc := minf(1.0, 240.0 / float(maxi(w, h)))
	if sc < 1.0:
		img.resize(maxi(1, int(w * sc)), maxi(1, int(h * sc)), Image.INTERPOLATE_LANCZOS)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	w = img.get_width()
	h = img.get_height()

	# 取四边平均色作为底色；AI 表情包的浅色背景通常是单色/轻微渐变。
	var bsum := Color(0, 0, 0, 0)
	var bn := 0
	for x in w:
		bsum += img.get_pixel(x, 0)
		bsum += img.get_pixel(x, h - 1)
		bn += 2
	for y in h:
		bsum += img.get_pixel(0, y)
		bsum += img.get_pixel(w - 1, y)
		bn += 2
	if bn == 0:
		return img
	var bg := Color(bsum.r / bn, bsum.g / bn, bsum.b / bn, 1.0)

	# 只从画面边缘向内抠，保留小牛身体内部的奶油色；容差能吃掉旧版白描边。
	var seen := PackedByteArray()
	seen.resize(w * h)
	var q: Array[Vector2i] = []
	for x in w:
		q.append(Vector2i(x, 0))
		q.append(Vector2i(x, h - 1))
	for y in h:
		q.append(Vector2i(0, y))
		q.append(Vector2i(w - 1, y))
	var tol := 48.0 / 255.0
	while q.size() > 0:
		var pt: Vector2i = q.pop_back()
		var x := pt.x
		var y := pt.y
		if x < 0 or y < 0 or x >= w or y >= h:
			continue
		var idx := y * w + x
		if seen[idx] != 0:
			continue
		seen[idx] = 1
		var c: Color = img.get_pixel(x, y)
		var diff := absf(c.r - bg.r) + absf(c.g - bg.g) + absf(c.b - bg.b)
		if diff > tol * 3.0:
			continue
		img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
		q.append(Vector2i(x + 1, y))
		q.append(Vector2i(x - 1, y))
		q.append(Vector2i(x, y + 1))
		q.append(Vector2i(x, y - 1))

	# 裁掉透明边，只留一点呼吸空间；聊天里就是一颗没有方框的贴纸。
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.03:
				minx = mini(minx, x)
				miny = mini(miny, y)
				maxx = maxi(maxx, x)
				maxy = maxi(maxy, y)
	if maxx < minx or maxy < miny:
		return img
	var cw := maxx - minx + 1
	var ch := maxy - miny + 1
	var pad := 6
	var out := Image.create(cw + pad * 2, ch + pad * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(img, Rect2i(minx, miny, cw, ch), Vector2i(pad, pad))
	return out

static func load_texture(path: String) -> Texture2D:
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
