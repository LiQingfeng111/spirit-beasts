## 世界地图：示意图 + 已访问地点飞行
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

const PLACES := [
	{"id": "ancient_library", "name": "古代图书馆", "pos": Vector2(68.5, 26.0), "region": "东境"},
	{"id": "ancient_ruins", "name": "古代遗迹", "pos": Vector2(77.5, 26.0), "region": "东境"},
	{"id": "ash_trail", "name": "灰烬小径", "pos": Vector2(33.8, 7.0), "region": "北境"},
	{"id": "battle_arena", "name": "对战竞技场", "pos": Vector2(41.2, 40.1), "region": "中部"},
	{"id": "berry_orchard", "name": "树果园", "pos": Vector2(7.0, 29.0), "region": "西境"},
	{"id": "champ_gate", "name": "冠军门前", "pos": Vector2(45.4, 83.6), "region": "终章"},
	{"id": "cloud_temple", "name": "云上神殿", "pos": Vector2(45.5, 6.0), "region": "北境"},
	{"id": "coral_cove", "name": "珊瑚湾", "pos": Vector2(41.0, 63.3), "region": "南境"},
	{"id": "crystal_falls", "name": "晶瀑谷", "pos": Vector2(53.8, 6.0), "region": "北境"},
	{"id": "crystal_mine", "name": "晶矿坑道", "pos": Vector2(63.1, 6.0), "region": "北境"},
	{"id": "dark_woods", "name": "暗影林", "pos": Vector2(14.5, 29.0), "region": "西境"},
	{"id": "dawn_town", "name": "晨曦镇", "pos": Vector2(50.0, 40.0), "region": "中部"},
	{"id": "desert_oasis", "name": "沙漠绿洲", "pos": Vector2(85.5, 26.0), "region": "东境"},
	{"id": "dragon_spine", "name": "龙骨山脉", "pos": Vector2(40.0, 11.1), "region": "北境"},
	{"id": "echo_canyon", "name": "回声峡谷", "pos": Vector2(93.0, 26.0), "region": "东境"},
	{"id": "emerald_forest", "name": "翠绿森林", "pos": Vector2(59.0, 40.0), "region": "中部"},
	{"id": "fairy_glade", "name": "妖精林", "pos": Vector2(22.5, 29.0), "region": "西境"},
	{"id": "fishing_pier", "name": "钓鱼栈桥", "pos": Vector2(50.0, 63.3), "region": "南境"},
	{"id": "foggy_marsh", "name": "雾苇湿地", "pos": Vector2(31.5, 29.0), "region": "西境"},
	{"id": "frost_peak", "name": "霜雪峰", "pos": Vector2(49.7, 12.3), "region": "北境"},
	{"id": "grassland_station", "name": "草原驿站", "pos": Vector2(71.5, 34.0), "region": "东境"},
	{"id": "harvest_town", "name": "丰收镇", "pos": Vector2(59.0, 63.3), "region": "南境"},
	{"id": "haunted_mansion", "name": "鬼屋庭院", "pos": Vector2(8.0, 37.0), "region": "西境"},
	{"id": "icebound_port", "name": "冰封港", "pos": Vector2(58.4, 11.9), "region": "北境"},
	{"id": "iron_bridge", "name": "钢铁大桥", "pos": Vector2(79.0, 34.0), "region": "东境"},
	{"id": "labyrinth_ruins", "name": "迷宫遗迹", "pos": Vector2(86.5, 34.0), "region": "东境"},
	{"id": "lake_haven", "name": "湖畔镇", "pos": Vector2(94.0, 34.0), "region": "东境"},
	{"id": "magma_core", "name": "熔心洞窟", "pos": Vector2(68.7, 11.0), "region": "北境"},
	{"id": "metal_yard", "name": "金属废料场", "pos": Vector2(68.5, 42.0), "region": "东境"},
	{"id": "mirror_cave", "name": "镜面洞窟", "pos": Vector2(16.5, 37.0), "region": "西境"},
	{"id": "mist_grove", "name": "迷雾林间", "pos": Vector2(25.5, 37.0), "region": "西境"},
	{"id": "moon_cave", "name": "月影洞窟", "pos": Vector2(77.5, 42.0), "region": "东境"},
	{"id": "moonlight_ridge", "name": "月光岭", "pos": Vector2(34.3, 36.9), "region": "西境"},
	{"id": "obsidian_tower", "name": "黑曜之塔", "pos": Vector2(55.4, 82.9), "region": "终章"},
	{"id": "pearl_shoals", "name": "珍珠浅滩", "pos": Vector2(44.0, 71.3), "region": "南境"},
	{"id": "petal_grove", "name": "花瓣林", "pos": Vector2(7.0, 45.0), "region": "西境"},
	{"id": "poison_swamp", "name": "毒雾沼泽", "pos": Vector2(14.5, 45.0), "region": "西境"},
	{"id": "power_plant", "name": "废弃发电厂", "pos": Vector2(85.5, 42.0), "region": "东境"},
	{"id": "quiet_village", "name": "静心村", "pos": Vector2(22.5, 45.0), "region": "西境"},
	{"id": "royal_garden", "name": "皇家花园", "pos": Vector2(44.0, 48.0), "region": "中部"},
	{"id": "safari_zone", "name": "狩猎区", "pos": Vector2(93.0, 42.0), "region": "东境"},
	{"id": "secret_meadow", "name": "秘境草甸", "pos": Vector2(53.0, 48.0), "region": "中部"},
	{"id": "silent_lake", "name": "静谧湖", "pos": Vector2(31.5, 45.0), "region": "西境"},
	{"id": "sky_cliff", "name": "云崖", "pos": Vector2(36.2, 17.5), "region": "北境"},
	{"id": "snow_town", "name": "雪镇", "pos": Vector2(44.8, 18.0), "region": "北境"},
	{"id": "spirit_shrine", "name": "圣灵祠", "pos": Vector2(8.0, 53.0), "region": "西境"},
	{"id": "star_harbor", "name": "星港", "pos": Vector2(53.2, 70.9), "region": "南境"},
	{"id": "stone_route", "name": "岩途", "pos": Vector2(71.5, 50.0), "region": "东境"},
	{"id": "storm_ridge", "name": "风暴岭", "pos": Vector2(54.3, 18.1), "region": "北境"},
	{"id": "sun_meadow", "name": "阳光草甸", "pos": Vector2(79.0, 50.0), "region": "东境"},
	{"id": "sunken_shrine", "name": "沉水神殿", "pos": Vector2(62.0, 71.3), "region": "南境"},
	{"id": "thunder_peak", "name": "雷冠峰", "pos": Vector2(86.5, 50.0), "region": "东境"},
	{"id": "thunder_plains", "name": "雷鸣平原", "pos": Vector2(94.0, 50.0), "region": "东境"},
	{"id": "trainer_house", "name": "训练家之家", "pos": Vector2(62.0, 48.0), "region": "中部"},
	{"id": "underground_lab", "name": "地下研究所", "pos": Vector2(48.6, 90.3), "region": "终章"},
	{"id": "victory_road", "name": "冠军之路", "pos": Vector2(57.5, 90.1), "region": "终章"},
	{"id": "volcano_path", "name": "熔岩道", "pos": Vector2(63.7, 17.2), "region": "北境"},
	{"id": "warm_beach", "name": "暖沙海滩", "pos": Vector2(39.8, 78.5), "region": "南境"},
	{"id": "waterfall_cave", "name": "飞瀑洞", "pos": Vector2(39.5, 25.0), "region": "北境"},
	{"id": "windmill_farm", "name": "风车牧场", "pos": Vector2(50.0, 77.7), "region": "南境"},
]

const LINKS := [
	["ancient_library", "ancient_ruins"],
	["ancient_library", "lake_haven"],
	["ancient_ruins", "ash_trail"],
	["ancient_ruins", "labyrinth_ruins"],
	["ancient_ruins", "safari_zone"],
	["ancient_ruins", "sun_meadow"],
	["ash_trail", "crystal_falls"],
	["ash_trail", "magma_core"],
	["ash_trail", "storm_ridge"],
	["ash_trail", "volcano_path"],
	["battle_arena", "lake_haven"],
	["battle_arena", "sun_meadow"],
	["berry_orchard", "dark_woods"],
	["berry_orchard", "mist_grove"],
	["berry_orchard", "petal_grove"],
	["berry_orchard", "silent_lake"],
	["champ_gate", "dragon_spine"],
	["champ_gate", "victory_road"],
	["cloud_temple", "sky_cliff"],
	["coral_cove", "fishing_pier"],
	["coral_cove", "star_harbor"],
	["coral_cove", "sunken_shrine"],
	["coral_cove", "warm_beach"],
	["crystal_falls", "crystal_mine"],
	["crystal_falls", "lake_haven"],
	["crystal_falls", "snow_town"],
	["crystal_falls", "waterfall_cave"],
	["crystal_mine", "frost_peak"],
	["dark_woods", "mirror_cave"],
	["dark_woods", "moonlight_ridge"],
	["dark_woods", "poison_swamp"],
	["dark_woods", "spirit_shrine"],
	["dawn_town", "emerald_forest"],
	["dawn_town", "mist_grove"],
	["dawn_town", "stone_route"],
	["dawn_town", "trainer_house"],
	["dawn_town", "warm_beach"],
	["desert_oasis", "echo_canyon"],
	["desert_oasis", "metal_yard"],
	["desert_oasis", "safari_zone"],
	["desert_oasis", "volcano_path"],
	["dragon_spine", "storm_ridge"],
	["dragon_spine", "victory_road"],
	["dragon_spine", "volcano_path"],
	["echo_canyon", "stone_route"],
	["echo_canyon", "storm_ridge"],
	["emerald_forest", "mist_grove"],
	["emerald_forest", "moon_cave"],
	["fairy_glade", "mist_grove"],
	["fairy_glade", "royal_garden"],
	["fairy_glade", "secret_meadow"],
	["fairy_glade", "spirit_shrine"],
	["fishing_pier", "harvest_town"],
	["fishing_pier", "pearl_shoals"],
	["fishing_pier", "warm_beach"],
	["fishing_pier", "windmill_farm"],
	["foggy_marsh", "poison_swamp"],
	["foggy_marsh", "quiet_village"],
	["foggy_marsh", "windmill_farm"],
	["frost_peak", "icebound_port"],
	["frost_peak", "sky_cliff"],
	["frost_peak", "snow_town"],
	["frost_peak", "storm_ridge"],
	["grassland_station", "safari_zone"],
	["grassland_station", "sun_meadow"],
	["harvest_town", "quiet_village"],
	["harvest_town", "windmill_farm"],
	["haunted_mansion", "moon_cave"],
	["haunted_mansion", "moonlight_ridge"],
	["haunted_mansion", "poison_swamp"],
	["icebound_port", "snow_town"],
	["iron_bridge", "metal_yard"],
	["iron_bridge", "power_plant"],
	["labyrinth_ruins", "safari_zone"],
	["lake_haven", "stone_route"],
	["lake_haven", "storm_ridge"],
	["lake_haven", "sun_meadow"],
	["lake_haven", "waterfall_cave"],
	["magma_core", "volcano_path"],
	["metal_yard", "power_plant"],
	["mirror_cave", "spirit_shrine"],
	["mist_grove", "petal_grove"],
	["mist_grove", "quiet_village"],
	["moon_cave", "stone_route"],
	["moonlight_ridge", "spirit_shrine"],
	["obsidian_tower", "underground_lab"],
	["pearl_shoals", "star_harbor"],
	["pearl_shoals", "warm_beach"],
	["petal_grove", "quiet_village"],
	["petal_grove", "silent_lake"],
	["poison_swamp", "quiet_village"],
	["poison_swamp", "silent_lake"],
	["power_plant", "thunder_plains"],
	["quiet_village", "windmill_farm"],
	["royal_garden", "secret_meadow"],
	["royal_garden", "victory_road"],
	["sky_cliff", "storm_ridge"],
	["sky_cliff", "thunder_peak"],
	["sky_cliff", "thunder_plains"],
	["star_harbor", "sunken_shrine"],
	["star_harbor", "victory_road"],
	["stone_route", "trainer_house"],
	["thunder_peak", "thunder_plains"],
	["thunder_plains", "windmill_farm"],
	["underground_lab", "victory_road"],
]

var _map_area: Control
var _info: Label
var _list: VBoxContainer
var _selected: String = ""
var _place_pts: Dictionary = {}

func _ready() -> void:
	add_to_group("world_map_ui")
	visible = false
	layer = 36
	_build()
	get_tree().root.size_changed.connect(_layout)

func _layout() -> void:
	var panel := get_node_or_null("PanelMain")
	if panel:
		UiChromeScr.place_bag_panel(panel)

func _build() -> void:
	for c in get_children():
		c.queue_free()
	UiChromeScr.make_dim(self, func(): visible = false)

	var inner: Control = UiChromeScr.make_bag_shell(self, "PanelMain")
	_layout()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "世界地图"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	title.add_theme_color_override("font_color", Color(0.85, 1.0, 0.9))
	head.add_child(title)
	var exit_top: Button = UiChromeScr.make_exit_btn("退出 ✕")
	exit_top.pressed.connect(func(): visible = false)
	head.add_child(exit_top)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)

	var map_panel := PanelContainer.new()
	map_panel.custom_minimum_size = Vector2(0, 0)
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.07, 0.15, 0.13, 1)
	mst.border_color = Color(0.3, 0.55, 0.45, 1)
	mst.set_border_width_all(1)
	mst.set_corner_radius_all(8)
	map_panel.add_theme_stylebox_override("panel", mst)
	body.add_child(map_panel)

	_map_area = Control.new()
	_map_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_area.clip_contents = true
	_map_area.draw.connect(_draw_map)
	_map_area.gui_input.connect(_on_map_input)
	map_panel.add_child(_map_area)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(140, 0)
	right.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)

	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	_info.add_theme_color_override("font_color", Color(0.85, 0.92, 0.95))
	_info.text = "点击地点查看，已访问可飞行"
	right.add_child(_info)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)

	var fly := Button.new()
	fly.text = "飞往选中地点"
	UiChromeScr.style_btn(fly, 24)
	fly.pressed.connect(_on_fly_selected)
	right.add_child(fly)

	var guide := Button.new()
	guide.text = "虚线箭头指引"
	UiChromeScr.style_btn(guide, 24)
	guide.tooltip_text = "不传送，在大地图用金色虚线箭头指出下一传送点方向"
	guide.pressed.connect(_on_guide_selected)
	right.add_child(guide)

	var clear_g := Button.new()
	clear_g.text = "关闭指引"
	UiChromeScr.style_btn(clear_g, 24)
	clear_g.pressed.connect(func():
		GameState.clear_navigation()
		GameState.toast("已关闭指引")
	)
	right.add_child(clear_g)

	var close: Button = UiChromeScr.make_exit_btn("退出 ✕")
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func(): visible = false)
	root.add_child(close)

func open_ui() -> void:
	visible = true
	_selected = GameState.map_id
	_layout()
	_rebuild()
	call_deferred("_layout")

func _rebuild() -> void:
	for c in _list.get_children():
		c.queue_free()
	for p in PLACES:
		var id2: String = p["id"]
		var visited2 := bool(GameState.visited_maps.get(id2, false))
		var b := Button.new()
		var mark := "★" if id2 == GameState.map_id else ("✓" if visited2 else "·")
		b.text = "%s %s" % [mark, p["name"]]
		UiChromeScr.style_btn(b, 22)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_select.bind(id2))
		if not visited2 and id2 != GameState.map_id:
			b.modulate = Color(0.7, 0.7, 0.75, 1)
		_list.add_child(b)
	_update_info()
	if _map_area:
		_map_area.queue_redraw()

func _place_pixel(rel: Vector2, ms: Vector2) -> Vector2:
	return Vector2(rel.x / 100.0 * ms.x, rel.y / 100.0 * ms.y)

func _draw_map() -> void:
	var ms := _map_area.size
	if ms.x < 4.0:
		ms = Vector2(280, 200)
	_place_pts.clear()
	for p in PLACES:
		_place_pts[p["id"]] = _place_pixel(p["pos"], ms)
	_map_area.draw_rect(Rect2(Vector2.ZERO, ms), Color(0.05, 0.12, 0.1, 1), true)
	for link in LINKS:
		var a: String = link[0]
		var b: String = link[1]
		if not _place_pts.has(a) or not _place_pts.has(b):
			continue
		_map_area.draw_line(_place_pts[a], _place_pts[b], Color(0.35, 0.55, 0.5, 0.35), 1.5, true)
	var font := ThemeDB.fallback_font
	for p in PLACES:
		var id: String = p["id"]
		var pt: Vector2 = _place_pts[id]
		var visited := bool(GameState.visited_maps.get(id, false))
		var is_here := id == GameState.map_id
		var is_sel := id == _selected
		var col := Color(0.45, 0.5, 0.55, 1)
		if visited:
			col = Color(0.55, 0.75, 0.95, 1)
		if is_here:
			col = Color(1.0, 0.85, 0.25, 1)
		if is_sel:
			col = Color(1.0, 0.55, 0.35, 1)
		var rad := 4.0
		if is_here or is_sel:
			rad = 6.0
		_map_area.draw_circle(pt, rad, col)
		_map_area.draw_arc(pt, rad + 1.5, 0, TAU, 12, Color(0, 0, 0, 0.45), 1.0)
		# 只给当前/选中画名字，避免 60 个名字叠成一团
		if is_here or is_sel:
			var nm := str(p.get("name", id))
			var tw := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			var lp := pt + Vector2(-tw * 0.5, -12)
			_map_area.draw_string(font, lp + Vector2(1, 1), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.75))
			_map_area.draw_string(font, lp, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 0.9, 1))


func _on_map_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	var local: Vector2 = _map_area.get_local_mouse_position()
	var best := ""
	var best_d := 9999.0
	for id in _place_pts.keys():
		var d: float = local.distance_to(_place_pts[id])
		if d < best_d:
			best_d = d
			best = str(id)
	if best != "" and best_d <= 14.0:
		_select(best)

func _select(id: String) -> void:
	_selected = id
	_update_info()
	if _map_area:
		_map_area.queue_redraw()

func _update_info() -> void:
	var p: Dictionary = {}
	for it in PLACES:
		if str(it.get("id", "")) == _selected:
			p = it
			break
	if p.is_empty():
		_info.text = "点击地点查看"
		return
	var status := "当前所在" if _selected == GameState.map_id else ("已访问" if bool(GameState.visited_maps.get(_selected, false)) else "未访问")
	var reg := str(p.get("region", ""))
	# 防止错误把元组字符串显示出来
	if reg.begins_with("("):
		reg = reg.trim_prefix("(").trim_suffix(")").split(",")[-1].strip_edges().trim_prefix("'").trim_suffix("'").trim_prefix('"').trim_suffix('"')
	_info.text = "%s\n区域：%s\n状态：%s\n已访问 %d / %d" % [
		str(p.get("name", "")), reg, status, GameState.visited_maps.size(), PLACES.size()
	]


func _on_guide_selected() -> void:
	if _selected == "":
		GameState.toast("请先选择地点")
		return
	var nm := _selected
	for it in PLACES:
		if it["id"] == _selected:
			nm = str(it.get("name", _selected))
			break
	GameState.start_navigation(_selected, nm)
	visible = false

func _on_fly_selected() -> void:
	if _selected == "":
		return
	if _selected == GameState.map_id:
		GameState.toast("已在此地")
		return
	if not bool(GameState.visited_maps.get(_selected, false)):
		GameState.toast("尚未访问，无法飞行")
		return
	visible = false
	GameState.toast("飞往中…")
	GameState.go_to_map(_selected, Vector2i(12, 10))

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_N:
			visible = false
			get_viewport().set_input_as_handled()
