## 仓库：金边面板 + 顶部退出 + 立绘属性进化
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _party_list: ItemList
var _box_list: ItemList
var _sprite: TextureRect
var _info: RichTextLabel
var _header: Label
var _evo_btn: Button
var _src_party: bool = true
var party_sel: int = 0
var box_sel: int = 0

func _ready() -> void:
	add_to_group("box_ui")
	visible = false
	layer = 43
	_build()
	get_tree().root.size_changed.connect(_layout)

func close_ui() -> void:
	visible = false

func open_ui() -> void:
	call_deferred("_layout")
	for g in ["pause_menu", "bag_ui", "party_ui", "hero_ui", "dex_ui", "world_map_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	visible = true
	party_sel = 0
	box_sel = 0
	_src_party = true
	_layout()
	_refresh()

func _layout() -> void:
	if _panel:
		UiChromeScr.place_bag_panel(_panel)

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
	_header = Label.new()
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	_header.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	head.add_child(_header)
	var exit_btn: Button = UiChromeScr.make_exit_btn("退出仓库 ✕")
	exit_btn.pressed.connect(close_ui)
	head.add_child(exit_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)

	var pcol := VBoxContainer.new()
	pcol.custom_minimum_size = Vector2(130, 0)
	pcol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(pcol)
	var pl := Label.new()
	pl.text = "队伍"
	pl.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	pcol.add_child(pl)
	_party_list = ItemList.new()
	_party_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_party_list)
	_party_list.item_selected.connect(_on_party_sel)
	pcol.add_child(_party_list)

	var bcol := VBoxContainer.new()
	bcol.custom_minimum_size = Vector2(160, 0)
	bcol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(bcol)
	var bl := Label.new()
	bl.text = "仓库"
	bl.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	bcol.add_child(bl)
	_box_list = ItemList.new()
	_box_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_list(_box_list)
	_box_list.item_selected.connect(_on_box_sel)
	bcol.add_child(_box_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 120)
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.1, 0.14, 0.18, 1)
	fs.border_color = Color(0.85, 0.7, 0.25, 0.7)
	fs.set_border_width_all(1)
	fs.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	right.add_child(frame)
	_sprite = TextureRect.new()
	_sprite.custom_minimum_size = Vector2(110, 110)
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
	right.add_child(erow)
	_evo_btn = Button.new()
	_evo_btn.text = "进化"
	_evo_btn.custom_minimum_size = Vector2(44, 44)
	_evo_btn.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.95, 0.42, 0.72, 0.95)
	n.set_corner_radius_all(28)
	n.border_color = UiChromeScr.GOLD
	n.set_border_width_all(2)
	_evo_btn.add_theme_stylebox_override("normal", n)
	_evo_btn.pressed.connect(_on_evolve)
	erow.add_child(_evo_btn)

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 5)
	root.add_child(acts)
	for spec in [["存入仓库", _deposit], ["取出队伍", _withdraw], ["交换", _swap]]:
		var b := Button.new()
		b.text = str(spec[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 24)
		b.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
		b.pressed.connect(spec[1])
		acts.add_child(b)

func _refresh() -> void:
	_header.text = "仓库  队%d/%d  仓%d/%d" % [
		GameState.party.size(), GameState.MAX_PARTY, GameState.box.size(), GameState.box_capacity()
	]
	_party_list.clear()
	for i in GameState.party.size():
		var m: MonsterInstance = GameState.party[i]
		var mark := "◆" if m.can_evolve_now() else " "
		_party_list.add_item("%s%d.%s 等级%d" % [mark, i + 1, m.nickname, m.level])
	_box_list.clear()
	for i in GameState.box.size():
		var m2: MonsterInstance = GameState.box[i]
		var mark2 := "◆" if m2.can_evolve_now() else " "
		_box_list.add_item("%s%d.%s 等级%d" % [mark2, i + 1, m2.nickname, m2.level])
	if _src_party and GameState.party.size() > 0:
		party_sel = clampi(party_sel, 0, GameState.party.size() - 1)
		_party_list.select(party_sel)
	elif (not _src_party) and GameState.box.size() > 0:
		box_sel = clampi(box_sel, 0, GameState.box.size() - 1)
		_box_list.select(box_sel)
	elif GameState.party.size() > 0:
		_src_party = true
		party_sel = 0
		_party_list.select(0)
	elif GameState.box.size() > 0:
		_src_party = false
		box_sel = 0
		_box_list.select(0)
	_show_selected()

func _on_party_sel(idx: int) -> void:
	_src_party = true
	party_sel = idx
	_show_selected()

func _on_box_sel(idx: int) -> void:
	_src_party = false
	box_sel = idx
	_show_selected()

func _current_mon() -> MonsterInstance:
	if _src_party:
		if party_sel < 0 or party_sel >= GameState.party.size():
			return null
		return GameState.party[party_sel]
	if box_sel < 0 or box_sel >= GameState.box.size():
		return null
	return GameState.box[box_sel]

func _show_selected() -> void:
	var m := _current_mon()
	if m == null:
		_sprite.texture = null
		_info.text = "空"
		_evo_btn.disabled = true
		return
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
	var evo_txt := MonsterInstance.format_evolution_conditions(sp) if sp else ""
	_info.text = "[color=#faf]%s[/color] 等级%d\n%s\n体力 %d/%d\n%s\n[color=#fc8]进化[/color] %s" % [
		m.nickname, m.level, type_s, m.current_hp, m.max_hp, m.growth_summary(), evo_txt
	]
	_evo_btn.disabled = not m.can_evolve_now()

func _on_evolve() -> void:
	var m := _current_mon()
	if m == null or not m.can_evolve_now():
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

func _deposit() -> void:
	if party_sel < 0 or party_sel >= GameState.party.size():
		GameState.toast("请选择队伍中的宝可梦")
		return
	if GameState.box.size() >= GameState.box_capacity():
		GameState.toast("仓库已满")
		return
	if GameState.party.size() <= 1:
		GameState.toast("队伍至少保留一只")
		return
	var m: MonsterInstance = GameState.party[party_sel]
	GameState.party.remove_at(party_sel)
	GameState.box.append(m)
	GameState.party_changed.emit()
	_src_party = false
	box_sel = GameState.box.size() - 1
	_refresh()

func _withdraw() -> void:
	if box_sel < 0 or box_sel >= GameState.box.size():
		GameState.toast("请选择仓库中的宝可梦")
		return
	if GameState.party.size() >= GameState.MAX_PARTY:
		GameState.toast("队伍已满")
		return
	var m: MonsterInstance = GameState.box[box_sel]
	GameState.box.remove_at(box_sel)
	GameState.party.append(m)
	GameState.party_changed.emit()
	_src_party = true
	party_sel = GameState.party.size() - 1
	_refresh()

func _swap() -> void:
	if party_sel < 0 or party_sel >= GameState.party.size():
		GameState.toast("请选择队伍宝可梦")
		return
	if box_sel < 0 or box_sel >= GameState.box.size():
		GameState.toast("请选择仓库宝可梦")
		return
	var a: MonsterInstance = GameState.party[party_sel]
	var b: MonsterInstance = GameState.box[box_sel]
	GameState.party[party_sel] = b
	GameState.box[box_sel] = a
	GameState.party_changed.emit()
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_ui()
		get_viewport().set_input_as_handled()
