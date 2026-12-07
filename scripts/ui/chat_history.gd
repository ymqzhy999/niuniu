extends RefCounted

# 聊天历史面板的列表渲染：从 main.gd 整块搬出（2026-12-06），逻辑未改。
# 只读 host 上的成员与回调，不持有任何状态。

static func render(host) -> void:
	if host.chat_hist_box == null:
		return
	for c in host.chat_hist_box.get_children():
		c.queue_free()
	var list: Array = []
	for i in range(host.chat_hist_all.size()):
		var it: Dictionary = host.chat_hist_all[i]
		if host.chat_hist_filter == "" or str(it.get("text", "")).contains(host.chat_hist_filter):
			list.append({"idx": i, "it": it})
	var per := 30
	var start := maxi(0, list.size() - (host.chat_hist_page + 1) * per)
	var last_day := ""
	var fnt: Font = host._chat_font_get()
	var sk: Dictionary = host._skin()
	if list.is_empty():
		var empty := Label.new()
		empty.text = "还没有记录，聊两句再点保存吧"
		empty.add_theme_font_override("font", fnt)
		empty.add_theme_font_size_override("font_size", 17)
		empty.add_theme_color_override("font_color", sk["sub"])
		host.chat_hist_box.add_child(empty)
	for j in range(start, list.size()):
		var e: Dictionary = list[j]
		var it: Dictionary = e["it"]
		var idx := int(e["idx"])
		var ts := float(it.get("ts", 0.0))
		var day: String = host._chat_day_text(ts) if ts > 0.0 else "更早"
		if day != last_day:
			last_day = day
			var dl := Label.new()
			dl.text = day
			dl.add_theme_font_override("font", fnt)
			dl.add_theme_font_size_override("font_size", 14)
			dl.add_theme_color_override("font_color", sk["sub"])
			host.chat_hist_box.add_child(dl)
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		var chip_col: Color = sk["chip"]
		chip_col.a = 0.48
		cs.bg_color = chip_col
		cs.set_corner_radius_all(20)
		cs.set_border_width_all(1)
		cs.border_color = Color(1, 1, 1, 0.45) if (sk["card"] as Color).get_luminance() > 0.42 else Color(1, 1, 1, 0.10)
		cs.content_margin_left = 16
		cs.content_margin_right = 14
		cs.content_margin_top = 12
		cs.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", cs)
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		var who := Label.new()
		who.text = "我" if str(it.get("role", "")) == "user" else "牛牛"
		who.add_theme_font_override("font", fnt)
		who.add_theme_font_size_override("font_size", 15)
		who.add_theme_color_override("font_color", sk["accent"])
		top.add_child(who)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(sp)
		var tl := Label.new()
		tl.text = host._chat_ts_text(ts)
		tl.add_theme_font_override("font", fnt)
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", sk["sub"])
		top.add_child(tl)
		var del := Button.new()
		del.text = "🗑"
		del.tooltip_text = "删除这一条"
		del.custom_minimum_size = Vector2(30, 28)
		del.flat = true
		del.add_theme_font_override("font", fnt)
		del.add_theme_font_size_override("font_size", 16)
		del.add_theme_color_override("font_color", sk["sub"])
		del.add_theme_color_override("font_hover_color", sk["accent"])
		del.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		host._wire_cursor(del, DisplayServer.CURSOR_POINTING_HAND)
		del.pressed.connect(host._delete_chat_item.bind(idx))
		top.add_child(del)
		row.add_child(top)
		var thumb := str(it.get("thumb", ""))
		if thumb != "" and FileAccess.file_exists(thumb):
			var him := Image.load_from_file(thumb)
			if him != null and not him.is_empty():
				var htr := TextureRect.new()
				htr.texture = ImageTexture.create_from_image(him)
				htr.custom_minimum_size = Vector2(120, 120)
				htr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				htr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				htr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				row.add_child(htr)
		var ll := Label.new()
		var txt2 := str(it.get("text", "")).strip_edges()
		if txt2 == "" and str(it.get("image", "")) != "":
			txt2 = "［表情包］" if str(it.get("kind", "")) == "sticker" else "［图片］"
		var full := txt2.replace("\n", " ")
		ll.text = full if full.length() <= 90 else full.substr(0, 90) + "…"
		ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ll.max_lines_visible = 2
		ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ll.add_theme_font_override("font", fnt)
		ll.add_theme_font_size_override("font_size", 18)
		ll.add_theme_color_override("font_color", sk["text"])
		ll.add_theme_constant_override("line_spacing", 4)
		row.add_child(ll)
		host.chat_hist_box.add_child(card)
	if host.chat_hist_more:
		host.chat_hist_more.visible = start > 0
		host.chat_hist_more.text = "加载更早的 30 条"
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(1, 150)
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.chat_hist_box.add_child(tail)
	host._hist_scroll_bottom.call_deferred()


