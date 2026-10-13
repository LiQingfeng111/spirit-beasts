## 分布图鉴：各地野生、训练家、道馆与玩法提示
extends CanvasLayer

const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _list: ItemList
var _detail: RichTextLabel
var _data: Dictionary = {}
var _maps: Array = []
func _ready() -> void:
	add_to_group("distribution_ui")
	visible = false
	layer = 37
	_build()
	_load()
	get_tree().root.size_changed.connect(_layout)

func _layout() -> void:
	if _panel:
		UiChromeScr.place_bag_panel(_panel)

func close_ui() -> void:
	visible = false

func open_ui() -> void:
	call_deferred("_layout")
	visible = true
	_layout()
	_load()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	UiChromeScr.make_dim(self, close_ui)
	var inner: Control = UiChromeScr.make_bag_shell(self, "PanelMain")
	_panel = get_node("PanelMain")
	_layout()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "野生分布 / 道馆 / 玩法"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	title.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	head.add_child(title)
	var guide_btn := Button.new()
	guide_btn.text = "总玩法"
	guide_btn.custom_minimum_size = Vector2(56, 22)
	guide_btn.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	guide_btn.focus_mode = Control.FOCUS_NONE
	guide_btn.pressed.connect(_show_play_guide)
	head.add_child(guide_btn)
	var exit_btn: Button = UiChromeScr.make_exit_btn("退出 ✕")
	exit_btn.pressed.connect(close_ui)
	head.add_child(exit_btn)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(150, 0)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_list)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_sel)
	body.add_child(_list)
	_detail = RichTextLabel.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.fit_content = false
	_detail.scroll_active = true
	_detail.bbcode_enabled = true
	_detail.add_theme_font_size_override("normal_font_size", UiChromeScr.FS_SMALL)
	body.add_child(_detail)
	var close2: Button = UiChromeScr.make_exit_btn("退出 ✕")
	close2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close2.pressed.connect(close_ui)
	root.add_child(close2)

func _load() -> void:
	var path := "res://data/distribution.json"
	if not FileAccess.file_exists(path):
		_detail.text = "暂无分布数据"
		return
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		_detail.text = "分布数据损坏"
		return
	_data = parsed
	_maps = _data.get("maps", [])
	_list.clear()
	for m in _maps:
		if typeof(m) != TYPE_DICTIONARY:
			continue
		var mark := ""
		if bool(GameState.visited_maps.get(str(m.get("id", "")), false)):
			mark = "✓ "
		var tags: Array = m.get("tags", [])
		var tag_s := ""
		if tags.size() > 0:
			tag_s = " ·" + str(tags[0])
		_list.add_item("%s%s%s" % [mark, str(m.get("name", m.get("id", ""))), tag_s])
	if _list.item_count > 0:
		_list.select(0)
		_on_sel(0)
	else:
		_show_play_guide()

func _show_play_guide() -> void:
	var txt := "[color=#ffd070]%s[/color]\n%s\n\n[color=#8cf]总玩法说明[/color]\n" % [
		str(_data.get("title", "分布与玩法")), str(_data.get("intro", ""))
	]
	var guide: Array = _data.get("play_guide", [])
	if guide.is_empty():
		txt += "· 草丛遇敌；N 世界地图；V 本界面；钓鱼点交互甩竿。\n"
	else:
		for g in guide:
			txt += "· %s\n" % str(g)
	txt += "\n[color=#aaa]左侧点地图名查看详细野生/训练家/钓鱼/传说。[/color]"
	_detail.text = txt

func _on_sel(idx: int) -> void:
	if idx < 0 or idx >= _maps.size():
		return
	var m: Dictionary = _maps[idx]
	var visited := bool(GameState.visited_maps.get(str(m.get("id", "")), false))
	var txt := "[color=#ffd070]%s[/color]  ·  %s\n状态：%s\n" % [
		str(m.get("name", "")), str(m.get("region", "")), "已访问" if visited else "未访问"
	]
	var tags: Array = m.get("tags", [])
	if tags.size() > 0:
		txt += "标签："
		for i in tags.size():
			if i > 0:
				txt += " / "
			txt += str(tags[i])
		txt += "\n"
	var tips: Array = m.get("tips", [])
	if tips.size() > 0:
		txt += "\n[color=#8cf]玩法[/color]\n"
		for t in tips:
			txt += "· %s\n" % str(t)
	txt += "\n[color=#8f8]野生分布（草丛）[/color]\n"
	var encs: Array = m.get("encounters", [])
	if encs.is_empty():
		txt += "（无草丛遭遇）\n"
	else:
		for e in encs:
			if typeof(e) != TYPE_DICTIONARY:
				continue
			txt += "· %s  等级%d-%d  出现权重%d\n" % [
				_species_label(e), int(e.get("min_lv", 1)), int(e.get("max_lv", 1)), int(e.get("weight", 0))
			]
	var fish: Array = m.get("fish", [])
	if fish.size() > 0:
		txt += "\n[color=#6cf]钓鱼可出[/color]\n"
		for fsh in fish:
			txt += "· %s\n" % _species_label(fsh)
	var items: Array = m.get("items", [])
	if items.size() > 0:
		txt += "\n[color=#fc6]可拾取道具[/color]\n"
		for it in items:
			txt += "· %s\n" % _item_label(it)
	var legs: Array = m.get("legends", [])
	if legs.size() > 0:
		txt += "\n[color=#f6f]定点传说[/color]\n"
		for lg in legs:
			txt += "· %s\n" % _species_label(lg)
	txt += "\n[color=#f88]训练家 / 道馆[/color]\n"
	var trs: Array = m.get("trainers", [])
	if trs.is_empty():
		txt += "（无）\n"
	else:
		for t in trs:
			if typeof(t) != TYPE_DICTIONARY:
				continue
			var kind := str(t.get("kind", "trainer"))
			var badge := str(t.get("badge", ""))
			var head := str(t.get("name", ""))
			if kind == "gym":
				head = "【道馆】" + head
				if badge != "":
					head += "（%s）" % DataDB.badge_cn(badge)
			txt += "· %s\n" % head
			for p in t.get("party", []):
				if typeof(p) == TYPE_DICTIONARY:
					txt += "    - %s 等级%d\n" % [_species_label(p), int(p.get("level", 1))]
	_detail.text = txt


func _species_label(raw: Variant) -> String:
	if typeof(raw) == TYPE_DICTIONARY:
		var d: Dictionary = raw
		var nm := str(d.get("name", "")).strip_edges()
		if nm != "" and not _is_ascii_id(nm):
			return nm
		var sid := str(d.get("species", d.get("species_id", d.get("id", ""))))
		return DataDB.species_cn(sid, nm if nm != "" else sid)
	var s := str(raw).strip_edges()
	if s == "":
		return "未知"
	if not _is_ascii_id(s):
		return s
	return DataDB.species_cn(s, s)


func _item_label(raw: Variant) -> String:
	var s := str(raw).strip_edges()
	if s == "":
		return "未知物品"
	# 可能是 "moon_stone x1" 或纯 id
	var parts := s.split(" ", false)
	if parts.size() >= 1 and _is_ascii_id(str(parts[0])):
		var cn := DataDB.item_cn(str(parts[0]))
		if parts.size() > 1:
			var rest := ""
			for i in range(1, parts.size()):
				if i > 1:
					rest += " "
				rest += str(parts[i])
			return cn + " " + rest
		return cn
	if _is_ascii_id(s):
		return DataDB.item_cn(s)
	return s


func _is_ascii_id(s: String) -> bool:
	if s == "":
		return false
	for i in s.length():
		var c := s.unicode_at(i)
		if c > 127:
			return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_V):
		close_ui()
		get_viewport().set_input_as_handled()
