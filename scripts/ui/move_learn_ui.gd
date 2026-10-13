## 技能学习：升级学招时技能位满 → 选择替换或放弃
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _title: Label
var _new_info: RichTextLabel
var _old_list: ItemList
var _hint: Label
var _mon: MonsterInstance = null
var _new_id: String = ""
var _party_index: int = -1

func _ready() -> void:
	add_to_group("move_learn_ui")
	visible = false
	layer = 55
	_build()
	get_tree().root.size_changed.connect(_layout)
	if not GameState.move_learn_requested.is_connected(_on_req):
		GameState.move_learn_requested.connect(_on_req)

func _on_req() -> void:
	open_next()

func _layout() -> void:
	if _panel:
		UiChromeScr.place_bag_panel(_panel)

func close_ui() -> void:
	visible = false
	_mon = null
	_new_id = ""

func open_ui() -> void:
	open_next()

func open_next() -> void:
	_mon = null
	_new_id = ""
	_party_index = -1
	for i in GameState.party.size():
		var m: MonsterInstance = GameState.party[i]
		if m == null or not (m is MonsterInstance):
			continue
		if not m.has_pending_moves():
			continue
		var nid := m.peek_pending_move()
		# pop_next doesn't remove - it only peeks. Fix: peek without remove
		# actually pop_next_pending_move returns without removing in my impl - check
		# I implemented pop as peek without remove until replace/skip. Good - but named pop.
		# Re-read: pop_next_pending_move returns id but does NOT remove until erase in replace/skip.
		# But it removes invalid ones. For valid it returns pending_moves[0] without remove. OK.
		if nid == "":
			continue
		# ensure still in queue
		if not m.pending_moves.has(nid) and not m.pending_moves.is_empty():
			nid = str(m.pending_moves[0])
		if nid == "":
			continue
		_mon = m
		_new_id = nid
		_party_index = i
		break
	if _mon == null or _new_id == "":
		close_ui()
		return
	call_deferred("_layout")
	# close other UIs
	for g in ["pause_menu", "bag_ui", "box_ui", "party_ui", "hero_ui", "dex_ui", "world_map_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			else:
				n.visible = false
	visible = true
	_refresh()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	UiChromeScr.make_dim(self, func(): pass)  # 不允许点遮罩跳过，必须选择

	var inner: Control = UiChromeScr.make_bag_shell(self, "PanelMain")
	_panel = get_node("PanelMain")
	_layout()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)

	_title = Label.new()
	_title.text = "学习技能"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	_title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	root.add_child(_title)

	_new_info = RichTextLabel.new()
	_new_info.bbcode_enabled = true
	_new_info.fit_content = true
	_new_info.scroll_active = false
	_new_info.custom_minimum_size = Vector2(0, 72)
	root.add_child(_new_info)

	var lab := Label.new()
	lab.text = "选择要忘记的技能（点一项替换），或放弃学习："
	lab.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	root.add_child(lab)

	_old_list = ItemList.new()
	_old_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_old_list.custom_minimum_size = Vector2(0, 120)
	UiChromeScr.style_list(_old_list)
	_old_list.item_activated.connect(_on_replace)
	root.add_child(_old_list)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	root.add_child(row)

	var rep := Button.new()
	rep.text = "替换所选技能"
	rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep.custom_minimum_size = Vector2(0, 34)
	rep.pressed.connect(_on_replace_btn)
	row.add_child(rep)

	var skip := Button.new()
	skip.text = "放弃学习"
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.custom_minimum_size = Vector2(0, 34)
	skip.pressed.connect(_on_skip)
	row.add_child(skip)

	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
	_hint.text = "升级会按种族技能表学习新招。技能最多 4 个，满了就要替换或放弃。"
	root.add_child(_hint)

func _refresh() -> void:
	if _mon == null:
		return
	var md: MoveData = DataDB.get_move(_new_id)
	var nm := md.display_name if md else _new_id
	var el := DataDB.element_cn(md.element) if md else "?"
	var cat := DataDB.move_category_cn(md.category) if md else "?"
	var powv := md.power if md else 0
	var acc := md.accuracy if md else 100
	var pp := md.max_pp if md else 0
	var desc := md.description if md and md.description != "" else "升级可学技能"
	_title.text = "%s 想学新技能！" % _mon.nickname
	_new_info.text = "[color=#ffd080]新技能：%s[/color]\n属性 %s · %s · 威力 %d · 命中 %d · PP %d\n%s" % [
		nm, el, cat, powv, acc, pp, desc,
	]
	_old_list.clear()
	for i in _mon.moves.size():
		var mid := str(_mon.moves[i].get("id", ""))
		var omd: MoveData = DataDB.get_move(mid)
		if omd:
			_old_list.add_item("%d. %s  [%s/%s] 威力%d  PP%d" % [
				i + 1, omd.display_name, DataDB.element_cn(omd.element),
				DataDB.move_category_cn(omd.category), omd.power, omd.max_pp,
			])
		else:
			_old_list.add_item("%d. %s" % [i + 1, mid])
	if _old_list.item_count > 0:
		_old_list.select(0)

func _on_replace(idx: int) -> void:
	_do_replace(idx)

func _on_replace_btn() -> void:
	var sels := _old_list.get_selected_items()
	if sels.is_empty():
		GameState.toast("请先选择要忘记的技能")
		return
	_do_replace(sels[0])

func _do_replace(idx: int) -> void:
	if _mon == null or _new_id == "":
		return
	var msg := _mon.replace_move_slot(idx, _new_id)
	GameState.toast(msg)
	GameState.party_changed.emit()
	GameState.request_autosave("learn_move")
	# 同一只可能还有下一条 pending
	open_next()

func _on_skip() -> void:
	if _mon == null or _new_id == "":
		close_ui()
		return
	var msg := _mon.skip_pending_move(_new_id)
	GameState.toast(msg)
	GameState.party_changed.emit()
	GameState.request_autosave("skip_move")
	open_next()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		# 取消 = 放弃当前
		_on_skip()
		get_viewport().set_input_as_handled()
