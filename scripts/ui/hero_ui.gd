## 主角面板：正面头像 + 金边 + 留白
extends CanvasLayer
const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

var _panel: Control
var _info: RichTextLabel
var _name_l: Label
var _sub_l: Label
var _portrait: TextureRect

func _ready() -> void:
	add_to_group("hero_ui")
	visible = false
	layer = 40
	_build()
	get_tree().root.size_changed.connect(_layout)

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
	root.add_theme_constant_override("separation", 6)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root.add_child(head)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(72, 72)
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.12, 0.14, 0.2, 1)
	fs.border_color = UiChromeScr.GOLD
	fs.set_border_width_all(2)
	fs.set_corner_radius_all(10)
	frame.add_theme_stylebox_override("panel", fs)
	head.add_child(frame)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 64)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.texture = UiChromeScr.player_front_atlas()
	frame.add_child(_portrait)

	var ht := VBoxContainer.new()
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(ht)
	_name_l = Label.new()
	_name_l.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	_name_l.add_theme_color_override("font_color", Color(1, 0.95, 0.75))
	ht.add_child(_name_l)
	_sub_l = Label.new()
	_sub_l.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	_sub_l.add_theme_color_override("font_color", Color(0.8, 0.85, 1))
	ht.add_child(_sub_l)
	var exit_top: Button = UiChromeScr.make_exit_btn()
	exit_top.pressed.connect(close_ui)
	head.add_child(exit_top)

	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.custom_minimum_size = Vector2(0, 80)
	_info.scroll_active = true
	_info.add_theme_font_size_override("normal_font_size", UiChromeScr.FS_SMALL)
	root.add_child(_info)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)
	for spec in [["打开图鉴", "dex_ui"], ["世界地图", "world_map_ui"], ["分布", "distribution_ui"]]:
		var b := Button.new()
		b.text = str(spec[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 24)
		b.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
		var g := str(spec[1])
		b.pressed.connect(func():
			close_ui()
			var n := get_tree().get_first_node_in_group(g)
			if n and n.has_method("open_ui"):
				n.open_ui()
		)
		row.add_child(b)

	var close: Button = UiChromeScr.make_exit_btn("退出 ✕")
	close.custom_minimum_size = Vector2(0, 32)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(close_ui)
	root.add_child(close)

func open_ui() -> void:
	call_deferred("_layout")
	for g in ["pause_menu", "bag_ui", "box_ui", "party_ui", "dex_ui", "world_map_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	visible = true
	_layout()
	_refresh()

func close_ui() -> void:
	visible = false

func _refresh() -> void:
	if _name_l:
		_name_l.text = GameState.player_name
	if _sub_l:
		_sub_l.text = "宠物小精灵训练家"
	if _portrait and _portrait.texture == null:
		_portrait.texture = UiChromeScr.player_front_atlas()
	var badges := "无"
	if GameState.badges.size() > 0:
		var parts: PackedStringArray = []
		for b in GameState.badges:
			parts.append(DataDB.badge_cn(str(b)))
		badges = "、".join(parts)
	var nav := "无"
	if GameState.nav_active:
		nav = "前往 %s（%s）" % [GameState.nav_dest_name, GameState.nav_next_hint]
	_info.text = "金钱：%d\n徽章：%s（%d）\n图鉴：见过 %d / 收服 %d / 共 %d\n队伍：%d 只\n仓库：%d 只\n当前地图：%s\n已访问：%d\n指引：%s\n\n草莓熊独家赞助 · 自玩版" % [
		GameState.money, badges, GameState.badges.size(),
		GameState.dex_seen_count(), GameState.dex_caught_count(), DataDB.species.size(),
		GameState.party.size(), GameState.box.size(), DataDB.map_cn(GameState.map_id),
		GameState.visited_maps.size(), nav
	]

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_ui()
		get_viewport().set_input_as_handled()