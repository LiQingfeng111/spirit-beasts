## 左侧任务引导：章节 / 地区 / 当前目标
extends CanvasLayer

const PANEL_W := 218.0

var _panel: PanelContainer
var _chapter: Label
var _region: Label
var _title: Label
var _desc: Label
var _hint: Label
var _progress: Label
var _toggle: Button
var _track_btn: Button
var _collapsed: bool = false
var _last_quest_id: String = ""
var _boot: bool = true

func _ready() -> void:
	add_to_group("quest_ui")
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	if not GameState.flags_changed.is_connected(_refresh):
		GameState.flags_changed.connect(_refresh)
	if not GameState.party_changed.is_connected(_refresh):
		GameState.party_changed.connect(_refresh)
	if not GameState.battle_ended.is_connected(_on_battle_ended):
		GameState.battle_ended.connect(_on_battle_ended)
	if not GameState.bag_changed.is_connected(_refresh):
		GameState.bag_changed.connect(_refresh)
	get_tree().root.size_changed.connect(_layout)
	_layout()
	_refresh()
	call_deferred("_maybe_intro_toast")

func _maybe_intro_toast() -> void:
	if not GameState.get_flag("got_starter") and not GameState.get_flag("intro_done"):
		GameState.toast("左侧「任务引导」：先去找博士·青木吧！")

func _on_battle_ended(result: String) -> void:
	if result in ["win", "catch"]:
		if not GameState.get_flag("first_battle_done"):
			GameState.set_flag("first_battle_done", true)
	_refresh()

func _build() -> void:
	for c in get_children():
		c.queue_free()

	_toggle = Button.new()
	_toggle.text = "任"
	_toggle.tooltip_text = "展开/收起任务引导"
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.custom_minimum_size = Vector2(28, 28)
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.12, 0.18, 0.28, 0.92)
	ts.border_color = Color(0.92, 0.78, 0.28, 1)
	ts.set_border_width_all(2)
	ts.set_corner_radius_all(8)
	_toggle.add_theme_stylebox_override("normal", ts)
	_toggle.add_theme_font_size_override("font_size", 12)
	_toggle.pressed.connect(_toggle_collapse)
	add_child(_toggle)

	_panel = PanelContainer.new()
	_panel.name = "QuestPanel"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.14, 0.88)
	st.border_color = Color(0.92, 0.78, 0.28, 0.95)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	st.shadow_color = Color(0, 0, 0, 0.35)
	st.shadow_size = 4
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	_panel.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var tag := Label.new()
	tag.text = "任务引导"
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	head.add_child(tag)
	var hide_b := Button.new()
	hide_b.text = "收起"
	hide_b.focus_mode = Control.FOCUS_NONE
	hide_b.custom_minimum_size = Vector2(40, 20)
	hide_b.add_theme_font_size_override("font_size", 10)
	hide_b.pressed.connect(_toggle_collapse)
	head.add_child(hide_b)

	_chapter = Label.new()
	_chapter.add_theme_font_size_override("font_size", 11)
	_chapter.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	_chapter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_chapter)

	_region = Label.new()
	_region.add_theme_font_size_override("font_size", 10)
	_region.add_theme_color_override("font_color", Color(0.7, 0.85, 0.75))
	_region.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_region)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 12)
	_title.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_title)

	_desc = Label.new()
	_desc.add_theme_font_size_override("font_size", 10)
	_desc.add_theme_color_override("font_color", Color(0.9, 0.92, 0.95))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_desc)

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 9)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.78, 0.55))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_hint)

	_progress = Label.new()
	_progress.add_theme_font_size_override("font_size", 9)
	_progress.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8))
	_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_progress)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	root.add_child(row)
	_track_btn = Button.new()
	_track_btn.text = "追踪目标"
	_track_btn.focus_mode = Control.FOCUS_NONE
	_track_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_track_btn.custom_minimum_size = Vector2(0, 22)
	_track_btn.add_theme_font_size_override("font_size", 10)
	_track_btn.pressed.connect(_on_track)
	row.add_child(_track_btn)
	var map_btn := Button.new()
	map_btn.text = "世界地图"
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.custom_minimum_size = Vector2(64, 22)
	map_btn.add_theme_font_size_override("font_size", 10)
	map_btn.pressed.connect(_on_open_map)
	row.add_child(map_btn)

func _layout() -> void:
	var vr := get_viewport().get_visible_rect().size
	var x := 8.0
	var y := 78.0
	_toggle.position = Vector2(x, y)
	_panel.position = Vector2(x, y)
	_panel.custom_minimum_size = Vector2(PANEL_W, 0)
	_panel.size = Vector2(PANEL_W, _panel.get_combined_minimum_size().y)
	var max_h := mini(260.0, vr.y * 0.42)
	if _panel.size.y > max_h:
		_panel.size.y = max_h
	_panel.visible = not _collapsed
	_toggle.visible = _collapsed

func _toggle_collapse() -> void:
	_collapsed = not _collapsed
	_layout()

func _on_track() -> void:
	var q: Dictionary = GameState.current_quest()
	if q.is_empty():
		GameState.toast("主线已完成，可自由探索。")
		return
	var mid := str(q.get("target_map", ""))
	if mid == "":
		GameState.toast("当前目标无需固定地点，看看提示即可。")
		return
	var nm := DataDB.map_cn(mid)
	var poi := str(q.get("poi", ""))
	GameState.start_navigation(mid, nm, poi)

func _on_open_map() -> void:
	var wm := get_tree().get_first_node_in_group("world_map_ui")
	if wm and wm.has_method("open_ui"):
		wm.open_ui()

func _refresh() -> void:
	var q: Dictionary = GameState.current_quest()
	var qid := str(q.get("id", "")) if not q.is_empty() else "__done__"
	if not _boot and qid != _last_quest_id and _last_quest_id != "":
		if q.is_empty():
			GameState.toast("主线目标全部完成！可以自由探索啦。")
		else:
			GameState.toast("任务更新：%s" % str(q.get("title", "")))
	_last_quest_id = qid
	_boot = false

	if q.is_empty():
		_chapter.text = "全部完成"
		_region.text = "地区：全境"
		_title.text = "目标：自由探索"
		_desc.text = "主线目标都完成啦。可继续挑战道馆、收集图鉴、世界地图旅行。"
		_hint.text = "提示：N 世界地图 · P 图鉴 · 右下角背包/队伍"
		_progress.text = "进度 100%"
		if _track_btn:
			_track_btn.disabled = true
			_track_btn.text = "已完成"
	else:
		_chapter.text = str(q.get("chapter", ""))
		_region.text = "地区：" + str(q.get("region", ""))
		_title.text = "目标：" + str(q.get("title", ""))
		_desc.text = str(q.get("desc", ""))
		_hint.text = "提示：" + str(q.get("hint", ""))
		_progress.text = "进度 %d/%d · %s" % [
			int(q.get("index", 0)) + 1,
			int(q.get("total", 1)),
			str(q.get("status", "进行中"))
		]
		if _track_btn:
			_track_btn.disabled = str(q.get("target_map", "")) == ""
			_track_btn.text = "追踪目标"
	call_deferred("_layout")

func _process(_dt: float) -> void:
	# 全屏 UI 打开时略微降低存在感（仍可看）
	var busy := false
	for g in ["dex_ui", "pause_menu", "box_ui", "world_map_ui", "starter_picker", "bag_ui", "party_ui", "hero_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			busy = true
			break
	var a := 0.35 if busy else 1.0
	if _panel:
		_panel.modulate.a = a
	if _toggle:
		_toggle.modulate.a = a
