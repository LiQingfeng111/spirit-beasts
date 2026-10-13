## 队伍：列表 + 立绘属性 + 成长 + 圆形进化 + 直接用道具 + 退出
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _list: ItemList
var _item_list: ItemList
var _sprite: TextureRect
var _info: RichTextLabel
var _evo_btn: Button
var _sel: int = 0
var _item_ids: Array = []
var _item_sel: int = 0
var _learn_btn: Button

func _ready() -> void:
	add_to_group("party_ui")
	visible = false
	layer = 42
	_build()
	get_tree().root.size_changed.connect(_layout)

func _layout() -> void:
	if _panel:
		UiChromeScr.place_bag_panel(_panel)

func close_ui() -> void:
	visible = false

func open_ui() -> void:
	call_deferred("_layout")
	for g in ["pause_menu", "bag_ui", "box_ui", "hero_ui", "dex_ui", "world_map_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	visible = true
	_sel = 0
	_layout()
	_refresh()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	UiChromeScr.make_dim(self, close_ui)

	var inner: Control = UiChromeScr.make_bag_shell(self, "PanelMain")
	_panel = get_node("PanelMain")
	_layout()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "队伍（最多 6 只）"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	title.add_theme_color_override("font_color", Color(1, 0.8, 0.95))
	head.add_child(title)
	var close_x: Button = UiChromeScr.make_exit_btn("退出队伍 ✕")
	close_x.pressed.connect(close_ui)
	head.add_child(close_x)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(160, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var pl := Label.new()
	pl.text = "出战队伍"
	pl.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	left.add_child(pl)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_list)
	_list.item_selected.connect(func(i): _sel = i; _show_detail())
	left.add_child(_list)

	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(120, 0)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(mid)
	var il := Label.new()
	il.text = "可用道具"
	il.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	mid.add_child(il)
	_item_list = ItemList.new()
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_item_list)
	_item_list.item_selected.connect(func(i): _item_sel = i)
	mid.add_child(_item_list)
	var use_btn := Button.new()
	use_btn.text = "对选中宠使用"
	use_btn.custom_minimum_size = Vector2(0, 24)
	use_btn.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	use_btn.pressed.connect(_on_use_item)
	mid.add_child(use_btn)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 120)
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.16, 0.1, 0.18, 1)
	fs.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	right.add_child(frame)
	_sprite = TextureRect.new()
	_sprite.custom_minimum_size = Vector2(110, 110)
	_sprite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sprite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(_sprite)

	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.scroll_active = true
	_info.custom_minimum_size = Vector2(0, 48)
	_info.add_theme_font_size_override("normal_font_size", UiChromeScr.FS_SMALL)
	right.add_child(_info)

	var erow := HBoxContainer.new()
	erow.alignment = BoxContainer.ALIGNMENT_CENTER
	erow.add_theme_constant_override("separation", 6)
	right.add_child(erow)
	_evo_btn = _make_round("进化", Color(0.95, 0.42, 0.72, 0.95))
	_evo_btn.pressed.connect(_on_evolve)
	erow.add_child(_evo_btn)
	_learn_btn = Button.new()
	_learn_btn.text = "处理待学技能"
	_learn_btn.custom_minimum_size = Vector2(0, 32)
	_learn_btn.pressed.connect(_on_learn_pending)
	erow.add_child(_learn_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	right.add_child(row)
	for spec in [["上移", _move_up], ["下移", _move_down], ["送仓库", _to_box], ["伤药", _heal_one]]:
		var b := Button.new()
		b.text = str(spec[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 24)
		b.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
		b.pressed.connect(spec[1])
		row.add_child(b)

func _make_round(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(44, 44)
	b.focus_mode = Control.FOCUS_NONE
	var n := StyleBoxFlat.new()
	n.bg_color = color
	n.set_corner_radius_all(28)
	n.set_border_width_all(2)
	n.border_color = Color(1, 1, 1, 0.7)
	var h: StyleBoxFlat = n.duplicate()
	h.bg_color = color.lightened(0.12)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	return b

func _refresh() -> void:
	_list.clear()
	for i in GameState.party.size():
		var m: MonsterInstance = GameState.party[i]
		var mark := "★" if i == 0 else str(i + 1)
		var evo := "◆" if m.can_evolve_now() else " "
		_list.add_item("%s%s %s  等级%d  %d/%d" % [evo, mark, m.nickname, m.level, m.current_hp, m.max_hp])
	_item_ids.clear()
	_item_list.clear()
	var keys: Array = GameState.bag.keys()
	keys.sort()
	var mon: MonsterInstance = null
	if _sel >= 0 and _sel < GameState.party.size():
		mon = GameState.party[_sel]
	for k in keys:
		var id := str(k)
		var n := int(GameState.bag[k])
		if n <= 0:
			continue
		if not (DataDB.is_heal_item(id) or DataDB.is_level_item(id) or DataDB.is_evo_item(id)):
			continue
		if mon != null:
			if DataDB.is_heal_item(id) and mon.current_hp >= mon.max_hp and id != "full_heal":
				continue
			if DataDB.is_evo_item(id) and not mon.can_use_evo_item(id):
				continue
			if DataDB.is_level_item(id) and mon.level >= MonsterInstance.MAX_LEVEL and id.begins_with("level_stone"):
				continue
		_item_ids.append(id)
		_item_list.add_item("%s ×%d" % [DataDB.item_cn(id), n])
	if GameState.party.is_empty():
		_sprite.texture = null
		_info.text = "队伍为空。去找博士选初始，或从仓库取出。"
		_evo_btn.disabled = true
		_evo_btn.modulate = Color(0.5, 0.5, 0.55, 0.7)
	else:
		_sel = clampi(_sel, 0, GameState.party.size() - 1)
		_list.select(_sel)
		_show_detail()
	if _item_ids.size() > 0:
		_item_sel = clampi(_item_sel, 0, _item_ids.size() - 1)
		_item_list.select(_item_sel)

func _show_detail() -> void:
	if _sel < 0 or _sel >= GameState.party.size():
		return
	var m: MonsterInstance = GameState.party[_sel]
	var sp: SpeciesData = DataDB.get_species(m.species_id)
	if sp:
		sp.ensure_textures()
		_sprite.texture = DataDB.load_poke_texture("front", sp.sprite_id, sp.id)
		if _sprite.texture == null:
			_sprite.texture = sp.front_texture
	var type_s := ""
	if sp:
		type_s = DataDB.element_cn(sp.element)
		if sp.element2 != "":
			type_s += "/" + DataDB.element_cn(sp.element2)
	var moves := ""
	for i in m.moves.size():
		var mv = m.moves[i]
		var md: MoveData = DataDB.get_move(str(mv.get("id", "")))
		var mn := md.display_name if md else str(mv.get("id", "?"))
		var el := DataDB.element_cn(md.element) if md else "?"
		var powv := md.power if md else 0
		moves += "%d. %s [%s] 威力%d  PP %d/%d\n" % [
			i + 1, mn, el, powv, int(mv.get("pp", 0)), int(mv.get("max_pp", 0))
		]
	var up := m.upcoming_learnset(6)
	var up_s := ""
	if up.size() > 0:
		up_s = "[color=#8cf]即将可学：[/color]"
		for u in up:
			up_s += " Lv%d %s ·" % [int(u.get("level", 0)), str(u.get("name", ""))]
		up_s = up_s.rstrip(" ·") + "\n"
	if m.has_pending_moves():
		up_s += "[color=#f96]有待处理的新技能！请点「处理待学技能」[/color]\n"
	var evo_txt := MonsterInstance.format_evolution_conditions(sp) if sp else "无"
	var ready := m.get_ready_evolutions()
	var ready_s := ""
	if ready.size() > 0:
		ready_s = "\n[color=#7f7]可进化：%s[/color]" % str(ready[0].get("label", ""))
	_info.text = "[color=#faf]%s[/color]  等级%d/%d  %s\n体力 %d/%d  攻%d 防%d 特攻%d 特防%d 速%d\n%s\n技能：\n%s%s[color=#fc8]进化[/color] %s%s" % [
		m.nickname, m.level, MonsterInstance.MAX_LEVEL, type_s, m.current_hp, m.max_hp,
		m.atk, m.defense, m.spa, m.spd, m.spe, m.growth_summary(), moves, up_s, evo_txt, ready_s
	]
	_evo_btn.disabled = not m.can_evolve_now()
	_evo_btn.modulate = Color(1, 1, 1, 1) if not _evo_btn.disabled else Color(0.5, 0.5, 0.55, 0.7)
	if _learn_btn:
		_learn_btn.visible = m.has_pending_moves()
		_learn_btn.disabled = not m.has_pending_moves()

func _on_use_item() -> void:
	if _sel < 0 or _sel >= GameState.party.size():
		GameState.toast("请选择宝可梦")
		return
	if _item_ids.is_empty():
		GameState.toast("没有可用道具")
		return
	var idxs := _item_list.get_selected_items()
	var ii := idxs[0] if idxs.size() > 0 else _item_sel
	ii = clampi(ii, 0, _item_ids.size() - 1)
	var id := str(_item_ids[ii])
	var mon: MonsterInstance = GameState.party[_sel]
	if DataDB.is_heal_item(id):
		if mon.current_hp >= mon.max_hp:
			GameState.toast("体力已满")
			return
		if not GameState.use_item(id):
			return
		match id:
			"potion":
				mon.current_hp = mini(mon.max_hp, mon.current_hp + 20)
			"super_potion":
				mon.current_hp = mini(mon.max_hp, mon.current_hp + 50)
			"hyper_potion":
				mon.current_hp = mini(mon.max_hp, mon.current_hp + 120)
			"max_potion":
				mon.current_hp = mon.max_hp
			_:
				mon.current_hp = mini(mon.max_hp, mon.current_hp + 20)
		GameState.party_changed.emit()
		GameState.toast("%s 回复了 HP" % mon.nickname)
		_refresh()
		return
	if DataDB.is_level_item(id):
		if mon.level >= MonsterInstance.MAX_LEVEL and id.begins_with("level_stone"):
			GameState.toast("已达满级")
			return
		if not GameState.use_item(id):
			return
		var logs2: Array = mon.try_use_level_item(id)
		if logs2.is_empty():
			GameState.add_item(id, 1)
			GameState.toast("没有效果")
		else:
			GameState.party_changed.emit()
			for line in logs2:
				GameState.toast(str(line))
		_refresh()
		return
	if DataDB.is_evo_item(id):
		if not mon.can_use_evo_item(id):
			GameState.toast("不能用此道具进化")
			return
		if not GameState.use_item(id):
			return
		var logs: Array = mon.try_evolve_with_item(id)
		if logs.is_empty():
			GameState.add_item(id, 1)
			GameState.toast("没有变化")
		else:
			GameState.party_changed.emit()
			for line in logs:
				GameState.toast(str(line))
		_refresh()
		return
	GameState.toast("无法使用")

func _on_evolve() -> void:
	if _sel < 0 or _sel >= GameState.party.size():
		return
	var m: MonsterInstance = GameState.party[_sel]
	if not m.can_evolve_now():
		GameState.toast("尚未满足进化条件")
		return
	var logs: Array = m.try_evolve_now()
	if logs.is_empty():
		GameState.toast("进化失败")
	else:
		GameState.party_changed.emit()
		for line in logs:
			GameState.toast(str(line))
	_refresh()

func _move_up() -> void:
	if _sel <= 0 or GameState.party.size() < 2:
		return
	var tmp = GameState.party[_sel - 1]
	GameState.party[_sel - 1] = GameState.party[_sel]
	GameState.party[_sel] = tmp
	_sel -= 1
	GameState.party_changed.emit()
	_refresh()

func _move_down() -> void:
	if _sel < 0 or _sel >= GameState.party.size() - 1:
		return
	var tmp = GameState.party[_sel + 1]
	GameState.party[_sel + 1] = GameState.party[_sel]
	GameState.party[_sel] = tmp
	_sel += 1
	GameState.party_changed.emit()
	_refresh()

func _to_box() -> void:
	if GameState.party.size() <= 0:
		return
	if GameState.party.size() <= 1:
		GameState.toast("至少保留一只在队伍中")
		return
	GameState.toast(GameState.deposit(_sel))
	_sel = clampi(_sel, 0, maxi(0, GameState.party.size() - 1))
	_refresh()

func _heal_one() -> void:
	if _sel < 0 or _sel >= GameState.party.size():
		return
	var m: MonsterInstance = GameState.party[_sel]
	if GameState.use_item("super_potion"):
		m.current_hp = mini(m.max_hp, m.current_hp + 50)
		GameState.toast("使用了好伤药")
	elif GameState.use_item("potion"):
		m.current_hp = mini(m.max_hp, m.current_hp + 20)
		GameState.toast("使用了伤药")
	else:
		GameState.toast("没有伤药了")
		return
	GameState.party_changed.emit()
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_ui()
		get_viewport().set_input_as_handled()

func _on_learn_pending() -> void:
	close_ui()
	GameState.request_move_learn_ui()
