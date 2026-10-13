## 背包：物品列表 + 选中宠物立绘属性 + 圆形进化按钮
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _list: ItemList
var _info: RichTextLabel
var _party: ItemList
var _sprite: TextureRect
var _mon_info: RichTextLabel
var _evo_btn: Button
var _item_ids: Array = []
var _party_sel: int = 0

func _ready() -> void:
	add_to_group("bag_ui")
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
	for g in ["pause_menu", "box_ui", "party_ui", "hero_ui", "dex_ui", "world_map_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	visible = true
	_party_sel = 0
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
	title.text = "背包"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	title.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	head.add_child(title)
	var exit_top: Button = UiChromeScr.make_exit_btn("退出背包 ✕")
	exit_top.pressed.connect(close_ui)
	head.add_child(exit_top)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(140, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var il := Label.new()
	il.text = "物品"
	il.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	left.add_child(il)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_list)
	_list.item_selected.connect(_on_item_sel)
	left.add_child(_list)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.custom_minimum_size = Vector2(0, 96)
	_info.fit_content = false
	_info.scroll_active = true
	_info.add_theme_font_size_override("normal_font_size", UiChromeScr.FS_SMALL)
	left.add_child(_info)

	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(120, 0)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(mid)
	var pl := Label.new()
	pl.text = "队伍目标"
	pl.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	mid.add_child(pl)
	_party = ItemList.new()
	_party.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_party)
	_party.item_selected.connect(_on_party_sel)
	mid.add_child(_party)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 120)
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.12, 0.16, 0.24, 1)
	fs.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	right.add_child(frame)
	_sprite = TextureRect.new()
	_sprite.custom_minimum_size = Vector2(110, 110)
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	frame.add_child(_sprite)

	_mon_info = RichTextLabel.new()
	_mon_info.bbcode_enabled = true
	_mon_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mon_info.scroll_active = true
	_mon_info.custom_minimum_size = Vector2(0, 96)
	_mon_info.add_theme_font_size_override("normal_font_size", UiChromeScr.FS_SMALL)
	right.add_child(_mon_info)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	right.add_child(row)

	_evo_btn = _make_round_action("进化", Color(0.95, 0.45, 0.75, 0.95))
	_evo_btn.pressed.connect(_on_evolve)
	row.add_child(_evo_btn)

	var use_btn := Button.new()
	use_btn.text = "使用物品"
	use_btn.custom_minimum_size = Vector2(88, 26)
	use_btn.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	use_btn.pressed.connect(_on_use)
	row.add_child(use_btn)

func _make_round_action(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(44, 44)
	var n := StyleBoxFlat.new()
	n.bg_color = color
	n.set_corner_radius_all(28)
	n.border_color = UiChromeScr.GOLD
	n.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = color.lightened(0.12)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	return b

func _refresh() -> void:
	_item_ids.clear()
	_list.clear()
	var keys: Array = GameState.bag.keys()
	keys.sort_custom(func(a, b): return _sort_key(str(a)) < _sort_key(str(b)))
	var mon: MonsterInstance = null
	if _party_sel >= 0 and _party_sel < GameState.party.size():
		mon = GameState.party[_party_sel]
	for id0 in keys:
		var id := str(id0)
		var cnt := int(GameState.bag.get(id, 0))
		if cnt <= 0:
			continue
		# 所有道具都显示（含精灵球）；不可用的标灰
		_item_ids.append(id)
		var label := "%s x%d" % [DataDB.item_cn(id), cnt]
		var usable := mon == null or _item_usable_for(id, mon)
		if not usable:
			label = "· %s（暂不可用）" % label
		var idx := _list.add_item(label)
		if not usable:
			_list.set_item_custom_fg_color(idx, Color(0.62, 0.66, 0.74, 1))
		else:
			_list.set_item_custom_fg_color(idx, Color(0.95, 0.96, 1.0, 1))
	if _item_ids.is_empty():
		_info.text = "背包是空的"
	elif _list.item_count > 0:
		var keep := _list.get_selected_items()
		var sel := keep[0] if not keep.is_empty() else 0
		sel = clampi(sel, 0, _list.item_count - 1)
		_list.select(sel)
		_on_item_sel(sel)
	_party.clear()
	for i in GameState.party.size():
		var m: MonsterInstance = GameState.party[i]
		var mark := "◆" if m.can_evolve_now() else " "
		_party.add_item("%s%d.%s 等级%d" % [mark, i + 1, m.nickname, m.level])
	if GameState.party.size() > 0:
		_party_sel = clampi(_party_sel, 0, GameState.party.size() - 1)
		_party.select(_party_sel)
		_refresh_mon()
	else:
		_sprite.texture = null
		_mon_info.text = "队伍为空"
		_evo_btn.disabled = true

func _item_usable_for(id: String, mon: MonsterInstance) -> bool:
	## 返回是否可在背包里对「当前宝可梦」使用（球只在战斗中用）
	if DataDB.is_ball_item(id):
		return false
	if id in ["repel", "escape_rope"]:
		return false
	if DataDB.is_heal_item(id):
		if id in ["revive", "max_revive"]:
			return mon.is_fainted()
		if id == "full_heal":
			return true
		if id == "full_restore":
			return mon.current_hp < mon.max_hp or mon.is_fainted()
		return (not mon.is_fainted()) and mon.current_hp < mon.max_hp
	if DataDB.is_level_item(id):
		return mon.level < MonsterInstance.MAX_LEVEL
	if DataDB.is_evo_item(id):
		return mon.can_use_evo_item(id)
	return true

func _sort_key(id: String) -> String:
	# 捕捉球置顶，方便查找
	if DataDB.is_ball_item(id):
		return "0_" + id
	if DataDB.is_heal_item(id):
		return "1_" + id
	if DataDB.is_level_item(id):
		return "2_" + id
	if DataDB.is_evo_item(id):
		return "3_" + id
	return "9_" + id

func _on_item_sel(idx: int) -> void:
	if idx < 0 or idx >= _item_ids.size():
		return
	var id := str(_item_ids[idx])
	var mon: MonsterInstance = null
	if _party_sel >= 0 and _party_sel < GameState.party.size():
		mon = GameState.party[_party_sel]
	var usable := mon == null or _item_usable_for(id, mon)
	var use_hint := ""
	if DataDB.is_ball_item(id):
		use_hint = "\n[color=#8cf]使用场合：野生战斗中打开背包投掷[/color]"
	elif id in ["repel", "escape_rope"]:
		use_hint = "\n[color=#8cf]使用场合：大地图 / 场景中[/color]"
	elif not usable and mon != null:
		use_hint = "\n[color=#f96]当前选中的宝可梦暂时无法使用此道具[/color]"
	elif usable:
		use_hint = "\n[color=#8f8]可对当前宝可梦使用[/color]"
	_info.text = "[color=#ffd080]%s[/color]  ×%d\n[color=#aaa]%s[/color]\n%s%s" % [
		DataDB.item_cn(id), int(GameState.bag.get(id, 0)),
		DataDB.item_category_cn(id),
		DataDB.item_desc(id),
		use_hint,
	]

func _on_party_sel(idx: int) -> void:
	_party_sel = idx
	_refresh()

func _refresh_mon() -> void:
	if _party_sel < 0 or _party_sel >= GameState.party.size():
		_sprite.texture = null
		_mon_info.text = ""
		_evo_btn.disabled = true
		return
	var m: MonsterInstance = GameState.party[_party_sel]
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
	var evo_txt := ""
	if sp:
		evo_txt = MonsterInstance.format_evolution_conditions(sp)
	var ready := m.get_ready_evolutions()
	var ready_s := ""
	if ready.size() > 0:
		ready_s = "\n[color=#7f7]可进化：%s[/color]" % str(ready[0].get("label", ""))
	var exp_need := m.exp_to_next()
	var exp_s := "经验 满级" if exp_need <= 0 else "经验 %d/%d（%.0f%%）" % [m.exp, exp_need, m.exp_progress() * 100.0]
	_mon_info.text = "[color=#faf]%s[/color] 等级%d/%d  %s\n%s\n体力 %d/%d  攻%d 防%d 特攻%d 特防%d 速%d\n%s\n[color=#fc8]进化[/color] %s%s" % [
		m.nickname, m.level, MonsterInstance.MAX_LEVEL, type_s, exp_s, m.current_hp, m.max_hp,
		m.atk, m.defense, m.spa, m.spd, m.spe, m.growth_summary(), evo_txt, ready_s
	]
	_evo_btn.disabled = not m.can_evolve_now()
	_evo_btn.modulate = Color(1, 1, 1, 1) if not _evo_btn.disabled else Color(0.5, 0.5, 0.55, 0.7)


func _on_evolve() -> void:
	if _party_sel < 0 or _party_sel >= GameState.party.size():
		return
	var m: MonsterInstance = GameState.party[_party_sel]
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
		GameState.request_move_learn_ui()
	_refresh()

func _on_use() -> void:
	var idxs := _list.get_selected_items()
	if idxs.is_empty() or _item_ids.is_empty():
		GameState.toast("请选择物品")
		return
	var id := str(_item_ids[idxs[0]])
	if _party_sel < 0 or _party_sel >= GameState.party.size():
		if DataDB.is_ball_item(id):
			GameState.toast("精灵球请在战斗中使用")
		else:
			GameState.toast("请选择队伍中的宝可梦")
		return
	var mon: MonsterInstance = GameState.party[_party_sel]
	if DataDB.is_heal_item(id):
		if mon.current_hp >= mon.max_hp and id != "full_heal":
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
	if DataDB.is_ball_item(id):
		GameState.toast("精灵球请在战斗中使用")
		return
	if DataDB.is_evo_item(id):
		if not mon.can_use_evo_item(id):
			GameState.toast("这只宝可梦不能用此道具进化")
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

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()
