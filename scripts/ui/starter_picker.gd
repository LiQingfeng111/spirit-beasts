## 初始宠物三选一（图鉴卡片）
extends CanvasLayer

signal picked(species_id: String)

const STARTERS := [
	{"id": "charmander", "title": "小火龙", "type": "火", "color": Color(1.0, 0.45, 0.28)},
	{"id": "squirtle", "title": "杰尼龟", "type": "水", "color": Color(0.35, 0.65, 1.0)},
	{"id": "bulbasaur", "title": "妙蛙种子", "type": "草", "color": Color(0.4, 0.85, 0.45)},
]

func _ready() -> void:
	add_to_group("starter_picker")
	visible = false
	layer = 25
	_build_ui()

func open_picker() -> void:
	visible = true

func _build_ui() -> void:
	for c in get_children():
		c.queue_free()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280.0
	panel.offset_top = -130.0
	panel.offset_right = 280.0
	panel.offset_bottom = 120.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.18, 0.98)
	style.border_color = Color(1.0, 0.85, 0.4, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_top = 12
	style.content_margin_right = 14
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "选择你的初始宠物小精灵"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	vbox.add_child(title)

	var desc := Label.new()
	desc.text = "小火龙 · 杰尼龟 · 妙蛙种子"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95))
	vbox.add_child(desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	for s in STARTERS:
		row.add_child(_make_card(str(s["id"]), str(s["title"]), str(s["type"]), s["color"]))

func _make_card(id: String, title: String, type_cn: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(160, 190)
	btn.clip_text = true
	btn.alignment = HORIZONTAL_ALIGNMENT_CENTER

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.16, 0.24, 1.0)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_top = 8
	sb.content_margin_right = 8
	sb.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", sb)

	var sb_h: StyleBoxFlat = sb.duplicate()
	sb_h.bg_color = Color(0.16, 0.22, 0.32, 1.0)
	btn.add_theme_stylebox_override("hover", sb_h)

	var sb_p: StyleBoxFlat = sb.duplicate()
	sb_p.bg_color = Color(0.2, 0.28, 0.4, 1.0)
	btn.add_theme_stylebox_override("pressed", sb_p)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6.0
	v.offset_top = 6.0
	v.offset_right = -6.0
	v.offset_bottom = -6.0
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	btn.add_child(v)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 100)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.18, 0.22, 0.3, 1.0)
	fs.set_corner_radius_all(8)
	frame.add_theme_stylebox_override("panel", fs)
	v.add_child(frame)

	var tex_rect := TextureRect.new()
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex_rect.custom_minimum_size = Vector2(96, 96)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sp: SpeciesData = DataDB.get_species(id)
	if sp != null:
		sp.ensure_textures()
		var tex: Texture2D = DataDB.load_poke_texture("front", sp.sprite_id, sp.id)
		if tex == null:
			tex = sp.front_texture
		if tex == null:
			tex = sp.icon_texture
		tex_rect.texture = tex
	frame.add_child(tex_rect)

	var name_l := Label.new()
	name_l.text = title
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 14)
	name_l.add_theme_color_override("font_color", Color(1, 1, 1))
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)

	var type_l := Label.new()
	type_l.text = "属性 · %s" % type_cn
	type_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_l.add_theme_font_size_override("font_size", 11)
	type_l.add_theme_color_override("font_color", accent)
	type_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(type_l)

	if sp != null:
		var st := Label.new()
		st.text = "HP%d 攻%d 速%d" % [sp.base_hp, sp.base_atk, sp.base_spe]
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.add_theme_font_size_override("font_size", 10)
		st.add_theme_color_override("font_color", Color(0.75, 0.8, 0.9))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(st)

	btn.pressed.connect(func(): _pick(id))
	return btn

func _pick(id: String) -> void:
	var mon := MonsterInstance.new()
	mon.setup(id, 5)
	GameState.add_to_party(mon)
	GameState.set_flag("intro_done", true)
	GameState.set_flag("got_starter", true)
	visible = false
	var dlg = get_tree().get_first_node_in_group("dialogue_box")
	if dlg != null and dlg.has_method("play_lines"):
		await dlg.play_lines([
			"你选择了 %s！" % mon.nickname,
			"博士：去外面的世界吧，捕捉更多野生宠物小精灵。",
			"右上角还有「草莓熊的赠礼」，别忘了去看看！"
		])
	picked.emit(id)
