## 草莓熊活动中心：图文活动卡（赠礼 / 七天签到 / 裂空座）
extends CanvasLayer

const UiChromeScr = preload("res://scripts/ui/ui_chrome.gd")

const GIFTS := [
	{"id": "ultra_necrozma", "blurb": "吸收光芒后的究极形态，超能力与龙的双属性王者。"},
	{"id": "arceus", "blurb": "被称作创造之神的宝可梦，全能力均衡的传说存在。"},
	{"id": "eternatus", "blurb": "来自太古的毒龙，掌握无极能量的巨大传说。"},
]

const CHECKIN_TEXT := [
	"第1天：伤药×5、经验糖S×3、灵球×3",
	"第2天：好伤药×3、升级石×2、超级球×2",
	"第3天：升级石×3、经验糖M×3、伤药×5",
	"第4天：中级升级石×2、厉害伤药×2、经验糖M×2",
	"第5天：中级升级石×2、经验糖L×2、万灵药×2",
	"第6天：高级升级石×1、神奇糖果×2、好伤药×3",
	"第7天：高级升级石×2、神奇糖果×3、全复药×2、高级球×3",
]

const RAY_TEXT := [
	"第1天：经验糖S×2、伤药×3",
	"第2天：经验糖M×2、升级石×1",
	"第3天：升级石×2、超级球×2",
	"第4天：经验糖L×1、中级升级石×1",
	"第5天：中级升级石×2、好伤药×3",
	"第6天：神奇糖果×1、高级升级石×1",
	"第7天：裂空座（等级1）+ 神奇糖果×2、高级升级石×1",
]

const BTN := 40.0
const CARD_H := 92.0
const ART_W := 132.0

func _load_graph(path: String) -> Texture2D:
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			return res
	return null

func _species_tex(species_id: String) -> Texture2D:
	var sp: SpeciesData = DataDB.get_species(species_id)
	if sp == null:
		return null
	sp.ensure_textures()
	var tex: Texture2D = DataDB.load_poke_texture("front", sp.sprite_id, sp.id)
	if tex == null:
		tex = sp.front_texture
	return tex

var _entry: Button
var _modal: Control
var _icon: TextureRect
var _page: String = "hub"
var _body: VBoxContainer
var _title_l: Label
var _sub_l: Label
var _scroll: ScrollContainer

func _ready() -> void:
	add_to_group("activity_ui")
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_entry()
	_build_modal()
	_modal.visible = false
	_refresh_entry()
	if not GameState.flags_changed.is_connected(_refresh_entry):
		GameState.flags_changed.connect(_refresh_entry)
	get_tree().root.size_changed.connect(_layout_entry)
	_layout_entry()
	set_process(true)

func _process(_delta: float) -> void:
	var in_battle := get_tree().current_scene != null and str(get_tree().current_scene.scene_file_path).find("/battle/") >= 0
	if _entry:
		_entry.visible = not in_battle
	if in_battle and _modal and _modal.visible:
		_modal.visible = false

func _layout_entry() -> void:
	if _entry == null:
		return
	var vr := get_viewport().get_visible_rect().size
	var mini_w := 124.0
	var mm := get_tree().get_first_node_in_group("mini_map")
	if mm != null and mm.get("_root") != null:
		var r = mm.get("_root")
		if r is Control:
			mini_w = maxf(124.0, (r as Control).size.x)
	var gap := 6.0
	var x := vr.x - mini_w - gap - BTN - 8.0
	var y := 10.0
	_entry.anchor_left = 0.0
	_entry.anchor_top = 0.0
	_entry.anchor_right = 0.0
	_entry.anchor_bottom = 0.0
	_entry.position = Vector2(x, y)
	_entry.size = Vector2(BTN, BTN)
	_entry.custom_minimum_size = Vector2(BTN, BTN)

func _build_entry() -> void:
	_entry = Button.new()
	_entry.name = "ActivityEntry"
	_entry.focus_mode = Control.FOCUS_NONE
	_entry.tooltip_text = "草莓熊活动"
	_entry.custom_minimum_size = Vector2(BTN, BTN)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.12, 0.28, 0.94)
	sb.border_color = Color(1.0, 0.75, 0.85, 1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(BTN))
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 3
	_entry.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.68, 0.18, 0.36, 0.96)
	_entry.add_theme_stylebox_override("hover", sbh)
	_entry.add_theme_stylebox_override("pressed", sbh)
	_entry.pressed.connect(open_hub)
	add_child(_entry)

	_icon = TextureRect.new()
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon.offset_left = 6
	_icon.offset_top = 6
	_icon.offset_right = -6
	_icon.offset_bottom = -6
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.texture = _load_graph("res://assets/graphics/strawberry_bear_icon.png")
	if _icon.texture == null:
		_icon.texture = _load_graph("res://assets/graphics/strawberry_bear.png")
	if _icon.texture == null:
		_icon.texture = _load_graph("res://assets/graphics/strawberry_bear_photo.jpg")
	_entry.add_child(_icon)

func _build_modal() -> void:
	_modal = Control.new()
	_modal.name = "GiftModal"
	_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal.visible = false
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.58)
	dim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_hub()
	)
	_modal.add_child(dim)

	var inner: Control = UiChromeScr.make_bag_shell(_modal, "PanelMain")
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	# 小头像
	var head_icon := TextureRect.new()
	head_icon.custom_minimum_size = Vector2(28, 28)
	head_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	head_icon.texture = _load_graph("res://assets/graphics/strawberry_bear_icon.png")
	head.add_child(head_icon)
	_title_l = Label.new()
	_title_l.text = "草莓熊活动"
	_title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_l.add_theme_font_size_override("font_size", UiChromeScr.FS_TITLE)
	_title_l.add_theme_color_override("font_color", Color(1, 0.85, 0.9))
	head.add_child(_title_l)
	var exit_btn: Button = UiChromeScr.make_exit_btn("退出 ✕")
	exit_btn.pressed.connect(close_hub)
	head.add_child(exit_btn)

	_sub_l = Label.new()
	_sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_l.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	_sub_l.add_theme_color_override("font_color", Color(0.9, 0.85, 0.9))
	root.add_child(_sub_l)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)

func _clear_body() -> void:
	if _body == null:
		return
	for c in _body.get_children():
		c.queue_free()

func _refresh_entry() -> void:
	if _entry == null:
		return
	var tip := "草莓熊活动"
	var can := false
	if not GameState.get_flag("got_strawberry_gift"):
		can = true
		tip += " · 有传说赠礼"
	if GameState.activity_can_checkin("checkin"):
		can = true
		tip += " · 可签到"
	if GameState.activity_can_checkin("ray") and not GameState.get_flag("got_rayquaza_gift"):
		can = true
		tip += " · 裂空座"
	_entry.tooltip_text = tip
	_entry.modulate = Color.WHITE if can else Color(0.75, 0.75, 0.8, 0.9)

func open_hub() -> void:
	_close_other_ui()
	_page = "hub"
	_show_page()
	var panel := _modal.get_node_or_null("PanelMain")
	if panel:
		UiChromeScr.place_bag_panel(panel)
	_modal.visible = true

func close_hub() -> void:
	if _modal:
		_modal.visible = false
	_refresh_entry()

func open_gift() -> void:
	open_hub()

func close_gift() -> void:
	close_hub()

func _close_other_ui() -> void:
	for g in ["pause_menu", "box_ui", "world_map_ui", "dex_ui", "bag_ui", "party_ui", "hero_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			if n.has_method("close_ui"):
				n.close_ui()
			elif n.has_method("close_menu"):
				n.close_menu()
			else:
				n.visible = false

func _show_page() -> void:
	_clear_body()
	match _page:
		"gift":
			_build_gift_page()
		"checkin":
			_build_checkin_page()
		"ray":
			_build_ray_page()
		_:
			_build_hub_page()

func _style_card_btn(b: Button, accent: Color) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	n.border_color = accent
	n.set_border_width_all(2)
	n.set_corner_radius_all(12)
	n.content_margin_left = 0
	n.content_margin_right = 0
	n.content_margin_top = 0
	n.content_margin_bottom = 0
	n.shadow_color = Color(0, 0, 0, 0.35)
	n.shadow_size = 4
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.12, 0.15, 0.22, 0.98)
	h.border_color = Color(accent.r, accent.g, accent.b, 1.0)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)

func _progress_bar(ratio: float, col: Color) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, 10)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := ColorRect.new()
	bg.color = Color(0.15, 0.18, 0.24, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(bg)
	var fill := ColorRect.new()
	fill.color = col
	fill.anchor_left = 0
	fill.anchor_top = 0
	fill.anchor_bottom = 1
	fill.anchor_right = clampf(ratio, 0.0, 1.0)
	fill.offset_left = 1
	fill.offset_top = 1
	fill.offset_bottom = -1
	fill.offset_right = -1
	wrap.add_child(fill)
	return wrap

func _hub_card(title: String, desc: String, page: String, done: bool, progress: float, art_path: String, accent: Color, fallback_species: String = "") -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, CARD_H)
	b.clip_text = false
	b.focus_mode = Control.FOCUS_NONE
	_style_card_btn(b, accent)

	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 8
	root.offset_top = 8
	root.offset_right = -8
	root.offset_bottom = -8
	root.add_theme_constant_override("separation", 10)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(root)

	# 左侧文案
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 3)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left)

	var tag := Label.new()
	tag.text = "已完成" if done else "进行中 · 可领取"
	tag.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	tag.add_theme_color_override("font_color", Color(0.55, 0.9, 0.65) if done else Color(1.0, 0.82, 0.35))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(tag)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", UiChromeScr.FS_BODY)
	t.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(t)

	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	d.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(d)

	left.add_child(_progress_bar(progress, accent))
	var pct := Label.new()
	pct.text = "进度 %d%%" % int(round(clampf(progress, 0.0, 1.0) * 100.0))
	pct.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	pct.add_theme_color_override("font_color", Color(0.7, 0.75, 0.85))
	pct.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(pct)

	# 右侧海报图
	var art_panel := PanelContainer.new()
	art_panel.custom_minimum_size = Vector2(ART_W, CARD_H - 16.0)
	art_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.05, 0.07, 0.12, 1)
	ps.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(10)
	art_panel.add_theme_stylebox_override("panel", ps)
	root.add_child(art_panel)

	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.offset_left = 3
	art.offset_top = 3
	art.offset_right = -3
	art.offset_bottom = -3
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := _load_graph(art_path)
	if tex == null and fallback_species != "":
		tex = _species_tex(fallback_species)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = tex
	art_panel.add_child(art)

	# 右下角小提示角标
	var go := Label.new()
	go.text = "查看 >" if not done else "回顾"
	go.anchor_left = 1.0
	go.anchor_top = 1.0
	go.anchor_right = 1.0
	go.anchor_bottom = 1.0
	go.offset_left = -52
	go.offset_top = -18
	go.offset_right = -6
	go.offset_bottom = -4
	go.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	go.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_panel.add_child(go)

	b.pressed.connect(func():
		_page = page
		_show_page()
	)
	return b

func _build_hub_page() -> void:
	_title_l.text = "草莓熊活动"
	_sub_l.text = "点选活动卡片查看详情。右侧是活动海报，左侧是说明与进度。"

	var gift_done := GameState.get_flag("got_strawberry_gift")
	_body.add_child(_hub_card(
		"传说赠礼（三选一）",
		"究极奈克洛兹玛 / 阿尔宙斯 / 无极汰那，限领一次。",
		"gift",
		gift_done,
		1.0 if gift_done else 0.0,
		"res://assets/graphics/activity/card_gift.png",
		Color(0.95, 0.45, 0.7),
		"ultra_necrozma"
	))

	var cd := GameState.activity_day("checkin")
	_body.add_child(_hub_card(
		"七天签到 · 升级补给",
		"每日登录领升级石、经验糖等，已完成 %d/7 天。" % cd,
		"checkin",
		cd >= 7,
		float(cd) / 7.0,
		"res://assets/graphics/activity/card_checkin.png",
		Color(0.45, 0.9, 0.55),
		""
	))

	var rd := GameState.activity_day("ray")
	var ray_done := rd >= 7 or GameState.get_flag("got_rayquaza_gift")
	_body.add_child(_hub_card(
		"七天送裂空座",
		"连签 7 天，第 7 天必得裂空座（等级1）。进度 %d/7。" % mini(rd, 7),
		"ray",
		ray_done,
		float(mini(rd, 7)) / 7.0,
		"res://assets/graphics/activity/card_rayquaza.png",
		Color(0.35, 0.9, 0.7),
		"rayquaza"
	))

	var tip := Label.new()
	tip.text = "提示：签到按真实日期每天一次；道具可在背包喂给宝可梦。"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	tip.add_theme_color_override("font_color", Color(0.7, 0.74, 0.82))
	_body.add_child(tip)

func _back_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	var back := Button.new()
	back.text = "← 返回活动列表"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(120, 26)
	back.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	back.pressed.connect(func():
		_page = "hub"
		_show_page()
	)
	row.add_child(back)
	return row

func _build_gift_page() -> void:
	_title_l.text = "传说赠礼"
	_sub_l.text = "三选一，仅一次。点选卡片领取（等级1）。"
	_body.add_child(_back_row())
	# 顶图
	var banner := TextureRect.new()
	banner.custom_minimum_size = Vector2(0, 88)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	banner.texture = _load_graph("res://assets/graphics/activity/banner_gift.png")
	if banner.texture == null:
		banner.texture = _load_graph("res://assets/graphics/activity/card_gift.png")
	_body.add_child(banner)

	if GameState.get_flag("got_strawberry_gift"):
		var done := Label.new()
		done.text = "这份见面礼已经领过啦～去看看签到和裂空座活动吧！"
		done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(done)
		return
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	for g in GIFTS:
		row.add_child(_make_gift_card(str(g.id), str(g.blurb)))

func _make_gift_card(species_id: String, blurb: String) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(96, 150)
	b.clip_text = false
	b.focus_mode = Control.FOCUS_NONE
	_style_card_btn(b, Color(0.95, 0.55, 0.75))
	var sp: SpeciesData = DataDB.get_species(species_id)
	var nm := sp.display_name if sp else DataDB.species_cn(species_id)
	var tex := _species_tex(species_id)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_top = 8
	v.offset_right = -8
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(72, 72)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = tex
	v.add_child(tr)
	var nl := Label.new()
	nl.text = nm
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.add_theme_font_size_override("font_size", UiChromeScr.FS_BODY)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var dl := Label.new()
	dl.text = blurb
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	dl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(dl)
	b.pressed.connect(_choose_legend.bind(species_id))
	return b

func _choose_legend(species_id: String) -> void:
	if GameState.get_flag("got_strawberry_gift"):
		GameState.toast("草莓熊：礼物已经给过啦～")
		return
	var mon := MonsterInstance.new(species_id, 1)
	var place := GameState.add_monster(mon)
	GameState.set_flag("got_strawberry_gift", true)
	_refresh_entry()
	var place_txt := "队伍" if place == "party" else ("仓库" if place == "box" else "失败(已满)")
	GameState.toast("草莓熊把%s送给了你！（已放入%s）" % [mon.nickname, place_txt])
	_page = "hub"
	_show_page()
	var dlg := get_tree().get_first_node_in_group("dialogue_box")
	if dlg and dlg.has_method("play_lines"):
		dlg.play_lines([
			"草莓熊：嘿嘿，%s 就拜托你照顾啦！" % mon.nickname,
			"这是和草莓熊做朋友的见面礼～"
		])

func _build_checkin_page() -> void:
	_title_l.text = "七天签到 · 升级补给"
	var day := GameState.activity_day("checkin")
	_sub_l.text = "每天可签 1 次，领升级石/经验糖。进度 %d/7。" % day
	_body.add_child(_back_row())
	var banner := TextureRect.new()
	banner.custom_minimum_size = Vector2(0, 88)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	banner.texture = _load_graph("res://assets/graphics/activity/banner_checkin.png")
	if banner.texture == null:
		banner.texture = _load_graph("res://assets/graphics/activity/card_checkin.png")
	_body.add_child(banner)
	_body.add_child(_progress_bar(float(day) / 7.0, Color(0.45, 0.9, 0.55)))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	_body.add_child(list)
	for i in range(7):
		list.add_child(_day_row(i, day, CHECKIN_TEXT[i], Color(0.45, 0.9, 0.55)))
	var claim := Button.new()
	claim.custom_minimum_size = Vector2(0, 34)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if day >= 7:
		claim.text = "本轮签到已全部完成"
		claim.disabled = true
	elif not GameState.activity_can_checkin("checkin"):
		claim.text = "今日已签到，明天再来"
		claim.disabled = true
	else:
		claim.text = "签到领取第 %d 天奖励" % (day + 1)
	claim.pressed.connect(_on_claim_checkin)
	_body.add_child(claim)

func _day_row(i: int, done_days: int, text: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	if i < done_days:
		st.bg_color = Color(0.12, 0.22, 0.16, 0.95)
		st.border_color = Color(accent.r, accent.g, accent.b, 0.7)
	elif i == done_days:
		st.bg_color = Color(0.22, 0.18, 0.10, 0.95)
		st.border_color = Color(1.0, 0.85, 0.35, 0.95)
	else:
		st.bg_color = Color(0.10, 0.12, 0.16, 0.9)
		st.border_color = Color(0.3, 0.35, 0.42, 0.8)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	var lab := Label.new()
	var mark := "✓" if i < done_days else ("▶" if i == done_days else "·")
	lab.text = "%s %s" % [mark, text]
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", UiChromeScr.FS_SMALL)
	if i < done_days:
		lab.add_theme_color_override("font_color", Color(0.65, 0.95, 0.7))
	elif i == done_days:
		lab.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	else:
		lab.add_theme_color_override("font_color", Color(0.7, 0.74, 0.8))
	p.add_child(lab)
	return p

func _on_claim_checkin() -> void:
	var res: Dictionary = GameState.claim_checkin()
	GameState.toast(str(res.get("msg", "")))
	if bool(res.get("ok", false)):
		var parts: PackedStringArray = []
		for r in res.get("rewards", []):
			if typeof(r) == TYPE_ARRAY and r.size() >= 2:
				parts.append("%s×%d" % [DataDB.item_cn(str(r[0])), int(r[1])])
		if parts.size() > 0:
			GameState.toast("获得：%s" % "、".join(parts))
	_refresh_entry()
	_show_page()

func _build_ray_page() -> void:
	_title_l.text = "七天送裂空座"
	var day := GameState.activity_day("ray")
	_sub_l.text = "连签 7 天，第 7 天赠送裂空座（等级1）。进度 %d/7。" % mini(day, 7)
	_body.add_child(_back_row())

	# 大海报：裂空座
	var hero := PanelContainer.new()
	hero.custom_minimum_size = Vector2(0, 120)
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color(0.06, 0.14, 0.14, 1)
	hs.border_color = Color(0.35, 0.9, 0.7, 0.95)
	hs.set_border_width_all(2)
	hs.set_corner_radius_all(12)
	hero.add_theme_stylebox_override("panel", hs)
	_body.add_child(hero)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	hero.add_child(hh)
	var banner := TextureRect.new()
	banner.custom_minimum_size = Vector2(170, 110)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	banner.texture = _load_graph("res://assets/graphics/activity/card_rayquaza.png")
	if banner.texture == null:
		banner.texture = _species_tex("rayquaza")
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hh.add_child(banner)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(info)
	var sp: SpeciesData = DataDB.get_species("rayquaza")
	var nm := Label.new()
	nm.text = (sp.display_name if sp and sp.display_name != "" else "裂空座")
	nm.add_theme_font_size_override("font_size", UiChromeScr.FS_BODY)
	nm.add_theme_color_override("font_color", Color(0.7, 1.0, 0.85))
	info.add_child(nm)
	var bl := Label.new()
	bl.text = "天空中的传说龙宝可梦。完成 7 日打卡即可带回家，并附赠升级道具。"
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", UiChromeScr.FS_TINY)
	bl.add_theme_color_override("font_color", Color(0.85, 0.9, 0.92))
	bl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(bl)
	info.add_child(_progress_bar(float(mini(day, 7)) / 7.0, Color(0.35, 0.9, 0.7)))

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	_body.add_child(list)
	for i in range(7):
		list.add_child(_day_row(i, day, RAY_TEXT[i], Color(0.35, 0.9, 0.7)))

	var claim := Button.new()
	claim.custom_minimum_size = Vector2(0, 34)
	claim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var done := day >= 7 or GameState.get_flag("got_rayquaza_gift")
	if done:
		claim.text = "裂空座活动已完成"
		claim.disabled = true
	elif not GameState.activity_can_checkin("ray"):
		claim.text = "今日已打卡，明天继续"
		claim.disabled = true
	else:
		claim.text = "打卡第 %d 天" % (day + 1)
	claim.pressed.connect(_on_claim_ray)
	_body.add_child(claim)

func _on_claim_ray() -> void:
	var res: Dictionary = GameState.claim_ray_checkin()
	GameState.toast(str(res.get("msg", "")))
	if bool(res.get("ok", false)):
		var parts: PackedStringArray = []
		for r in res.get("rewards", []):
			if typeof(r) != TYPE_ARRAY or r.size() < 2:
				continue
			if str(r[0]) == "__mon__":
				continue
			parts.append("%s×%d" % [DataDB.item_cn(str(r[0])), int(r[1])])
		if parts.size() > 0:
			GameState.toast("获得：%s" % "、".join(parts))
	_refresh_entry()
	_show_page()

func _unhandled_input(event: InputEvent) -> void:
	if not _modal or not _modal.visible:
		return
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if _page != "hub":
			_page = "hub"
			_show_page()
		else:
			close_hub()
		get_viewport().set_input_as_handled()
