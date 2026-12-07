extends Node
## 牛牛的内置音乐播放器
## 搜歌走酷我公开搜索接口（不用登录、不用 key），播放取 mp3 直链后下载到本地缓存，
## 再交给 Godot 原生的 AudioStreamMP3 播放。全程不需要 ffmpeg 转码。

signal track_changed(title: String, artist: String)
signal state_changed(playing: bool)
signal failed(msg: String)
signal download_progress(rid: String, pct: float)

## 点「唱」时随机挑的歌手池
const SINGERS := ["许嵩", "周杰伦", "汪苏泷", "徐良"]

const SEARCH_API := "http://search.kuwo.cn/r.s?all=%s&ft=music&itemset=web_2013&client=kt&pn=%d&rn=%d&rformat=json&encoding=utf8"
const URL_API := "http://antiserver.kuwo.cn/anti.s?type=convert_url&format=mp3&response=url&rid=%s"
const CACHE_DIR := "user://music_cache"
const BAD_PATH := "user://bad_rids.txt"
const INDEX_PATH := "user://music_index.json"   # 文件名 → "歌手 - 歌名"，本地曲库显示用
## 点「⬇」时存到这儿；F 盘不在就退到 user://下载
const DL_DIR := "F:/桌宠音乐"

## 标题带这些词的不是原版：DJ 版、伴奏、加速慢速这些默认直接藏起来，别挤掉原唱
const JUNK_WORDS := ["dj", "伴奏", "纯音乐", "remix", "鬼畜", "串烧", "慢速", "加速版", "0.8x", "0.9x", "1.1x", "1.2x", "升调", "降调", "铃声", "一小时", "30分钟", "堵桥"]
const COVER_WORDS := ["翻唱", "cover", "翻自", "现场", "live", "演唱会", "合唱", "童声", "钢琴版", "吉他版", "八音盒", "口琴", "古筝", "纯享", "曲谱", "鼓谱", "教学", "演奏", "翻弹", "指弹", "架子鼓", "笛子", "舞蹈", "翻拍", "demo", "女生版", "男声版", "阿卡贝拉"]

## 0 = 原版，1 = 翻唱/现场这种，2 = 明显不是原版（DJ/伴奏/加速…）
func version_rank(title: String) -> int:
	var low := title.to_lower()
	for w in JUNK_WORDS:
		if low.contains(w):
			return 2
	for w in COVER_WORDS:
		if low.contains(w):
			return 1
	return 0

var player: AudioStreamPlayer
var http: HTTPRequest
var http_busy := false
var _dl_done := false
var _dl_res: Array = []
var busy := false
var volume := 0.85

var playlist: Array = []      # [{rid, name, artist}]
var cur_idx := -1
var cur: Dictionary = {}
var cur_title := ""
var cur_src := ""
var cur_artist := ""
var cur_rid := ""
var cur_dur := 0.0
var last_singer := ""
var bad_rids := {}
## 文件名（rid / bvid）→ "歌手 - 歌名"，本地曲库里把一串数字换成能看懂的歌名
var index := {}
## 一首放不出来就自动跳过，但最多连跳 3 首，别在整张列表里空转
var skip_streak := 0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.bus = "Master"
	player.finished.connect(_on_finished)
	add_child(player)
	http = HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE_DIR))
	_apply_volume()
	_load_bad()
	_load_index()

## 记一下"这个文件是谁的歌"，本地曲库就不用显示 145859320 这种数字了
func _load_index() -> void:
	index.clear()
	if not FileAccess.file_exists(INDEX_PATH):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	if j is Dictionary:
		index = j

func _save_index() -> void:
	var f := FileAccess.open(INDEX_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(index))
	f.close()

func _remember_name(key: String, title: String, artist: String) -> void:
	if key == "" or title == "":
		return
	index[key] = (artist + " - " + title) if artist != "" else title
	_save_index()

## 老缓存只有 BV 号当歌名，去 B 站查一下真标题，补进索引并刷新界面
func _fetch_bili_title(bvid: String) -> void:
	await _bili_boot()
	var r: Array = await _fetch_ex("https://api.bilibili.com/x/web-interface/view?" + _wbi_q("bvid=" + bvid), _bili_headers())
	var j = JSON.parse_string(str(r[2]))
	if not (j is Dictionary) or int(j.get("code", -1)) != 0 or not (j.get("data") is Dictionary):
		return
	var d: Dictionary = j["data"]
	var t := str(d.get("title", ""))
	var ow := ""
	if d.get("owner") is Dictionary:
		ow = str((d["owner"] as Dictionary).get("name", ""))
	if t == "":
		return
	t = _clean_title(t)
	_remember_name(bvid, t, ow)
	print("[B站] 补上歌名：", ow, " - ", t)
	if cur_title == "B站 " + bvid or cur_title == bvid:
		cur_title = t
		cur_artist = ow
		emit_signal("track_changed", t, ow)

## B 站标题是视频标题，捡出《歌名》或去掉【】后缀，别让气泡显示一长串
func _clean_title(t: String) -> String:
	var s := t.strip_edges()
	var re := RegEx.new()
	re.compile("《([^》]{1,40})》")
	var m := re.search(s)
	if m != null:
		return m.get_string(1).strip_edges()
	var re2 := RegEx.new()
	re2.compile("[【\\[][^】\\]]{0,30}[】\\]]")
	s = re2.sub(s, "", true).strip_edges()
	var re3 := RegEx.new()
	re3.compile("[\\s|｜—–-]+$")
	s = re3.sub(s, "", true).strip_edges()
	if s.length() > 26:
		s = s.substr(0, 24) + "…"
	return s

## 批量把"B站 BVxxx"这种名字换成真歌名（打开本地曲库时用，最多补 limit 首）
func resolve_missing_names(list: Array, limit := 8) -> void:
	var n := 0
	for s in list:
		if n >= limit:
			break
		if not (s is Dictionary):
			continue
		var nm := str((s as Dictionary).get("name", ""))
		if not nm.begins_with("B站 BV"):
			continue
		var bvid := nm.substr(3).strip_edges()
		if bvid == "" or index.has(bvid):
			continue
		await _fetch_bili_title(bvid)
		n += 1

## 酷我只给 30 秒试听的歌会永远给残片，记住它，下次别再浪费一次下载
func _load_bad() -> void:
	bad_rids.clear()
	if not FileAccess.file_exists(BAD_PATH):
		return
	for line in FileAccess.get_file_as_string(BAD_PATH).split("\n"):
		var t := line.strip_edges()
		if t != "":
			bad_rids[t] = true

func _mark_bad(rid: String) -> void:
	bad_rids[rid] = true
	var f := FileAccess.open(BAD_PATH, FileAccess.WRITE)
	if f == null:
		return
	for k in bad_rids.keys():
		f.store_line(str(k))
	f.close()

func _apply_volume() -> void:
	player.volume_db = -6.0 if volume <= 0.01 else linear_to_db(clampf(volume, 0.01, 1.0))

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	_load_bad()

func is_playing() -> bool:
	return player.playing

## 点「唱」：随机歌手 → 随机一首 → 播放
func play_random(singer := "") -> void:
	if busy:
		return
	var who := singer
	if who == "" or who == last_singer:
		who = SINGERS[randi() % SINGERS.size()]
	last_singer = who
	busy = true
	emit_signal("state_changed", true)
	var list := await search(who)
	print("[音乐] 搜索 ", who, " → ", list.size(), " 首")
	if list.is_empty():
		busy = false
		emit_signal("state_changed", false)
		emit_signal("failed", "搜不到 " + who + " 的歌")
		return
	playlist = list
	cur_idx = randi() % list.size()
	await _play_index(cur_idx)
	busy = false

## 按关键词搜（返回 [{rid, name, artist}]）
## count 默认 30；手机搜索页一次拉 100 首，避免只看到前 30 首就以为“搜不全”。
func search(kw: String, count := 30, page := 0) -> Array:
	var url := SEARCH_API % [kw.uri_encode(), page, count]
	var body := await _fetch(url)
	if body.is_empty():
		return []
	return _parse_search(body)


## QQ 音乐 smartbox 是官方曲库的轻量搜索：只取歌名/歌手，用来判定“谁才是原唱”。
## 不拿它播放，只当搜索排序的权威元数据，避免把 B 站翻唱/剪辑顶到前面。
func search_official(kw: String) -> Array:
	var items: Array = await _qq_search(kw)
	var out: Array = []
	var seen := {}
	for it in items:
		if not (it is Dictionary):
			continue
		var nm := _clean(str(it.get("name", ""))).strip_edges()
		var sg := _clean(str(it.get("singer", ""))).strip_edges()
		if nm == "" or sg == "":
			continue
		var key := nm.to_lower() + "|" + sg.to_lower()
		if seen.has(key):
			continue
		seen[key] = true
		out.append({"name": nm, "singer": sg, "mid": str(it.get("mid", ""))})
		if out.size() >= 4:
			break
	return out


# ── B站音源 ─────────────────────────────────────────────
# 酷我只给部分歌试听，B站基本什么都有。难点是 2023 年后的 wbi 签名 + buvid3 cookie，
# 两道都过掉之后 playurl 就会给 dash 音频轨（m4s/AAC），再用 ffmpeg 转成 mp3。
const BILI_UA := "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
const FFMPEG_PATH := "F:\\ffmpeg-2026-01-12-git-21a3e44fbe-full_build\\bin\\ffmpeg.exe"
const WBI_TAB := [46, 47, 18, 2, 53, 8, 23, 32, 15, 50, 10, 31, 58, 3, 45, 35, 27, 43, 5, 49, 33, 9, 42, 19, 29, 28, 14, 39, 12, 38, 41, 13, 37, 48, 7, 16, 24, 55, 40, 61, 26, 17, 0, 1, 60, 51, 30, 4, 22, 25, 54, 21, 56, 59, 6, 63, 57, 62, 11, 36, 20, 34, 44, 52]

var bili_cookie := ""
var bili_wbi := ""
var bili_booted := false

func _bili_headers() -> PackedStringArray:
	var h := PackedStringArray([
		"User-Agent: " + BILI_UA,
		"Referer: https://www.bilibili.com/",
		"Origin: https://www.bilibili.com",
	])
	if bili_cookie != "":
		h.append("Cookie: " + bili_cookie)
	return h

func _bili_boot() -> void:
	if bili_booted:
		return
	bili_booted = true
	# 第一步：访问首页拿 buvid3，不然一律 412
	var r1: Array = await _fetch_ex("https://www.bilibili.com/", _bili_headers())
	for hh in (r1[1] as PackedStringArray):
		var low := hh.to_lower()
		if low.begins_with("set-cookie:"):
			var kv := hh.substr(11).strip_edges().split(";")[0]
			if bili_cookie != "":
				bili_cookie += "; "
			bili_cookie += kv
	# 第二步：nav 拿 wbi 两个 key
	var r2: Array = await _fetch_ex("https://api.bilibili.com/x/web-interface/nav", _bili_headers())
	var j = JSON.parse_string(str(r2[2]))
	if j is Dictionary and j.get("data") is Dictionary and (j["data"] as Dictionary).get("wbi_img") is Dictionary:
		var wi: Dictionary = (j["data"] as Dictionary)["wbi_img"]
		var ik: String = str(wi.get("img_url", "")).get_file().get_basename()
		var sk: String = str(wi.get("sub_url", "")).get_file().get_basename()
		var raw := ik + sk
		var mk := ""
		for i in WBI_TAB:
			if int(i) < raw.length():
				mk += raw[int(i)]
		bili_wbi = mk.substr(0, 32)
	print("[B站] cookie=", bili_cookie.substr(0, 24), " wbi=", bili_wbi.length())

func _wbi_q(q: String) -> String:
	var wts := int(Time.get_unix_time_from_system())
	var full := "%s&wts=%d" % [q, wts]
	return "%s&w_rid=%s" % [full, (full + bili_wbi).md5_text()]

func _dur_to_sec(t: String) -> float:
	var p := t.split(":")
	if p.size() == 2:
		return float(p[0]) * 60.0 + float(p[1])
	if p.size() == 3:
		return float(p[0]) * 3600.0 + float(p[1]) * 60.0 + float(p[2])
	return 0.0

func search_bili(kw: String, page := 1) -> Array:
	await _bili_boot()
	var url := "https://api.bilibili.com/x/web-interface/search/type?search_type=video&keyword=%s&page=%d&page_size=30&tids=3&order=totalrank&platform=pc&duration=1" % [kw.uri_encode(), page]
	var r: Array = await _fetch_ex(url, _bili_headers())
	var j = JSON.parse_string(str(r[2]))
	var out: Array = []
	if j == null or not (j is Dictionary) or int(j.get("code", -1)) != 0:
		return out
	var data = j.get("data")
	if not (data is Dictionary) or not (data.get("result") is Array):
		return out
	var idx := 0
	for it in data["result"]:
		if not (it is Dictionary):
			continue
		var t := str(it.get("title", ""))
		t = t.replace('<em class="keyword">', "").replace("</em>", "").replace("&amp;", "&").replace("&quot;", "\"").replace("\\", "")   # B站标题里那些反斜杠没有意义，一律清掉
		t = _clean_bili_title(t)
		var d := _dur_to_sec(str(it.get("duration", "0:00")))
		if d < 30.0 or d > 900.0:
			continue   # 太短的片段和超长合集都不要
		# 搜索总榜会混进游戏/娱乐区剪辑：标题像歌、点开是解说。这里只做黑名单，
		# 不做“必须带 MV/4K”的正向白名单——官方 MV 标题往往就叫“晴天”。
		var low := t.to_lower()
		var junk := ""
		for kwd in ["解说", "反应", "reaction", "搞笑", "整活", "鬼畜", "采访", "直播回放", "录播", "攻略", "名场面", "切片", "吐槽", "合集"]:
			if low.contains(kwd):
				junk = kwd
				break
		if junk != "":
			continue
		out.append({"rid": str(it.get("bvid", "")), "name": t, "artist": str(it.get("author", "")), "dur": d, "src": "bili", "ver": version_rank(t), "order": idx})
		idx += 1
	return out


func _clean_bili_title(t: String) -> String:
	# B站标题里偶尔混着 HTML 标签和字体私有区字符（截图里会变成一排方框），
	# 搜索列表和播放页都只保留能正常显示的文字。
	var re := RegEx.new()
	re.compile("<[^>]*>")
	var out := re.sub(t, "", true)
	var clean := ""
	for i in out.length():
		var c := out.unicode_at(i)
		if (c >= 0xE000 and c <= 0xF8FF) or c == 0xFFFD:
			continue
		clean += String.chr(c)
	return clean.strip_edges()

## 一次 playurl 会给出好几条音频轨（还有 backupUrl 备份），
## 里面常混着 mcdn.bilivideo.cn:8082 那种 P2P 镜像，抽风就 403。
## 所以把所有候选都收集起来，谁先下成功用谁。
func _bili_audio_urls(bvid: String) -> Array:
	var out: Array = []
	var r: Array = await _fetch_ex("https://api.bilibili.com/x/web-interface/view?" + _wbi_q("bvid=" + bvid), _bili_headers())
	var vj = JSON.parse_string(str(r[2]))
	if vj == null or not (vj is Dictionary) or int(vj.get("code", -1)) != 0:
		print("[B站] view 失败 ", str(r[2]).substr(0, 120))
		return out
	# cid 在 JSON 里是 float，直接 str() 会变成 "1423220857.0" 被 B站判非法
	var cid := str(int((vj["data"] as Dictionary).get("cid", 0)))
	var q2 := _wbi_q("bvid=%s&cid=%s&fnval=16&fourk=0" % [bvid, cid])
	var r2: Array = await _fetch_ex("https://api.bilibili.com/x/player/playurl?" + q2, _bili_headers())
	var pj = JSON.parse_string(str(r2[2]))
	if pj == null or not (pj is Dictionary) or int(pj.get("code", -1)) != 0:
		print("[B站] playurl 失败 ", str(r2[2]).substr(0, 120))
		return out
	var pd: Dictionary = pj["data"]
	if pd.get("dash") is Dictionary:
		var auds: Array = (pd["dash"] as Dictionary).get("audio", [])
		# 码率高的排前面，音质好一点
		auds.sort_custom(func(a, b): return int(a.get("bandwidth", 0)) > int(b.get("bandwidth", 0)))
		for a in auds:
			if not (a is Dictionary):
				continue
			var u := str((a as Dictionary).get("baseUrl", (a as Dictionary).get("base_url", "")))
			if u != "":
				out.append(u)
			var bk = (a as Dictionary).get("backupUrl", (a as Dictionary).get("backup_url", []))
			if bk is Array:
				for u2 in bk:
					if str(u2) != "":
						out.append(str(u2))
	if out.is_empty() and pd.get("durl") is Array:
		for d in pd["durl"]:
			if d is Dictionary and str((d as Dictionary).get("url", "")) != "":
				out.append(str((d as Dictionary).get("url", "")))
	return out

func _bili_audio_url(bvid: String) -> String:
	var us := await _bili_audio_urls(bvid)
	return "" if us.is_empty() else str(us[0])

## 下载 m4s 再用 ffmpeg 转成 godot 能播的 mp3
func _bili_to_mp3(bvid: String, url: String) -> String:
	var out_mp3 := CACHE_DIR.path_join("b_" + bvid + ".mp3")
	var abs_mp3 := ProjectSettings.globalize_path(out_mp3)
	if FileAccess.file_exists(out_mp3):
		return out_mp3
	var hdr := _bili_headers()
	hdr.append("Range: bytes=0-")
	var bytes := await _download_ex(url, hdr)
	if bytes.is_empty():
		print("[B站] 下载音频失败")
		return ""
	var tmp := ProjectSettings.globalize_path(CACHE_DIR.path_join("b_" + bvid + ".m4s"))
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_buffer(bytes)
	f.close()
	if not FileAccess.file_exists(FFMPEG_PATH):
		print("[B站] 找不到 ffmpeg: ", FFMPEG_PATH)
		return ""
	var args := PackedStringArray(["-y", "-loglevel", "error", "-i", tmp, "-vn", "-acodec", "libmp3lame", "-b:a", "128k", abs_mp3])
	var code := OS.execute(FFMPEG_PATH, args)
	DirAccess.remove_absolute(tmp)
	if code != 0 or not FileAccess.file_exists(out_mp3):
		print("[B站] ffmpeg 转码失败 code=", code)
		return ""
	return out_mp3

func _play_bili(bvid: String) -> bool:
	await _bili_boot()
	var cached := CACHE_DIR.path_join("b_" + bvid + ".mp3")
	if FileAccess.file_exists(cached):
		return _load_and_play(cached)
	var urls := await _bili_audio_urls(bvid)
	if urls.is_empty():
		# wbi 签名/ck 可能过期了，重开一次再试
		bili_booted = false
		bili_cookie = ""
		bili_wbi = ""
		await _bili_boot()
		urls = await _bili_audio_urls(bvid)
	if urls.is_empty():
		print("[B站] 一条音频流都没拿到")
		return false
	for u in urls:
		print("[B站] 试音频流 ", str(u).substr(0, 60))
		var p := await _bili_to_mp3(bvid, str(u))
		if p != "":
			return _load_and_play(p)
	print("[B站] 所有音频流都下载失败")
	return false

# ── 带 headers 的 HTTP ────────────────────────────────
func _fetch_ex(url: String, headers: PackedStringArray) -> Array:
	# 共享一个 HTTPRequest，同一时刻只能有一个请求，撞上了就等前一个结束
	while http_busy:
		await get_tree().process_frame
	http_busy = true
	var err := http.request(url, headers)
	if err != OK:
		http_busy = false
		return [0, 0, ""]
	var res: Array = await http.request_completed
	http_busy = false
	return [int(res[1]), res[2] as PackedStringArray, (res[3] as PackedByteArray).get_string_from_utf8()]

func _download_ex(url: String, headers: PackedStringArray) -> PackedByteArray:
	while http_busy:
		await get_tree().process_frame
	http_busy = true
	var err := http.request(url, headers)
	if err != OK:
		http_busy = false
		return PackedByteArray()
	var res: Array = await http.request_completed
	http_busy = false
	if int(res[1]) != 200 and int(res[1]) != 206:
		return PackedByteArray()
	return res[3]

func _parse_search(txt: String) -> Array:
	var out: Array = []
	var at := txt.find("abslist")
	if at < 0:
		return out
	var chunks := txt.substr(at).split("},{")
	for c in chunks:
		var rid := _field(c, "MUSICRID")
		if rid == "":
			rid = _field(c, "DC_TARGETID")
		var nm := _field(c, "NAME")
		if rid == "" or nm == "":
			continue
		if rid.begins_with("MUSIC_"):
			rid = rid.substr(6)
		if not rid.is_valid_int() or bad_rids.has(rid):
			continue
		var ar := _field(c, "ARTIST").replace("&nbsp;", " ").replace("\\\\u0026", "&")
		var dur := float(_field(c, "DURATION"))
		var clean_nm := _clean(nm)
		out.append({"rid": rid, "name": clean_nm, "artist": _clean(ar), "dur": dur, "src": "kuwo", "ver": version_rank(clean_nm)})
	return out

## 从单引号伪 JSON 里抠一个字段（酷我返回的不是标准 JSON，不能 JSON.parse）
func _field(chunk: String, key: String) -> String:
	var k := "'" + key + "':'"
	var i := chunk.find(k)
	if i < 0:
		return ""
	i += k.length()
	var j := chunk.find("'", i)
	if j < 0:
		return ""
	return chunk.substr(i, j - i)

func _clean(s: String) -> String:
	return s.replace("\\\\u0026", "&").replace("\\u0026", "&").replace("\\", "").replace("&amp;", "&").replace("&apos;", "'").replace("&#39;", "'").replace("&quot;", "\"").replace("&nbsp;", " ").strip_edges()

## 取直链：接口回的就是一行纯文本 URL
func _resolve(rid: String) -> String:
	var body := await _fetch(URL_API % rid)
	body = body.strip_edges()
	if body.begins_with("http"):
		return body
	return ""

func _play_index(i: int) -> void:
	if playlist.is_empty():
		return
	cur_idx = clampi(i, 0, playlist.size() - 1)
	var song: Dictionary = playlist[cur_idx]
	cur = song
	cur_title = str(song.get("name", ""))
	cur_artist = str(song.get("artist", ""))
	cur_src = str(song.get("src", "kuwo"))
	cur_rid = str(song.get("rid", ""))
	cur_dur = float(song.get("dur", 0.0))
	emit_signal("track_changed", cur_title, cur_artist)
	if str(song.get("src", "kuwo")) != "local" and str(song.get("rid", "")) != "":
		_remember_name(str(song["rid"]), cur_title, cur_artist)

	# 本地文件（已经下载好的 mp3）：直接加载，不联网
	if str(song.get("src", "kuwo")) == "local":
		var lp := str(song.get("path", ""))
		if lp != "" and FileAccess.file_exists(lp) and _load_and_play(lp) and player.stream != null:
			cur_dur = player.stream.get_length()
			player.play()
			print("[本地] 正在播放：", cur_title, " 时长=", cur_dur)
			emit_signal("state_changed", true)
			# 老缓存的名字就是 b_BVxxx，顺手去 B 站把真名捞回来（不挡播放）
			var fn := lp.get_file().get_basename()
			var key := fn.substr(2) if fn.begins_with("b_") else fn
			if key.begins_with("BV") and not index.has(key):
				_fetch_bili_title(key)
			return
		skip_streak += 1
		if playlist.size() > 1 and skip_streak < 3:
			await _play_index((cur_idx + 1) % playlist.size())
		else:
			skip_streak = 0
			emit_signal("failed", "这个本地文件放不了")
		return

	var path := CACHE_DIR.path_join(str(song["rid"]) + ".mp3")
	var ok := false
	if FileAccess.file_exists(path):
		ok = _load_and_play(path)
	if not ok:
		# B站条目走另一条链路
		if str(song.get("src", "kuwo")) == "bili":
			var bok := await _play_bili(str(song["rid"]))
			if not bok:
				skip_streak += 1
				if playlist.size() > 1 and skip_streak < 3:
					await _play_index((cur_idx + 1) % playlist.size())
				else:
					skip_streak = 0
					emit_signal("failed", "这首 B 站取不到音频")
				return
			skip_streak = 0
			player.play()
			print("[B站] 正在播放：", cur_artist, " - ", cur_title, " 时长=", player.stream.get_length())
			emit_signal("state_changed", true)
			return
		var direct := await _resolve(str(song["rid"]))
		print("[音乐] 直链 ", direct.substr(0, 60))
		if direct == "":
			# 这首没版权/被限制，记住它换下一首
			_mark_bad(str(song["rid"]))
			skip_streak += 1
			if playlist.size() > 1 and skip_streak < 3:
				await _play_index((cur_idx + 1) % playlist.size())
			else:
				skip_streak = 0
				emit_signal("failed", "这首歌拿不到音频")
			return
		var bytes := await _download(direct)
		print("[音乐] 下载 ", bytes.size(), " 字节")
		if bytes.is_empty():
			_mark_bad(str(song["rid"]))
			skip_streak += 1
			if playlist.size() > 1 and skip_streak < 3:
				await _play_index((cur_idx + 1) % playlist.size())
			else:
				skip_streak = 0
				emit_signal("failed", "下载失败，检查网络")
			return
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_buffer(bytes)
			f.close()
		# 酷我对部分歌曲只给 30 秒试听。不能信 stream.get_length()（VBR 没头文件会读错），
		# 改用文件体积判断：128kbps 约 16KB/秒，明显偏小就是残片
		var fsz := 0
		var fh := FileAccess.open(path, FileAccess.READ)
		if fh:
			fsz = fh.get_length()
			fh.close()
		var too_short := cur_dur > 20.0 and fsz > 0 and fsz < cur_dur * 7000.0
		if (fsz > 0 and fsz < 300000) or too_short:
			print("[音乐] 试听残片 ", fsz, " 字节，换下一首")
			player.stream = null
			_mark_bad(str(song["rid"]))
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			skip_streak += 1
			if playlist.size() > 1 and skip_streak < 3:
				await _play_index((cur_idx + 1) % playlist.size())
			else:
				skip_streak = 0
				emit_signal("failed", "这首只有试听，换个人吧")
			return
		# 关键：下载完必须真的重新加载一次。之前漏了这句，ok 一直是 false，
		# 于是每首没缓存过的酷我歌都会走到下面报“这歌解不了”。
		ok = _load_and_play(path)
		if not ok:
			print("[音乐] 不是能播的 MP3，换下一首")
			player.stream = null
			_mark_bad(str(song["rid"]))
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			skip_streak += 1
			if playlist.size() > 1 and skip_streak < 3:
				await _play_index((cur_idx + 1) % playlist.size())
			else:
				skip_streak = 0
				emit_signal("failed", "这歌解不了")
			return
	skip_streak = 0
	player.play()
	print("[音乐] 正在播放：", cur_artist, " - ", cur_title, " playing=", player.playing, " 时长=", player.stream.get_length())
	emit_signal("state_changed", true)

func _load_and_play(path: String) -> bool:
	var st := AudioStreamMP3.load_from_file(path)
	if st == null:
		return false
	player.stream = st
	return true

## 从外部传进来的歌单直接播某一首
func play_from(list: Array, idx: int) -> void:
	if list.is_empty():
		return
	playlist = list.duplicate()
	busy = true
	skip_streak = 0
	await _play_index(clampi(idx, 0, list.size() - 1))
	busy = false


func remove_from_queue(idx: int) -> void:
	if idx < 0 or idx >= playlist.size():
		return
	var was_cur := idx == cur_idx
	playlist.remove_at(idx)
	if playlist.is_empty():
		cur_idx = -1
		stop()
		return
	if idx < cur_idx:
		cur_idx -= 1
	if was_cur:
		cur_idx = clampi(idx, 0, playlist.size() - 1)
		await _play_index(cur_idx)


func next() -> void:
	if playlist.is_empty():
		play_random()
		return
	await _play_index((cur_idx + 1) % playlist.size())

func prev() -> void:
	if playlist.is_empty():
		return
	await _play_index((cur_idx - 1 + playlist.size()) % playlist.size())

func toggle_pause() -> void:
	if player.stream == null:
		play_random()
		return
	player.stream_paused = not player.stream_paused
	emit_signal("state_changed", not player.stream_paused)

func stop() -> void:
	player.stop()
	emit_signal("state_changed", false)

func _on_finished() -> void:
	# 播完自动下一首，像真的音乐播放器
	if playlist.size() > 1:
		await _play_index((cur_idx + 1) % playlist.size())
		player.play()
	else:
		emit_signal("state_changed", false)

func progress() -> Vector2:
	if player.stream == null:
		return Vector2.ZERO
	var real := player.stream.get_length()
	var total := cur_dur if cur_dur > 1.0 else real
	return Vector2(minf(player.get_playback_position(), total), total)

# ── 本地曲库 / 下载 ───────────────────────────────────────
func _safe_name(s: String) -> String:
	var bad := ["\\", "/", ":", "*", "?", "\"", "<", ">", "|", "\n", "\r", "\t"]
	var out := ""
	for ch in s:
		out += "_" if (ch in bad) else ch
	out = out.strip_edges()
	if out.length() > 60:
		out = out.substr(0, 60)
	return out if out != "" else "未命名"

func _copy_to(src_abs: String, dst_abs: String) -> bool:
	var f := FileAccess.open(src_abs, FileAccess.READ)
	if f == null:
		return false
	var data := f.get_buffer(f.get_length())
	f.close()
	var o := FileAccess.open(dst_abs, FileAccess.WRITE)
	if o == null:
		return false
	o.store_buffer(data)
	o.close()
	return true

## 按用户实际能写的盘选下载目录：F 盘不在就用 user://下载
func download_dir() -> String:
	if DL_DIR != "" and DirAccess.dir_exists_absolute(DL_DIR.get_base_dir()):
		DirAccess.make_dir_recursive_absolute(DL_DIR)
		return DL_DIR
	var u := ProjectSettings.globalize_path("user://下载")
	DirAccess.make_dir_recursive_absolute(u)
	return u

## 扫本地曲库：下载目录里的 mp3 + 播放器缓存（缓存里本来就是完整 mp3）
## 酷我缓存下来的 mp3 里带 ID3 标签，直接从文件里读出"歌手/歌名"，不用联网
func _id3_name(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ["", ""]
	var hdr := f.get_buffer(10)
	if hdr.size() < 10 or hdr[0] != 0x49 or hdr[1] != 0x44 or hdr[2] != 0x33:
		f.close()
		return ["", ""]
	var ver := int(hdr[3])
	var total := ((hdr[6] & 0x7f) << 21) | ((hdr[7] & 0x7f) << 14) | ((hdr[8] & 0x7f) << 7) | (hdr[9] & 0x7f)
	var body := f.get_buffer(mini(total, 65536))
	f.close()
	var title := ""
	var artist := ""
	var i := 0
	while i + 10 <= body.size():
		var fid := ""
		for k in range(4):
			var c := int(body[i + k])
			if c == 0:
				fid = ""
				break
			fid += String.chr(c)
		if fid.length() != 4:
			break
		var sz := 0
		if ver >= 4:
			sz = ((body[i + 4] & 0x7f) << 21) | ((body[i + 5] & 0x7f) << 14) | ((body[i + 6] & 0x7f) << 7) | (body[i + 7] & 0x7f)
		else:
			sz = (body[i + 4] << 24) | (body[i + 5] << 16) | (body[i + 6] << 8) | body[i + 7]
		if sz <= 0 or i + 10 + sz > body.size():
			break
		if fid == "TIT2" or fid == "TPE1":
			var txt := _id3_text(body.slice(i + 10, i + 10 + sz))
			if fid == "TIT2":
				title = txt
			else:
				artist = txt
		i += 10 + sz
	return [title, artist]

func _id3_text(b: PackedByteArray) -> String:
	if b.size() < 2:
		return ""
	var enc := int(b[0])
	var p := b.slice(1)
	if enc == 1 or enc == 2:
		var be := (enc == 2)
		var off := 0
		if p.size() >= 2 and p[0] == 0xFF and p[1] == 0xFE:
			off = 2
		elif p.size() >= 2 and p[0] == 0xFE and p[1] == 0xFF:
			be = true
			off = 2
		var s := ""
		var i := off
		while i + 1 < p.size():
			var c := ((p[i] << 8) | p[i + 1]) if be else ((p[i + 1] << 8) | p[i])
			if c == 0:
				break
			s += String.chr(c)
			i += 2
		return s.strip_edges().replace("\u0000", "")
	var t := p.get_string_from_utf8() if enc == 3 else p.get_string_from_ascii()
	return t.strip_edges().replace("\u0000", "")

func local_files(dir_abs := "") -> Array:
	var out: Array = []
	var dirs: Array = []
	if dir_abs != "":
		dirs.append(dir_abs)
	dirs.append(ProjectSettings.globalize_path(CACHE_DIR))
	var seen := {}
	for d in dirs:
		var da := DirAccess.open(str(d))
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if not da.current_is_dir() and fn.to_lower().ends_with(".mp3"):
				var full := str(d).path_join(fn)
				if not seen.has(full):
					seen[full] = true
					var nm := fn.get_basename()
					var key := nm
					if nm.begins_with("b_"):
						key = nm.substr(2)
						nm = "B站 " + key
					if index.has(key):
						nm = str(index[key])
					elif not nm.begins_with("B站 "):
						var tag: Array = _id3_name(full)
						if str(tag[0]) != "":
							_remember_name(key, str(tag[0]), str(tag[1]))
							nm = str(index[key])
						elif nm.contains(" - "):
							var pr := nm.split(" - ", true, 1)
							var ti := _clean_title(str(pr[1]))
							if ti != "":
								_remember_name(key, ti, str(pr[0]))
								nm = str(index[key])
						elif key.is_valid_int():
							nm = "未知曲目 " + key
					var art := ""
					if index.has(key):
						var iv := str(index[key])
						if iv.contains(" - "):
							art = iv.get_slice(" - ", 0)
					var e := {"src": "local", "path": full, "name": nm, "artist": art, "dur": 0.0, "ver": 0}
					if key.is_valid_int():
						e["rid"] = key   # 酷我缓存下来的，rid 还在，找歌词能直接用
					out.append(e)
			fn = da.get_next()
		da.list_dir_end()
	return out

## 删除本地曲库里的一首歌（同时清掉名字索引；正在放就先停）
func delete_local(song: Dictionary) -> bool:
	var p := str(song.get("path", ""))
	if p == "" or not FileAccess.file_exists(p):
		return false
	var key := p.get_file().get_basename()
	if key.begins_with("b_"):
		key = key.substr(2)
	if str(cur.get("path", "")) == p:
		stop()
	var err := DirAccess.remove_absolute(p)
	if err != OK:
		print("[本地] 删除失败：", p, " err=", err)
		return false
	if index.has(key):
		index.erase(key)
		_save_index()
	print("[本地] 已删除：", p)
	return true


func download_song(song: Dictionary, dir_abs: String) -> String:
	var src := str(song.get("src", "kuwo"))
	if src == "local":
		var lp := str(song.get("path", ""))
		return lp if (lp != "" and FileAccess.file_exists(lp)) else ""
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var base := _safe_name(str(song.get("artist", "")) + " - " + str(song.get("name", "")))
	var target := dir_abs.path_join(base + ".mp3")
	if FileAccess.file_exists(target):
		return target   # 已经有这首了，别重复下一份
	if src == "bili":
		var bvid := str(song.get("rid", ""))
		var urls := await _bili_audio_urls(bvid)
		if urls.is_empty():
			bili_booted = false
			bili_cookie = ""
			bili_wbi = ""
			await _bili_boot()
			urls = await _bili_audio_urls(bvid)
		for u in urls:
			var p := await _bili_to_mp3(bvid, str(u))
			if p != "" and _copy_to(ProjectSettings.globalize_path(p), target):
				return target
		return ""
	var rid := str(song.get("rid", ""))
	if rid == "":
		return ""
	var cached := CACHE_DIR.path_join(rid + ".mp3")
	if not FileAccess.file_exists(cached):
		var direct := await _resolve(rid)
		if direct == "":
			return ""
		var bytes := await _download(direct, rid)
		if bytes.is_empty() or bytes.size() < 300000:
			return ""
		var f := FileAccess.open(cached, FileAccess.WRITE)
		if f == null:
			return ""
		f.store_buffer(bytes)
		f.close()
	# 酷我有一大半歌只给 30 秒试听：这种"下载"下来是残片，宁可失败也别塞进曲库
	var want := float(song.get("dur", 0.0))
	var got := 0.0
	var st := AudioStreamMP3.load_from_file(ProjectSettings.globalize_path(cached))
	if st != null:
		got = st.get_length()
	if want > 40.0 and got > 0.0 and got < want * 0.7:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(cached))
		_mark_bad(rid)
		print("[下载] 只有试听 ", got, "/", want, " 秒，丢掉 ", str(song.get("name", "")))
		return ""
	if _copy_to(ProjectSettings.globalize_path(cached), target):
		return target
	return ""

# ── HTTP ──────────────────────────────────────────────
func _fetch(url: String) -> String:
	while http_busy:
		await get_tree().process_frame
	http_busy = true
	var err := http.request(url)
	if err != OK:
		http_busy = false
		return ""
	var res: Array = await http.request_completed
	http_busy = false
	if int(res[1]) != 200:
		return ""
	var body: PackedByteArray = res[3]
	return body.get_string_from_utf8()

func _download(url: String, rid := "") -> PackedByteArray:
	while http_busy:
		await get_tree().process_frame
	http_busy = true
	_dl_done = false
	_dl_res = []
	http.request_completed.connect(_on_download_done, CONNECT_ONE_SHOT)
	var err := http.request(url)
	if err != OK:
		http_busy = false
		if http.request_completed.is_connected(_on_download_done):
			http.request_completed.disconnect(_on_download_done)
		return PackedByteArray()
	while not _dl_done:
		if rid != "":
			var total := http.get_body_size()
			if total > 0:
				emit_signal("download_progress", rid, clampf(float(http.get_downloaded_bytes()) / float(total) * 100.0, 0.0, 100.0))
		await get_tree().process_frame
	if http.request_completed.is_connected(_on_download_done):
		http.request_completed.disconnect(_on_download_done)
	http_busy = false
	if int(_dl_res[1]) != 200:
		return PackedByteArray()
	return _dl_res[3]


func _on_download_done(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_dl_res = [_result, code, _headers, body]
	_dl_done = true


# ── 歌词（酷我 lrc 接口，本地缓存到 user://lyrics）──────────────
const LRC_DIR := "user://lyrics"

func _lrc_path(key: String) -> String:
	return LRC_DIR.path_join(_safe_name(key) + ".json")

## 拼一个给酷我搜索用的关键词：优先用"歌手 歌名"
func _song_query(song: Dictionary) -> String:
	var nm := str(song.get("name", "")).strip_edges()
	var ar := str(song.get("artist", "")).strip_edges()
	if nm.contains(" - "):
		var p := nm.split(" - ", true, 1)
		ar = str(p[0]).strip_edges()
		nm = str(p[1]).strip_edges()
	nm = nm.replace("B站 ", "").strip_edges()
	if nm == "":
		return ""
	return (ar + " " + nm).strip_edges() if ar != "" else nm

func _song_key(song: Dictionary) -> String:
	var rid := str(song.get("rid", ""))
	if rid != "":
		return rid
	var p := str(song.get("path", ""))
	if p != "":
		return p.get_file().get_basename()
	return _song_query(song)

## 拿到这首歌对应的酷我 rid（B站/本地条目要靠搜索猜一首）
func _find_kuwo_rid(song: Dictionary, kw := "") -> String:
	var src := str(song.get("src", ""))
	var rid := str(song.get("rid", ""))
	if src == "kuwo" and rid.is_valid_int():
		return rid
	var q := kw if kw != "" else _song_query(song)
	if q == "":
		return ""
	var list: Array = await search(q)
	if list.is_empty():
		return ""
	var want := float(song.get("dur", 0.0))
	var best := ""
	var bestd := 1e9
	for s in list:
		if not (s is Dictionary):
			continue
		var r := str((s as Dictionary).get("rid", ""))
		if not r.is_valid_int():
			continue
		var d := absf(float((s as Dictionary).get("dur", 0.0)) - want) if want > 1.0 else 0.0
		if d < bestd:
			bestd = d
			best = r
	return best

## 返回 [{t: 秒, s: 这一句}]，找不到就空数组；结果写盘，下次直接用
func fetch_lyrics(song: Dictionary) -> Array:
	if song.is_empty():
		return []
	var key := _song_key(song)
	if key == "":
		return []
	var cp := _lrc_path(key)
	if FileAccess.file_exists(cp):
		var js = JSON.parse_string(FileAccess.get_file_as_string(cp))
		if js is Array:
			return js
	var got: Array = await _qq_find_lyrics(song)
	if got.is_empty():
		return []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LRC_DIR))
	var f := FileAccess.open(cp, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(got))
		f.close()
	print("[歌词] ", key, " → ", got.size(), " 句")
	return got

func _qq_headers() -> PackedStringArray:
	return PackedStringArray([
		"User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36",
		"Referer: https://y.qq.com/"])

## 用 QQ 音乐找歌词：先搜歌拿 mid，再取 lrc；歌名对不上就跳过
func _qq_find_lyrics(song: Dictionary) -> Array:
	var title := _clean_title(str(song.get("name", "")))
	var artist := str(song.get("artist", "")).strip_edges()
	if title.contains(" - "):
		var p := title.split(" - ", true, 1)
		artist = str(p[0]).strip_edges()
		title = str(p[1]).strip_edges()
	if title == "":
		return []
	var queries: Array = []
	if artist != "":
		queries.append(artist + " " + title)
	queries.append(title)
	for q in queries:
		var cands: Array = await _qq_search(str(q))
		if cands.is_empty():
			continue
		var best_mid := ""
		var best_score := 1e9
		for c in cands:
			if not (c is Dictionary):
				continue
			var mid := str((c as Dictionary).get("mid", ""))
			var nm := str((c as Dictionary).get("name", ""))
			var sg := str((c as Dictionary).get("singer", ""))
			if mid == "" or not _name_like(nm, title):
				continue
			var score := 0.0
			if artist != "" and sg != "" and not _name_like(sg, artist):
				score += 30.0
			if nm.strip_edges() != title:
				score += 5.0
			if score < best_score:
				best_score = score
				best_mid = mid
		if best_mid == "":
			continue
		var got: Array = await _qq_lrc(best_mid)
		if not got.is_empty():
			return got
	return []

func _qq_search(kw: String) -> Array:
	var u := "https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg?key=%s&format=json" % kw.uri_encode()
	var r: Array = await _fetch_ex(u, _qq_headers())
	var j = JSON.parse_string(str(r[2]))
	if not (j is Dictionary):
		return []
	var d = (j as Dictionary).get("data")
	if not (d is Dictionary):
		return []
	var so = (d as Dictionary).get("song")
	if not (so is Dictionary):
		return []
	var its = (so as Dictionary).get("itemlist")
	if not (its is Array):
		return []
	return its

func _qq_lrc(mid: String) -> Array:
	var u := "https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg?songmid=%s&format=json&nobase64=1&g_tk=5381&loginUin=0&hostUin=0&platform=yqq&needNewCode=0" % mid
	var r: Array = await _fetch_ex(u, _qq_headers())
	var j = JSON.parse_string(str(r[2]))
	if not (j is Dictionary):
		return []
	var txt := str((j as Dictionary).get("lyric", ""))
	if txt == "":
		return []
	return _parse_lrc(txt)

## [00:12.34]歌词 这种解析成 [{t, s}]
func _parse_lrc(txt: String) -> Array:
	var out: Array = []
	for raw in txt.split("\n"):
		var line := raw.strip_edges()
		var i := line.rfind("]")
		if i <= 0 or not line.begins_with("["):
			continue
		var stamp := line.substr(1, i - 1)
		var s := line.substr(i + 1).strip_edges()
		if s == "" or not stamp.contains(":"):
			continue
		var mm := stamp.get_slice(":", 0)
		var rest := stamp.get_slice(":", 1)
		if not mm.is_valid_float() or not rest.is_valid_float():
			continue
		var t := float(mm) * 60.0 + float(rest)
		out.append({"t": snappedf(t, 0.01), "s": s})
	out.sort_custom(func(a, b): return float(a["t"]) < float(b["t"]))
	return out

## 宽松比名字：去掉空格标点后相等或互相包含
func _name_like(a: String, b: String) -> bool:
	var na := _norm_name(a)
	var nb := _norm_name(b)
	if na == "" or nb == "":
		return false
	if na == nb:
		return true
	var sh := na if na.length() <= nb.length() else nb
	var lg := nb if na.length() <= nb.length() else na
	return sh.length() >= 2 and lg.contains(sh)

func _norm_name(s: String) -> String:
	var re := RegEx.new()
	re.compile("[\\s　·・\\-—_()（）\\[\\]【】《》<>!！,.，。、?？'\"“”~～]")
	return re.sub(s.to_lower(), "", true)

## 自测：给某一首取歌词
func debug_lyrics(name: String) -> void:
	var list: Array = await search(name)
	print("[自测] 搜到 ", list.size(), " 首")
	if list.is_empty():
		return
	var lines: Array = await fetch_lyrics(list[0])
	print("[自测] 歌词 ", lines.size(), " 句")
	if lines.size() > 0:
		print("[自测] 开头：", str(lines[0]["s"]))
