## 宝可梦图鉴：紧凑比例 + 小字号 + 居中金边窗
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

const PAGE_SIZE := 18
const TYPE_FILTERS := [
	"全部属性", "一般", "火", "水", "电", "草", "冰", "格斗", "毒",
	"地面", "飞行", "超能力", "虫", "岩石", "幽灵", "龙", "恶", "钢", "妖精"
]
const STATUS_FILTERS := ["全部", "已收服", "见过", "未发现"]
const CATEGORY_FILTERS := ["全部分类", "普通", "传说", "幻之"]

var _status_idx: int = 0
var _type_idx: int = 0
var _region_idx: int = 0
var _category_idx: int = 0
var _search: String = ""
var _page: int = 0
var _filtered: Array = []
var _regions: PackedStringArray = PackedStringArray(["全部地区"])
var _selected_id: String = ""
var _icon_cache: Dictionary = {}

var _root: Control
var _stats: Label
var _status_opt: OptionButton
var _type_opt: OptionButton
var _region_opt: OptionButton
var _category_opt: OptionButton
var _search_edit: LineEdit
var _list: ItemList
var _page_label: Label
var _sprite: TextureRect
var _name_label: Label
var _type_label: Label
var _stat_label: Label
var _desc_label: Label
var _evo_label: Label
var _empty_hint: Label
var _body: HBoxContainer
var _left_col: VBoxContainer
var _right_panel: PanelContainer

func _ready() -> void:
	add_to_group("dex_ui")
	layer = 46
	visible = false
	_build_ui()
	_build_region_list()
	get_tree().root.size_changed.connect(_layout_panel)
	_layout_panel()
	set_process_unhandled_input(true)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and (event.keycode == KEY_X or event.physical_keycode == KEY_ESCAPE)):
		close_ui()
		get_viewport().set_input_as_handled()

func open_ui() -> void:
	for g in ["pause_menu", "bag_ui", "box_ui", "party_ui", "hero_ui", "world_map_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	visible = true
	GameState.set_flag("opened_dex_once", true)
	_page = 0
	_layout_panel()
	_rebuild_filter_options()
	_apply_filter()
	call_deferred("_layout_panel")
	if _search_edit:
		_search_edit.grab_focus()

func close_ui() -> void:
	visible = false

func _layout_panel() -> void:
	if _root == null:
		return
	UiChromeScr.place_bag_panel(_root)
	var sz := UiChromeScr.bag_panel_size(_root)
	if _left_col:
		_left_col.custom_minimum_size = Vector2(clampf(sz.x * 0.34, 160.0, 240.0), 0)
	if _sprite:
		var side := clampf(sz.y * 0.18, 52.0, 84.0)
		_sprite.custom_minimum_size = Vector2(side, side)

func _build_ui() -> void:
	for c in get_children():
		c.queue_free()
	UiChromeScr.make_dim(self, close_ui)
	var inner: Control = UiChromeScr.make_bag_shell(self, "Panel")
	_root = get_node("Panel")
	_layout_panel()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(vbox)

	# header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vbox.add_child(head)
	var title := Label.new()
	title.text = "宝可梦图鉴"
	UiChromeScr.style_title(title)
	head.add_child(title)
	_stats = Label.new()
	_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiChromeScr.style_small(_stats)
	_stats.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	head.add_child(_stats)
	var close_btn: Button = UiChromeScr.make_exit_btn("退出 ✕")
	close_btn.pressed.connect(close_ui)
	head.add_child(close_btn)

	# filters — 一行四选
	var filter1 := HBoxContainer.new()
	filter1.add_theme_constant_override("separation", 4)
	vbox.add_child(filter1)
	_status_opt = OptionButton.new()
	_status_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_option(_status_opt)
	for s in STATUS_FILTERS:
		_status_opt.add_item(s)
	_status_opt.item_selected.connect(_on_status)
	filter1.add_child(_status_opt)
	_type_opt = OptionButton.new()
	_type_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_option(_type_opt)
	for s in TYPE_FILTERS:
		_type_opt.add_item(s)
	_type_opt.item_selected.connect(_on_type)
	filter1.add_child(_type_opt)
	_region_opt = OptionButton.new()
	_region_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_option(_region_opt)
	_region_opt.item_selected.connect(_on_region)
	filter1.add_child(_region_opt)
	_category_opt = OptionButton.new()
	_category_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_option(_category_opt)
	for s in CATEGORY_FILTERS:
		_category_opt.add_item(s)
	_category_opt.item_selected.connect(_on_category)
	filter1.add_child(_category_opt)

	# search
	var filter2 := HBoxContainer.new()
	filter2.add_theme_constant_override("separation", 4)
	vbox.add_child(filter2)
	var search_lbl := Label.new()
	search_lbl.text = "搜索"
	UiChromeScr.style_small(search_lbl)
	filter2.add_child(search_lbl)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "中文名 / ID / 编号"
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_line(_search_edit)
	_search_edit.clear_button_enabled = true
	_search_edit.text_changed.connect(_on_search)
	_search_edit.text_submitted.connect(func(_t): _apply_filter())
	filter2.add_child(_search_edit)
	var search_btn := Button.new()
	search_btn.text = "搜索"
	UiChromeScr.style_btn(search_btn, 22)
	search_btn.custom_minimum_size = Vector2(48, 22)
	search_btn.pressed.connect(func(): _on_search(_search_edit.text))
	filter2.add_child(search_btn)
	var reset_btn := Button.new()
	reset_btn.text = "重置"
	UiChromeScr.style_btn(reset_btn, 22)
	reset_btn.custom_minimum_size = Vector2(48, 22)
	reset_btn.pressed.connect(_reset_filters)
	filter2.add_child(reset_btn)

	# body
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	vbox.add_child(_body)

	_left_col = VBoxContainer.new()
	_left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_col.add_theme_constant_override("separation", 3)
	_body.add_child(_left_col)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.same_column_width = true
	_list.allow_reselect = true
	_list.item_selected.connect(_on_list_selected)
	_list.tooltip_text = ""
	UiChromeScr.style_list(_list)
	_left_col.add_child(_list)

	var page_row := HBoxContainer.new()
	page_row.add_theme_constant_override("separation", 4)
	_left_col.add_child(page_row)
	var prev_b := Button.new()
	prev_b.text = "◀"
	prev_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_btn(prev_b, 22)
	prev_b.pressed.connect(func(): _page = maxi(0, _page - 1); _fill_page())
	page_row.add_child(prev_b)
	_page_label = Label.new()
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.custom_minimum_size = Vector2(48, 0)
	UiChromeScr.style_small(_page_label)
	page_row.add_child(_page_label)
	var next_b := Button.new()
	next_b.text = "▶"
	next_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiChromeScr.style_btn(next_b, 22)
	next_b.pressed.connect(func(): _page += 1; _fill_page())
	page_row.add_child(next_b)

	_right_panel = PanelContainer.new()
	_right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.09, 0.13, 0.2, 1)
	rs.set_corner_radius_all(8)
	rs.set_border_width_all(1)
	rs.border_color = Color(0.35, 0.55, 0.8, 0.8)
	rs.content_margin_left = 6
	rs.content_margin_right = 6
	rs.content_margin_top = 4
	rs.content_margin_bottom = 4
	_right_panel.add_theme_stylebox_override("panel", rs)
	_body.add_child(_right_panel)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 3)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_panel.add_child(right)

	var head_info := HBoxContainer.new()
	head_info.add_theme_constant_override("separation", 8)
	right.add_child(head_info)

	var sprite_frame := PanelContainer.new()
	var sfs := StyleBoxFlat.new()
	sfs.bg_color = Color(0.12, 0.16, 0.24, 1)
	sfs.set_corner_radius_all(8)
	sfs.set_border_width_all(1)
	sfs.border_color = Color(0.4, 0.65, 1.0, 0.6)
	sprite_frame.add_theme_stylebox_override("panel", sfs)
	head_info.add_child(sprite_frame)
	_sprite = TextureRect.new()
	_sprite.custom_minimum_size = Vector2(64, 64)
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite_frame.add_child(_sprite)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 2)
	head_info.add_child(meta)

	_name_label = Label.new()
	_name_label.text = "选择左侧条目"
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiChromeScr.style_body(_name_label)
	_name_label.add_theme_color_override("font_color", Color(1, 1, 1))
	meta.add_child(_name_label)

	_type_label = Label.new()
	_type_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiChromeScr.style_small(_type_label)
	_type_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	meta.add_child(_type_label)

	_evo_label = Label.new()
	_evo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiChromeScr.style_small(_evo_label)
	_evo_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	meta.add_child(_evo_label)

	_stat_label = Label.new()
	_stat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiChromeScr.style_small(_stat_label)
	_stat_label.add_theme_color_override("font_color", Color(0.85, 0.95, 0.9))
	right.add_child(_stat_label)

	var desc_title := Label.new()
	desc_title.text = "介绍"
	UiChromeScr.style_small(desc_title)
	desc_title.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	right.add_child(desc_title)

	var desc_scroll := ScrollContainer.new()
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_scroll.custom_minimum_size = Vector2(0, 40)
	right.add_child(desc_scroll)
	_desc_label = Label.new()
	_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiChromeScr.style_small(_desc_label)
	_desc_label.add_theme_color_override("font_color", Color(0.88, 0.9, 0.94))
	desc_scroll.add_child(_desc_label)

	_empty_hint = Label.new()
	_empty_hint.visible = false
	_empty_hint.text = "没有符合筛选的宝可梦"
	_empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiChromeScr.style_small(_empty_hint)
	_empty_hint.add_theme_color_override("font_color", Color(1, 0.7, 0.5))
	vbox.add_child(_empty_hint)

func _build_region_list() -> void:
	var set_regions: Dictionary = {}
	for sid in DataDB.all_species_ids():
		var sp: SpeciesData = DataDB.species.get(sid)
		if sp == null:
			continue
		var r := sp.region.strip_edges()
		if r != "":
			set_regions[r] = true
	var arr: Array = set_regions.keys()
	arr.sort()
	_regions = PackedStringArray(["全部地区"])
	for r in arr:
		_regions.append(str(r))

func _rebuild_filter_options() -> void:
	_build_region_list()
	_region_opt.clear()
	for r in _regions:
		_region_opt.add_item(r)
	_region_idx = clampi(_region_idx, 0, maxi(0, _regions.size() - 1))
	_region_opt.select(_region_idx)
	_status_opt.select(_status_idx)
	_type_opt.select(_type_idx)
	_category_opt.select(_category_idx)

func _reset_filters() -> void:
	_status_idx = 0
	_type_idx = 0
	_region_idx = 0
	_category_idx = 0
	_search = ""
	_search_edit.text = ""
	_status_opt.select(0)
	_type_opt.select(0)
	_region_opt.select(0)
	_category_opt.select(0)
	_page = 0
	_apply_filter()

func _on_status(i: int) -> void:
	_status_idx = i
	_page = 0
	_apply_filter()

func _on_type(i: int) -> void:
	_type_idx = i
	_page = 0
	_apply_filter()

func _on_region(i: int) -> void:
	_region_idx = i
	_page = 0
	_apply_filter()

func _on_category(i: int) -> void:
	_category_idx = i
	_page = 0
	_apply_filter()

func _on_search(t: String) -> void:
	_search = t.strip_edges().to_lower()
	if _search.begins_with("#"):
		_search = _search.substr(1).strip_edges()
	_page = 0
	_apply_filter()

func _match_search(sp: SpeciesData) -> bool:
	if _search == "":
		return true
	var name_cn := sp.display_name.to_lower()
	var sid := sp.id.to_lower()
	var num_s := str(sp.dex_num)
	var num_pad := "%03d" % sp.dex_num
	if name_cn.find(_search) >= 0:
		return true
	if sid.find(_search) >= 0:
		return true
	if num_s == _search or num_pad == _search or num_pad.find(_search) >= 0:
		return true
	return false

func _apply_filter() -> void:
	_filtered.clear()
	var type_need := ""
	if _type_idx > 0 and _type_idx < TYPE_FILTERS.size():
		type_need = TYPE_FILTERS[_type_idx]
	var region_need := ""
	if _region_idx > 0 and _region_idx < _regions.size():
		region_need = _regions[_region_idx]

	for sid in DataDB.all_species_ids():
		var sp: SpeciesData = DataDB.species.get(sid)
		if sp == null:
			continue
		var seen := bool(GameState.dex_seen.get(sid, false))
		var caught := bool(GameState.dex_caught.get(sid, false))

		match _status_idx:
			1:
				if not caught:
					continue
			2:
				if not seen:
					continue
			3:
				if seen:
					continue

		if type_need != "":
			var e1 := DataDB.element_cn(sp.element)
			var e2 := DataDB.element_cn(sp.element2) if sp.element2 != "" else ""
			if e1 != type_need and e2 != type_need:
				continue

		if region_need != "" and sp.region != region_need:
			continue

		if _category_idx == 1:
			# 普通：排除传说/幻
			if sp.is_legendary or sp.category.findn("传说") >= 0 or sp.category.findn("幻") >= 0:
				continue
		elif _category_idx == 2:
			if not (sp.is_legendary or sp.category.findn("传说") >= 0):
				continue
		elif _category_idx == 3:
			if sp.category.findn("幻") < 0 and sp.display_name.findn("幻") < 0:
				continue

		if not _match_search(sp):
			continue
		_filtered.append(sid)

	_stats.text = "见过%d · 收服%d · 筛选%d/%d" % [
		GameState.dex_seen_count(), GameState.dex_caught_count(), _filtered.size(), DataDB.species.size()
	]
	_empty_hint.visible = _filtered.is_empty()
	_fill_page()

func _total_pages() -> int:
	return maxi(1, ceili(float(maxi(_filtered.size(), 1)) / float(PAGE_SIZE)))

func _fill_page() -> void:
	var pages := _total_pages()
	_page = clampi(_page, 0, pages - 1)
	_page_label.text = "%d/%d" % [_page + 1, pages]
	_list.clear()

	if _filtered.is_empty():
		_show_detail("")
		return

	var start := _page * PAGE_SIZE
	var end := mini(start + PAGE_SIZE, _filtered.size())
	var select_idx := 0
	for i in range(start, end):
		var sid: String = _filtered[i]
		var sp: SpeciesData = DataDB.species.get(sid)
		var seen := bool(GameState.dex_seen.get(sid, false))
		var caught := bool(GameState.dex_caught.get(sid, false))
		var no := sp.dex_num if sp else (i + 1)
		var mark := "◎" if caught else ("○" if seen else "·")
		var nm := sp.display_name if sp else sid
		if nm.length() > 6:
			nm = nm.substr(0, 6) + "…"
		var label := "#%03d %s %s" % [no, mark, nm]
		var icon: Texture2D = _get_icon(sp, not caught)
		var idx := _list.add_item(label, icon, true)
		_list.set_item_metadata(idx, sid)
		_list.set_item_tooltip(idx, "")
		if caught:
			_list.set_item_custom_fg_color(idx, Color(0.55, 1.0, 0.7))
		elif seen:
			_list.set_item_custom_fg_color(idx, Color(0.85, 0.9, 1.0))
		else:
			_list.set_item_custom_fg_color(idx, Color(0.7, 0.72, 0.8))
		if sid == _selected_id:
			select_idx = idx

	if _list.item_count > 0:
		_list.select(select_idx)
		_on_list_selected(select_idx)

func _get_icon(sp: SpeciesData, dark: bool = false) -> Texture2D:
	if sp == null:
		return null
	var key := ("%s_dark" % sp.id) if dark else sp.id
	if _icon_cache.has(key):
		return _icon_cache[key]
	var tex: Texture2D
	if dark:
		tex = DataDB.load_poke_texture_dark("icon", sp.sprite_id, sp.id)
		if tex == null:
			tex = DataDB.load_poke_texture_dark("front", sp.sprite_id, sp.id)
	else:
		sp.ensure_textures()
		tex = sp.icon_texture if sp.icon_texture else sp.front_texture
	_icon_cache[key] = tex
	return tex

func _on_list_selected(idx: int) -> void:
	if idx < 0 or idx >= _list.item_count:
		return
	var sid := str(_list.get_item_metadata(idx))
	_selected_id = sid
	_show_detail(sid)

func _show_detail(sid: String) -> void:
	if sid == "":
		_sprite.texture = null
		_sprite.modulate = Color.WHITE
		_name_label.text = "无结果"
		_type_label.text = ""
		_stat_label.text = ""
		_desc_label.text = "换个筛选条件试试。"
		_evo_label.text = ""
		return

	var sp: SpeciesData = DataDB.get_species(sid)
	if sp == null:
		_name_label.text = "未知"
		return

	var seen := bool(GameState.dex_seen.get(sid, false))
	var caught := bool(GameState.dex_caught.get(sid, false))
	if caught:
		sp.ensure_textures()
		_sprite.texture = DataDB.load_poke_texture("front", sp.sprite_id, sp.id)
		if _sprite.texture == null:
			_sprite.texture = sp.front_texture
		_sprite.modulate = Color.WHITE
	else:
		_sprite.texture = DataDB.load_poke_texture_dark("front", sp.sprite_id, sp.id)
		if _sprite.texture == null:
			sp.ensure_textures()
			_sprite.texture = sp.front_texture
			_sprite.modulate = Color(0.25, 0.25, 0.4, 1)
		else:
			_sprite.modulate = Color.WHITE

	var mark := "已收服" if caught else ("见过" if seen else "未获得")
	_name_label.text = "#%03d  %s  （%s）" % [sp.dex_num, sp.display_name, mark]
	var types := DataDB.element_cn(sp.element)
	if sp.element2 != "":
		types += " / " + DataDB.element_cn(sp.element2)
	var region := sp.region if sp.region != "" else "—"
	_type_label.text = "属性 %s · 地区 %s · 合计 %d" % [
		types, region,
		sp.base_hp + sp.base_atk + sp.base_def + sp.base_spa + sp.base_spd + sp.base_spe
	]

	var evo_txt := MonsterInstance.format_evolution_conditions(sp)
	_evo_label.text = "进化：" + evo_txt.replace("\n", " · ")

	var g_hp := MonsterInstance.growth_gain_from_base(sp.base_hp)
	var g_atk := MonsterInstance.growth_gain_from_base(sp.base_atk)
	var g_def := MonsterInstance.growth_gain_from_base(sp.base_def)
	var g_spa := MonsterInstance.growth_gain_from_base(sp.base_spa)
	var g_spd := MonsterInstance.growth_gain_from_base(sp.base_spd)
	var g_spe := MonsterInstance.growth_gain_from_base(sp.base_spe)
	_stat_label.text = "种族 HP%d 攻%d 防%d 特攻%d 特防%d 速%d\n成长 +%d/%d/%d/%d/%d/%d（上限100）" % [
		sp.base_hp, sp.base_atk, sp.base_def, sp.base_spa, sp.base_spd, sp.base_spe,
		g_hp, g_atk, g_def, g_spa, g_spd, g_spe
	]
	var desc := sp.description if sp.description != "" else "%s。" % sp.display_name
	if not caught:
		desc += "\n（暗色：尚未收服；介绍与进化仍可查看）"
	_desc_label.text = desc
