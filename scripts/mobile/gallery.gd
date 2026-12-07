extends Node

## 本地图片收藏夹。图片只存在 user://data/gallery/，不上传。
## 牛牛可以“看”这里的图：聊天里把图片设为待发送图，走现有视觉请求。

const DIR := "user://data/gallery"
const STICKER_DIR := "user://data/stickers"
const THUMB_DIR := "user://data/gallery_thumbs"
const STICKER_THUMB_DIR := "user://data/sticker_thumbs"
const THUMB_MAX := 320
const STICKER_THUMB_MAX := 160

# 所有图片解码/缩放/保存都放到这个后台线程。主线程只收结果、贴图。
var _job_mutex := Mutex.new()
var _job_wake := Semaphore.new()
var _jobs: Array = []
var _results: Array = []
var _thumb_queued: Dictionary = {}
var _job_thread: Thread
var _job_stop := false
var _job_seq := 0


func setup(_owner) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(THUMB_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_THUMB_DIR))
	_strip_existing_paper_frames()
	_job_thread = Thread.new()
	_job_thread.start(Callable(self, "_worker_loop"))


func _exit_tree() -> void:
	_job_stop = true
	_job_wake.post()
	if _job_thread != null and _job_thread.is_started():
		_job_thread.wait_to_finish()


func _worker_loop() -> void:
	while not _job_stop:
		_job_wake.wait()
		while not _job_stop:
			_job_mutex.lock()
			if _jobs.is_empty():
				_job_mutex.unlock()
				break
			var job: Dictionary = _jobs.pop_front()
			_job_mutex.unlock()
			var result: Dictionary = _run_job(job)
			_job_mutex.lock()
			_results.append(result)
			_job_mutex.unlock()


func submit_job(kind: String, path: String, meta: Dictionary = {}) -> int:
	_job_seq += 1
	var job := {"id": _job_seq, "kind": kind, "path": path, "meta": meta.duplicate()}
	_job_mutex.lock()
	_jobs.append(job)
	_job_mutex.unlock()
	_job_wake.post()
	return _job_seq


func pending_jobs() -> int:
	_job_mutex.lock()
	var n := _jobs.size() + _results.size()
	_job_mutex.unlock()
	return n


func poll_results() -> Array:
	var out: Array = []
	_job_mutex.lock()
	out = _results.duplicate()
	_results.clear()
	for r in out:
		var kind := str(r.get("kind", ""))
		var meta: Dictionary = r.get("meta", {})
		if kind == "thumb_backfill":
			_thumb_queued.erase(str(meta.get("path", "")))
		elif kind == "sticker_thumb":
			_thumb_queued.erase(str(meta.get("path", "")))
	_job_mutex.unlock()
	return out


func _run_job(job: Dictionary) -> Dictionary:
	var kind := str(job.get("kind", ""))
	var src := str(job.get("path", ""))
	var meta: Dictionary = job.get("meta", {})
	var res := {"id": int(job.get("id", 0)), "kind": kind, "ok": false, "path": "", "thumb": "", "error": "", "meta": meta}
	if kind == "gallery_add":
		var img := load_image_path(src, 0)
		if img == null or img.is_empty():
			res["error"] = "unreadable"
			return res
		var base := "gallery_%s_%d" % [str(Time.get_unix_time_from_system()).replace(".", ""), int(job.get("id", 0))]
		var out := ProjectSettings.globalize_path(DIR).path_join(base + ".png")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
		if img.save_png(out) != OK:
			res["error"] = "save_failed"
			return res
		_write_thumb(base, img)
		res["ok"] = true
		res["path"] = out
		res["thumb"] = thumb_path(out)
		return res
	if kind == "sticker_upload" or kind == "sticker_cutout":
		var img2 := load_image_path(src, 0)
		if img2 == null or img2.is_empty():
			res["error"] = "unreadable"
			return res
		if kind == "sticker_cutout":
			img2 = _prepare_sticker_subject(img2)
		if img2 == null or img2.is_empty():
			res["error"] = "cutout_failed"
			return res
		if img2.get_format() != Image.FORMAT_RGBA8:
			img2.convert(Image.FORMAT_RGBA8)
		var max_side := 512
		if maxi(img2.get_width(), img2.get_height()) > max_side:
			var k := float(max_side) / float(maxi(img2.get_width(), img2.get_height()))
			img2.resize(maxi(1, int(round(img2.get_width() * k))), maxi(1, int(round(img2.get_height() * k))), Image.INTERPOLATE_LANCZOS)
		var prefix := "upload_" if kind == "sticker_upload" else "gallery_"
		var out2 := ProjectSettings.globalize_path(STICKER_DIR).path_join(prefix + str(Time.get_unix_time_from_system()).replace(".", "") + "_%d.png" % int(job.get("id", 0)))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_DIR))
		if img2.save_png(out2) != OK:
			res["error"] = "save_failed"
			return res
		_write_sticker_thumb(out2, img2)
		res["ok"] = true
		res["path"] = out2
		res["thumb"] = sticker_thumb_path(out2)
		return res
	if kind == "thumb_backfill":
		var img3 := load_image_path(src, 0)
		if img3 == null or img3.is_empty():
			res["error"] = "unreadable"
			return res
		_write_thumb(src.get_file().get_basename(), img3)
		res["ok"] = true
		res["path"] = src
		res["thumb"] = thumb_path(src)
		return res
	if kind == "sticker_thumb":
		var img4 := load_image_path(src, 0)
		if img4 == null or img4.is_empty():
			res["error"] = "unreadable"
			return res
		_write_sticker_thumb(src, img4)
		res["ok"] = true
		res["path"] = src
		res["thumb"] = sticker_thumb_path(src)
		return res
	res["error"] = "unknown_kind"
	return res


func thumb_path(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var out := ProjectSettings.globalize_path(THUMB_DIR).path_join(path.get_file().get_basename() + ".png")
	return out if FileAccess.file_exists(out) else ""


func sticker_thumb_path(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var out := ProjectSettings.globalize_path(STICKER_THUMB_DIR).path_join(path.get_file().get_basename() + ".png")
	return out if FileAccess.file_exists(out) else ""


func queue_thumb(path: String) -> void:
	if path == "" or thumb_path(path) != "" or _thumb_queued.has(path):
		return
	_thumb_queued[path] = true
	submit_job("thumb_backfill", path, {"path": path})


func queue_sticker_thumb(path: String) -> void:
	if path == "" or sticker_thumb_path(path) != "" or _thumb_queued.has(path):
		return
	_thumb_queued[path] = true
	submit_job("sticker_thumb", path, {"path": path})


func _write_sticker_thumb(path: String, img: Image) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_THUMB_DIR))
	var tw := maxi(1, img.get_width())
	var th := maxi(1, img.get_height())
	var scale := minf(1.0, float(STICKER_THUMB_MAX) / float(maxi(tw, th)))
	var thumb: Image = img.duplicate() as Image
	if scale < 1.0:
		thumb.resize(maxi(1, int(round(tw * scale))), maxi(1, int(round(th * scale))), Image.INTERPOLATE_BILINEAR)
	thumb.save_png(ProjectSettings.globalize_path(STICKER_THUMB_DIR).path_join(path.get_file().get_basename() + ".png"))


func sticker_files() -> Array:
	var out: Array = []
	var dir := ProjectSettings.globalize_path(STICKER_DIR)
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
	_write_thumb(n, img)
	return path


func thumb_for(path: String) -> String:
	if path == "" or not FileAccess.file_exists(path):
		return path
	var base := path.get_file().get_basename()
	var out := ProjectSettings.globalize_path(THUMB_DIR).path_join(base + ".png")
	if FileAccess.file_exists(out):
		return out
	var img := load_image_path(path, 0)
	if img == null or img.is_empty():
		return path
	_write_thumb(base, img, out)
	return out if FileAccess.file_exists(out) else path


func _write_thumb(base: String, img: Image, out_path := "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(THUMB_DIR))
	var out := out_path
	if out == "":
		out = ProjectSettings.globalize_path(THUMB_DIR).path_join(base + ".png")
	var tw := maxi(1, img.get_width())
	var th := maxi(1, img.get_height())
	var scale := minf(1.0, float(THUMB_MAX) / float(maxi(tw, th)))
	var nw := maxi(1, int(round(tw * scale)))
	var nh := maxi(1, int(round(th * scale)))
	var thumb: Image = img.duplicate() as Image
	if scale < 1.0:
		thumb.resize(nw, nh, Image.INTERPOLATE_BILINEAR)
	thumb.save_png(out)


func add_file(path: String) -> String:
	var img := load_image_path(path, 0)
	if img == null or img.is_empty():
		return ""
	# Android SAF 给的是 content:// URI，get_file() 会带 %2F 编码和超长路径；
	# 收藏夹里统一用短名字，避免聊天预览显示成 URL。
	return add_image(img, "gallery_" + str(Time.get_unix_time_from_system()).replace(".", ""))


func load_image_path(path: String, max_side := 0) -> Image:
	# content:// 走字节流解码；普通文件仍用 Image.load_from_file。
	var img: Image = null
	if path.begins_with("content://") or path.contains("%2F"):
		var bytes := FileAccess.get_file_as_bytes(path)
		if not bytes.is_empty():
			img = Image.new()
			var ok := false
			var e1 := img.load_png_from_buffer(bytes)
			if e1 == OK and not img.is_empty():
				ok = true
			else:
				var e2 := img.load_jpg_from_buffer(bytes)
				if e2 == OK and not img.is_empty():
					ok = true
				else:
					var e3 := img.load_webp_from_buffer(bytes)
					ok = e3 == OK and not img.is_empty()
			if not ok:
				img = null
	if img == null:
		img = Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	if max_side > 0 and maxi(img.get_width(), img.get_height()) > max_side:
		var k := float(max_side) / float(maxi(img.get_width(), img.get_height()))
		img.resize(maxi(1, int(round(img.get_width() * k))), maxi(1, int(round(img.get_height() * k))), Image.INTERPOLATE_BILINEAR)
	return img


func remove_file(path: String) -> bool:
	if path == "" or not FileAccess.file_exists(path):
		return false
	var thumb := ProjectSettings.globalize_path(THUMB_DIR).path_join(path.get_file().get_basename() + ".png")
	if FileAccess.file_exists(thumb):
		DirAccess.remove_absolute(thumb)
	return DirAccess.remove_absolute(path) == OK


func make_sticker(path: String, cutout := true) -> String:
	var img := load_image_path(path, 0)
	if img == null or img.is_empty():
		return ""
	if cutout:
		img = _prepare_sticker_subject(img)
	if img == null or img.is_empty():
		return ""
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	# 表情直接以透明底落在聊天里：不再套白纸方框/纸边，发出去就是一张裸贴图。
	# 复杂背景回退整图时也只保留原图矩形，不再额外加纸卡。
	var max_side := 512
	var w := img.get_width()
	var h := img.get_height()
	if maxi(w, h) > max_side:
		var k := float(max_side) / float(maxi(w, h))
		img.resize(maxi(1, int(round(w * k))), maxi(1, int(round(h * k))), Image.INTERPOLATE_LANCZOS)
		w = img.get_width()
		h = img.get_height()
	var pad := 8
	var canvas := Image.create(w + pad * 2, h + pad * 2, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(pad, pad))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STICKER_DIR))
	var out := ProjectSettings.globalize_path(STICKER_DIR).path_join("gallery_" + str(Time.get_unix_time_from_system()).replace(".", "") + ".png")
	canvas.save_png(out)
	return out


func _strip_existing_paper_frames() -> void:
	# v4.1.4 及以前用户做的表情是 512 白纸方卡。v4.1.5 起统一去掉纸边，
	# 但保留原图主体；下次打开会自动迁移，避免聊天里继续顶着白框。
	var dir := ProjectSettings.globalize_path(STICKER_DIR)
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.to_lower().ends_with(".png"):
			strip_paper_frame(dir.path_join(f))
		f = d.get_next()
	d.list_dir_end()


func strip_paper_frame(path: String) -> bool:
	if path == "" or not FileAccess.file_exists(path):
		return false
	var img := load_image_path(path, 0)
	if img == null or img.is_empty():
		return false
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	if w < 8 or h < 8:
		return false
	var corner := img.get_pixel(0, 0)
	if corner.a < 0.8 or not _is_paper_pixel(corner):
		return false
	var removed := _flood_paper_frame(img)
	if removed < 0.02:
		return false
	var used := _used_rect(img)
	if used.size.x < 2 or used.size.y < 2:
		return false
	var out := _crop_with_pad(img, used)
	if out == null or out.is_empty():
		return false
	# 保留同样文件名，旧聊天记录里的路径继续有效。
	return out.save_png(path) == OK


func _is_paper_pixel(c: Color) -> bool:
	if c.a < 0.8:
		return false
	var paper := Color("#FFFBF2")
	var edge := Color("#E4D9C4")
	var dp := maxf(absf(c.r - paper.r), maxf(absf(c.g - paper.g), absf(c.b - paper.b)))
	var de := maxf(absf(c.r - edge.r), maxf(absf(c.g - edge.g), absf(c.b - edge.b)))
	return dp <= 0.055 or de <= 0.04


func _flood_paper_frame(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in range(w):
		for y in [0, h - 1]:
			var idx: int = y * w + x
			if seen[idx] == 0 and _is_paper_pixel(img.get_pixel(x, y)):
				seen[idx] = 1
				stack.append(idx)
	for y in range(h):
		for x in [0, w - 1]:
			var idx: int = y * w + x
			if seen[idx] == 0 and _is_paper_pixel(img.get_pixel(x, y)):
				seen[idx] = 1
				stack.append(idx)
	var removed := 0
	while stack.size() > 0:
		var idx := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		var x := idx % w
		var y := int(idx / float(w))
		var c := img.get_pixel(x, y)
		c.a = 0.0
		img.set_pixel(x, y, c)
		removed += 1
		for nb in [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]]:
			var nx: int = nb[0]
			var ny: int = nb[1]
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni := ny * w + nx
			if seen[ni] == 0 and _is_paper_pixel(img.get_pixel(nx, ny)):
				seen[ni] = 1
				stack.append(ni)
	return float(removed) / float(w * h)


func _prepare_sticker_subject(src: Image) -> Image:
	# 先缩到 512 再处理：手机相册原图可能 4000px，直接逐像素扫会卡。
	var img: Image = src.duplicate() as Image
	var w := img.get_width()
	var h := img.get_height()
	if maxi(w, h) > 512:
		var k := 512.0 / float(maxi(w, h))
		img.resize(maxi(1, int(round(w * k))), maxi(1, int(round(h * k))), Image.INTERPOLATE_BILINEAR)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	w = img.get_width()
	h = img.get_height()
	var used := _used_rect(img)
	# 原图本身已经带透明背景：裁掉空白就行，不再猜背景色。
	if used.size.x * used.size.y < int(w * h * 0.95):
		return _crop_with_pad(img, used)
	var bg := _corner_background(img)
	if bg.a <= 0.01:
		return img
	# 只对白墙/浅色纯底做抠图。草地、夜景这种深色或高饱和背景直接回退整图，
	# 否则颜色泛洪会把牛牛的深色耳朵/身体一起吃掉。
	var bmax := maxf(bg.r, maxf(bg.g, bg.b))
	var bmin := minf(bg.r, minf(bg.g, bg.b))
	var sat := (bmax - bmin) / maxf(bmax, 0.001)
	if bmax < 0.62 or sat > 0.16:
		return img
	var cut := _flood_background(img, bg, 0.14)
	if cut < 0.02 or cut > 0.90:
		return img
	used = _used_rect(img)
	if used.size.x < 2 or used.size.y < 2:
		return img
	return _crop_with_pad(img, used)


func _crop_with_pad(img: Image, used: Rect2i) -> Image:
	var pad := 6
	var w := img.get_width()
	var h := img.get_height()
	var x0 := maxi(0, used.position.x - pad)
	var y0 := maxi(0, used.position.y - pad)
	var x1 := mini(w, used.position.x + used.size.x + pad)
	var y1 := mini(h, used.position.y + used.size.y + pad)
	return img.get_region(Rect2i(x0, y0, x1 - x0, y1 - y0))


func _corner_background(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var n := mini(12, mini(w, h))
	var pts := [Vector2i(0, 0), Vector2i(w - n, 0), Vector2i(0, h - n), Vector2i(w - n, h - n)]
	var cols: Array = []
	for pt in pts:
		var acc := Color(0, 0, 0, 0)
		var count := 0
		for y in range(pt.y, pt.y + n):
			for x in range(pt.x, pt.x + n):
				acc += img.get_pixel(x, y)
				count += 1
		cols.append(acc / float(maxi(1, count)))
	var avg := Color(0, 0, 0, 0)
	for c in cols:
		avg += c
	avg = avg / float(cols.size())
	var spread := 0.0
	for c in cols:
		spread = maxf(spread, maxf(abs(c.r - avg.r), maxf(abs(c.g - avg.g), abs(c.b - avg.b))))
	if spread > 0.24:
		# 四角颜色差异大，说明不是纯色棚拍/白底图，贸然抠图会吃掉主体。
		return Color(0, 0, 0, 0)
	avg.a = 1.0
	return avg


func _flood_background(img: Image, bg: Color, tol: float) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack := PackedInt32Array()
	for x in range(w):
		for y in [0, h - 1]:
			var idx: int = y * w + x
			if seen[idx] == 0 and _is_bg_pixel(img.get_pixel(x, y), bg, tol):
				seen[idx] = 1
				stack.append(idx)
	for y in range(h):
		for x in [0, w - 1]:
			var idx: int = y * w + x
			if seen[idx] == 0 and _is_bg_pixel(img.get_pixel(x, y), bg, tol):
				seen[idx] = 1
				stack.append(idx)
	var removed := 0
	while stack.size() > 0:
		var idx := stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		var x := idx % w
		var y := int(idx / float(w))
		var c := img.get_pixel(x, y)
		c.a = 0.0
		img.set_pixel(x, y, c)
		removed += 1
		for nb in [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]]:
			var nx: int = nb[0]
			var ny: int = nb[1]
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni := ny * w + nx
			if seen[ni] == 0 and _is_bg_pixel(img.get_pixel(nx, ny), bg, tol):
				seen[ni] = 1
				stack.append(ni)
	return float(removed) / float(w * h)


func _is_bg_pixel(c: Color, bg: Color, tol: float) -> bool:
	if c.a <= 0.02:
		return true
	return maxf(abs(c.r - bg.r), maxf(abs(c.g - bg.g), abs(c.b - bg.b))) <= tol


func _used_rect(img: Image) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var minx := w
	var miny := h
	var maxx := -1
	var maxy := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.02:
				minx = mini(minx, x)
				miny = mini(miny, y)
				maxx = maxi(maxx, x)
				maxy = maxi(maxy, y)
	if maxx < 0:
		return Rect2i(0, 0, w, h)
	return Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)


func _is_image(f: String) -> bool:
	var l := f.to_lower()
	return l.ends_with(".png") or l.ends_with(".jpg") or l.ends_with(".jpeg") or l.ends_with(".webp")
