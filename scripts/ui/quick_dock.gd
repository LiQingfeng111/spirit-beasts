## 右下角圆形快捷栏：主角 / 背包 / 仓库 / 队伍
## 布局避开顶部菜单/草莓熊活动入口
extends CanvasLayer

const BTN := 50.0
const GAP := 6.0

var _root: Control
var _btns: Dictionary = {}

func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("quick_dock")
	_build()
	get_tree().root.size_changed.connect(_layout)
	_layout()

func _process(_d: float) -> void:
	_update_vis()

func _build() -> void:
	_root = Control.new()
	_root.name = "DockRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var specs := [
		{"id": "hero", "label": "主角", "color": Color(0.30, 0.50, 0.92, 0.94), "tex": "res://assets/graphics/player.png", "fallback": "主"},
		{"id": "bag", "label": "背包", "color": Color(0.88, 0.55, 0.22, 0.94), "tex": "res://assets/graphics/icon_pouch.png", "fallback": "包"},
		{"id": "box", "label": "仓库", "color": Color(0.28, 0.72, 0.50, 0.94), "tex": "res://assets/graphics/spirit_ball.png", "fallback": "仓"},
		{"id": "party", "label": "队伍", "color": Color(0.78, 0.32, 0.62, 0.94), "tex": "res://assets/graphics/ui_star.png", "fallback": "队"},
	]
	for s in specs:
		var b := _make_circle_btn(str(s["label"]), s["color"], str(s["tex"]), str(s["fallback"]))
		var id := str(s["id"])
		b.pressed.connect(_on_pressed.bind(id))
		_root.add_child(b)
		_btns[id] = b

func _make_circle_btn(label: String, color: Color, tex_path: String, fallback: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(BTN, BTN)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.tooltip_text = label
	var n := StyleBoxFlat.new()
	n.bg_color = color
	n.set_corner_radius_all(int(BTN))
	n.set_border_width_all(2)
	n.border_color = Color(1, 1, 1, 0.6)
	n.shadow_color = Color(0, 0, 0, 0.35)
	n.shadow_size = 3
	n.shadow_offset = Vector2(1, 2)
	var h: StyleBoxFlat = n.duplicate()
	h.bg_color = color.lightened(0.12)
	var p: StyleBoxFlat = n.duplicate()
	p.bg_color = color.darkened(0.12)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_top = 4
	v.offset_right = -4
	v.offset_bottom = -4
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(24, 24)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(tex_path):
		icon.texture = load(tex_path)
	v.add_child(icon)

	var lab := Label.new()
	lab.text = label
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 9)
	lab.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	lab.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	lab.add_theme_constant_override("outline_size", 2)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(lab)
	if icon.texture == null:
		lab.text = fallback
		lab.add_theme_font_size_override("font_size", 15)
	return b

func _layout() -> void:
	if _root == null:
		return
	var vr := get_viewport().get_visible_rect().size
	# 右下角竖排：给顶部草莓熊活动 / 菜单留空，给底部触控 A 留空
	var x := vr.x - BTN - 10.0
	var bottom_pad := 168.0
	var top_guard := 72.0
	var total_h := (BTN + GAP) * 4.0 - GAP
	var start_y := vr.y - bottom_pad - total_h
	if start_y < top_guard:
		start_y = top_guard
	var order := ["hero", "bag", "box", "party"]
	for i in order.size():
		var b: Button = _btns.get(order[i])
		if b == null:
			continue
		b.size = Vector2(BTN, BTN)
		b.position = Vector2(x, start_y + float(i) * (BTN + GAP))

func _update_vis() -> void:
	var in_battle := get_tree().current_scene != null and str(get_tree().current_scene.scene_file_path).find("/battle/") >= 0
	var overlay := false
	for g in ["dex_ui", "pause_menu", "box_ui", "world_map_ui", "starter_picker", "distribution_ui", "bag_ui", "party_ui", "hero_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			overlay = true
			break
	var act := get_tree().get_first_node_in_group("activity_ui")
	if act and act.has_node("GiftModal") and act.get_node("GiftModal").visible:
		overlay = true
	visible = not in_battle and not overlay

func _on_pressed(id: String) -> void:
	# 互斥：先关其它面板
	for g in ["pause_menu", "bag_ui", "box_ui", "party_ui", "hero_ui", "dex_ui", "world_map_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false
	match id:
		"hero":
			_open_group("hero_ui")
		"bag":
			_open_group("bag_ui")
		"box":
			_open_group("box_ui")
		"party":
			_open_group("party_ui")

func _open_group(gname: String) -> void:
	var n := get_tree().get_first_node_in_group(gname)
	if n and n.has_method("open_ui"):
		n.open_ui()
	elif n and n.has_method("open_menu"):
		n.open_menu()
