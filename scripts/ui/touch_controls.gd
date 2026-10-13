## 手机触摸控件：左摇杆移动，右键对话/菜单
## 学习点：用 Input.action_press / action_release 注入已有 InputMap，
## 这样 player.gd 不用改也能读到移动。
extends CanvasLayer

## 电脑上也可显示（方便用鼠标当触摸调试）
@export var force_show_on_desktop: bool = true
@export var stick_radius: float = 48.0
@export var stick_deadzone: float = 0.22

var _root: Control
var _stick_base: Panel
var _stick_knob: Panel
var _btn_a: Button
var _btn_b: Button
var _btn_menu: Button

var _stick_center: Vector2 = Vector2.ZERO
var _stick_touch_index: int = -1
var _stick_dir: Vector2 = Vector2.ZERO
var _pressed_move: Dictionary = {"move_left": false, "move_right": false, "move_up": false, "move_down": false}

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_update_visibility()
	# 窗口尺寸变化时重新摆放
	get_tree().root.size_changed.connect(_layout)

func _process(_delta: float) -> void:
	# 对话框打开时 A 仍可推进；移动在 player 侧会被 UI 挡住
	_apply_move_actions(_stick_dir)
	_update_visibility_soft()

func _update_visibility() -> void:
	var mobile := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var touch := DisplayServer.is_touchscreen_available()
	visible = mobile or touch or force_show_on_desktop
	if _root:
		_root.visible = visible

func _update_visibility_soft() -> void:
	## 战斗或大型 UI 打开时隐藏摇杆/按键，避免遮挡重叠
	var in_battle := get_tree().current_scene != null and str(get_tree().current_scene.scene_file_path).find("/battle/") >= 0
	var overlay := _any_overlay_open()
	var hide_gameplay_pad := in_battle or overlay
	if _btn_a:
		_btn_a.visible = not hide_gameplay_pad
	if _btn_b:
		_btn_b.visible = not hide_gameplay_pad
	if _stick_base:
		_stick_base.visible = not hide_gameplay_pad
	if _stick_knob:
		_stick_knob.visible = not hide_gameplay_pad
	# 菜单键：大 UI 打开时也隐藏，防止点穿
	if _btn_menu:
		_btn_menu.visible = not overlay

func _any_overlay_open() -> bool:
	for g in ["dex_ui", "pause_menu", "box_ui", "world_map_ui", "starter_picker", "distribution_ui", "bag_ui", "party_ui", "hero_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			return true
	var act := get_tree().get_first_node_in_group("activity_ui")
	if act and act.has_node("GiftModal") and act.get_node("GiftModal").visible:
		return true
	return false

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_stick_base = _make_round_panel(Color(0.1, 0.12, 0.18, 0.45))
	_stick_base.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_stick_base)
	_stick_base.gui_input.connect(_on_stick_gui_input)

	_stick_knob = _make_round_panel(Color(0.85, 0.9, 1.0, 0.7))
	_stick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stick_knob)

	_btn_a = _make_action_button("对话 A", Color(0.2, 0.55, 0.95, 0.75))
	_btn_a.button_down.connect(func(): _pulse_action("interact"))
	_btn_a.pressed.connect(func(): pass)
	_root.add_child(_btn_a)

	_btn_b = _make_action_button("确认", Color(0.25, 0.7, 0.4, 0.75))
	_btn_b.button_down.connect(func(): _pulse_action("ui_accept"))
	_root.add_child(_btn_b)

	_btn_menu = _make_action_button("菜单", Color(0.55, 0.35, 0.75, 0.75))
	_btn_menu.button_down.connect(func(): _pulse_action("menu"))
	_root.add_child(_btn_menu)

	_layout()

func _make_round_panel(color: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = 64
	sb.corner_radius_top_right = 64
	sb.corner_radius_bottom_left = 64
	sb.corner_radius_bottom_right = 64
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.35)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _make_action_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	var n := StyleBoxFlat.new()
	n.bg_color = color
	n.set_corner_radius_all(40)
	n.set_border_width_all(2)
	n.border_color = Color(1, 1, 1, 0.4)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = color.lightened(0.15)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover", p)
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(72, 72)
	return b

func _layout() -> void:
	if _root == null:
		return
	var vr := get_viewport().get_visible_rect().size
	# 左下摇杆
	var base_size := stick_radius * 2.0
	_stick_base.size = Vector2(base_size, base_size)
	_stick_base.position = Vector2(18, vr.y - base_size - 18)
	_stick_center = _stick_base.position + _stick_base.size * 0.5
	_stick_knob.size = Vector2(base_size * 0.42, base_size * 0.42)
	_reset_knob()
	# 右下按钮
	var bs := 72.0
	_btn_a.size = Vector2(bs, bs)
	_btn_b.size = Vector2(bs * 0.85, bs * 0.85)
	_btn_menu.size = Vector2(64, 40)
	_btn_a.position = Vector2(vr.x - bs - 78, vr.y - bs - 24)
	_btn_b.position = Vector2(vr.x - bs * 2.15 - 74, vr.y - bs * 0.85 - 28)
	var battle_now := get_tree() != null and get_tree().current_scene != null and str(get_tree().current_scene.scene_file_path).find("/battle/") >= 0
	# 菜单放左上，避开右上角草莓熊活动与右侧快捷栏
	if battle_now:
		_btn_menu.position = Vector2(10, 6)
	else:
		_btn_menu.position = Vector2(10, 6)

func _reset_knob() -> void:
	_stick_knob.position = _stick_center - _stick_knob.size * 0.5

func _on_stick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_stick_touch_index = st.index
			_update_stick_from_pos(st.position + _stick_base.position)
		elif st.index == _stick_touch_index:
			_stick_touch_index = -1
			_stick_dir = Vector2.ZERO
			_reset_knob()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_index:
			_update_stick_from_pos(sd.position + _stick_base.position)
	# 桌面鼠标模拟
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			_stick_touch_index = 0
			_update_stick_from_pos(mb.position + _stick_base.position)
		else:
			_stick_touch_index = -1
			_stick_dir = Vector2.ZERO
			_reset_knob()
	elif event is InputEventMouseMotion and _stick_touch_index == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mm := event as InputEventMouseMotion
		_update_stick_from_pos(mm.position + _stick_base.position)

func _update_stick_from_pos(global_pos: Vector2) -> void:
	var offset := global_pos - _stick_center
	if offset.length() > stick_radius:
		offset = offset.normalized() * stick_radius
	_stick_knob.position = _stick_center + offset - _stick_knob.size * 0.5
	var n := offset / stick_radius
	if n.length() < stick_deadzone:
		_stick_dir = Vector2.ZERO
	else:
		# 可选：锁四方向，更像宝可梦
		_stick_dir = _snap4(n.normalized())

func _snap4(v: Vector2) -> Vector2:
	if abs(v.x) > abs(v.y):
		return Vector2.RIGHT if v.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if v.y > 0.0 else Vector2.UP

func _apply_move_actions(dir: Vector2) -> void:
	_set_move("move_left", dir.x < -0.1)
	_set_move("move_right", dir.x > 0.1)
	_set_move("move_up", dir.y < -0.1)
	_set_move("move_down", dir.y > 0.1)

func _set_move(action: String, on: bool) -> void:
	var was: bool = bool(_pressed_move.get(action, false))
	if on and not was:
		Input.action_press(action)
		_pressed_move[action] = true
	elif (not on) and was:
		Input.action_release(action)
		_pressed_move[action] = false

func _pulse_action(action: String) -> void:
	## 按住约 2 帧，保证 player/dialogue 的 is_action_just_pressed 能吃到
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().physics_frame
	if Input.is_action_pressed(action):
		Input.action_release(action)

func _exit_tree() -> void:
	for a in _pressed_move.keys():
		if _pressed_move[a]:
			Input.action_release(str(a))
	_pressed_move = {"move_left": false, "move_right": false, "move_up": false, "move_down": false}
