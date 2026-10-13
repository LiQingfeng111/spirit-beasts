## 统一窗口：金边 + 居中 + 略大但不超出屏幕；内部用紧凑字号
class_name UiChrome
extends RefCounted

const GOLD := Color(0.92, 0.78, 0.28, 1.0)
const PANEL_BG := Color(0.06, 0.09, 0.14, 0.97)

## 窗口再大一点：约 74% x 72%，四周仍留边
const BAG_W_RATIO := 0.74
const BAG_H_RATIO := 0.72
const BAG_MIN_W := 520.0
const BAG_MIN_H := 340.0
const BAG_MAX_W := 860.0
const BAG_MAX_H := 560.0

## 统一紧凑字号
const FS_TITLE := 13
const FS_BODY := 11
const FS_SMALL := 10
const FS_TINY := 9

static func gold_panel_style(radius: int = 10, pad: int = 0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_BG
	st.border_color = GOLD
	st.set_border_width_all(3)
	st.set_corner_radius_all(radius)
	st.shadow_color = Color(0.9, 0.75, 0.2, 0.22)
	st.shadow_size = 5
	st.shadow_offset = Vector2(0, 2)
	st.content_margin_left = pad
	st.content_margin_right = pad
	st.content_margin_top = pad
	st.content_margin_bottom = pad
	return st

static func bag_panel_size(for_control: Control = null) -> Vector2:
	var vr := Vector2(1280, 720)
	if for_control != null and for_control.get_viewport() != null:
		vr = for_control.get_viewport().get_visible_rect().size
	elif Engine.get_main_loop() is SceneTree:
		var st := Engine.get_main_loop() as SceneTree
		if st.root != null:
			vr = st.root.get_visible_rect().size
	# 四周留白，不贴边
	var margin_x := maxf(28.0, vr.x * 0.05)
	var margin_top := maxf(24.0, vr.y * 0.05)
	var margin_bottom := maxf(36.0, vr.y * 0.07)
	var max_fit_w: float = maxf(280.0, vr.x - margin_x * 2.0)
	var max_fit_h: float = maxf(200.0, vr.y - margin_top - margin_bottom)
	var w: float = clampf(vr.x * BAG_W_RATIO, BAG_MIN_W, mini(BAG_MAX_W, max_fit_w))
	var h: float = clampf(vr.y * BAG_H_RATIO, BAG_MIN_H, mini(BAG_MAX_H, max_fit_h))
	w = mini(w, max_fit_w)
	h = mini(h, max_fit_h)
	w = mini(w, vr.x * 0.88)
	h = mini(h, vr.y * 0.84)
	return Vector2(floor(w), floor(h))

static func place_center_panel(panel: Control, max_w_ratio := 0.8, max_h_ratio := 0.66, min_w := 480.0, min_h := 280.0, max_w := 800.0, max_h := 420.0) -> void:
	place_bag_panel(panel)

static func make_bag_shell(parent: Node, name: String = "PanelMain") -> Control:
	var panel := Panel.new()
	panel.name = name
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.clip_contents = true
	panel.add_theme_stylebox_override("panel", gold_panel_style(10, 0))
	parent.add_child(panel)
	var inner := MarginContainer.new()
	inner.name = "Inner"
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 8
	inner.offset_top = 8
	inner.offset_right = -8
	inner.offset_bottom = -8
	inner.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(inner)
	place_bag_panel(panel)
	return inner

static func place_bag_panel(panel: Control) -> void:
	if panel == null:
		return
	var vp := panel.get_viewport()
	if vp == null:
		return
	var sz := bag_panel_size(panel)
	var w := sz.x
	var h := sz.y
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.size_flags_horizontal = 0
	panel.size_flags_vertical = 0
	var y_bias := -4.0
	panel.offset_left = -w * 0.5
	panel.offset_right = w * 0.5
	panel.offset_top = -h * 0.5 + y_bias
	panel.offset_bottom = h * 0.5 + y_bias
	panel.clip_contents = true
	panel.custom_minimum_size = Vector2.ZERO
	panel.size = Vector2(w, h)
	if panel is PanelContainer:
		panel.custom_minimum_size = Vector2(w, h)
	panel.set_deferred("size", Vector2(w, h))
	panel.set_deferred("offset_left", -w * 0.5)
	panel.set_deferred("offset_right", w * 0.5)
	panel.set_deferred("offset_top", -h * 0.5 + y_bias)
	panel.set_deferred("offset_bottom", h * 0.5 + y_bias)
	var inner := panel.get_node_or_null("Inner")
	if inner is Control:
		var ic := inner as Control
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 8
		ic.offset_top = 8
		ic.offset_right = -8
		ic.offset_bottom = -8

static func make_dim(parent: Node, on_click: Callable) -> ColorRect:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			on_click.call()
	)
	parent.add_child(dim)
	return dim

static func make_exit_btn(text: String = "退出 ✕") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(72, 24)
	b.focus_mode = Control.FOCUS_NONE
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.18, 0.14, 0.08, 0.95)
	n.border_color = GOLD
	n.set_border_width_all(2)
	n.set_corner_radius_all(7)
	var hov := n.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.28, 0.22, 0.1, 1)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_font_size_override("font_size", FS_SMALL)
	b.add_theme_color_override("font_color", Color(1, 0.95, 0.75))
	return b

static func style_title(l: Label) -> void:
	l.add_theme_font_size_override("font_size", FS_TITLE)
	l.add_theme_color_override("font_color", Color(1, 0.92, 0.55))

static func style_body(l: Label) -> void:
	l.add_theme_font_size_override("font_size", FS_BODY)

static func style_small(l: Label) -> void:
	l.add_theme_font_size_override("font_size", FS_SMALL)

static func style_btn(b: Button, h: float = 24.0) -> void:
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", FS_SMALL)
	b.focus_mode = Control.FOCUS_NONE

static func style_option(o: OptionButton) -> void:
	o.custom_minimum_size = Vector2(0, 22)
	o.add_theme_font_size_override("font_size", FS_SMALL)
	o.focus_mode = Control.FOCUS_NONE

static func style_line(e: LineEdit) -> void:
	e.custom_minimum_size = Vector2(0, 22)
	e.add_theme_font_size_override("font_size", FS_SMALL)

static func style_list(il: ItemList) -> void:
	il.add_theme_font_size_override("font_size", FS_SMALL)
	il.add_theme_constant_override("v_separation", 2)
	il.fixed_icon_size = Vector2i(22, 22)

static func style_rich(r: RichTextLabel) -> void:
	r.add_theme_font_size_override("normal_font_size", FS_SMALL)
	r.fit_content = false
	r.scroll_active = true

static func player_front_atlas() -> Texture2D:
	var path := "res://assets/graphics/char_player_sheet.png"
	if not ResourceLoader.exists(path):
		if ResourceLoader.exists("res://assets/graphics/player.png"):
			return load("res://assets/graphics/player.png")
		return null
	var sheet: Texture2D = load(path)
	if sheet == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = sheet
	var fw := sheet.get_width() / 4
	var fh := sheet.get_height() / 4
	at.region = Rect2(0, 0, fw, fh)
	return at
