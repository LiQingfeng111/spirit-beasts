## 小地图窗口：显示当前地图缩略 + 玩家位置
extends CanvasLayer

const VIEW_W := 112.0
const VIEW_H := 84.0

var _root: PanelContainer
var _draw: Control
var _title: Label
var _tiles: Array = []
var _map_w: int = 0
var _map_h: int = 0
var _player: Node2D
var _tile: float = 16.0
var _expanded: bool = false
var _visible_user: bool = true

func _ready() -> void:
	add_to_group("mini_map")
	get_tree().root.size_changed.connect(_layout_corner)
	call_deferred("_layout_corner")
	layer = 18
	_build()
	set_process(true)

func _build() -> void:
	for c in get_children():
		c.queue_free()
	_root = PanelContainer.new()
	_layout_corner()
	_root.size = Vector2(VIEW_W + 12, VIEW_H + 28)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.08, 0.12, 0.82)
	st.border_color = Color(0.7, 0.85, 1.0, 0.85)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	_root.add_theme_stylebox_override("panel", st)
	add_child(_root)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_root.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 10)
	_title.add_theme_color_override("font_color", Color(0.9, 0.95, 1))
	_title.text = "小地图"
	head.add_child(_title)
	var btn := Button.new()
	btn.text = "M"
	btn.custom_minimum_size = Vector2(22, 18)
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(toggle)
	head.add_child(btn)

	_draw = Control.new()
	_draw.custom_minimum_size = Vector2(VIEW_W, VIEW_H)
	_draw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draw.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draw.draw.connect(_on_draw)
	_draw.gui_input.connect(_on_draw_input)
	v.add_child(_draw)

func setup_for_map(map_id: String, player: Node2D, tile_size: float = 16.0) -> void:
	_player = player
	_tile = tile_size
	var data: Dictionary = JsonMapBuilder.load_map_data(map_id)
	_tiles = data.get("tiles", [])
	_map_h = _tiles.size()
	_map_w = str(_tiles[0]).length() if _map_h > 0 else 0
	_title.text = str(data.get("name", map_id))
	if _draw:
		_draw.queue_redraw()
	visible = _visible_user

func toggle() -> void:
	_visible_user = not _visible_user
	visible = _visible_user

func set_expanded(v: bool) -> void:
	_expanded = v
	if _expanded:
		_draw.custom_minimum_size = Vector2(240, 180)
	else:
		_draw.custom_minimum_size = Vector2(VIEW_W, VIEW_H)
	_layout_corner()


func _process(_dt: float) -> void:
	if not visible or _draw == null:
		return
	_draw.queue_redraw()

func _on_draw_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		set_expanded(not _expanded)

func _on_draw() -> void:
	if _map_w <= 0 or _map_h <= 0:
		return
	var sz := _draw.size
	var scale := minf(sz.x / float(_map_w), sz.y / float(_map_h))
	var ox := (sz.x - _map_w * scale) * 0.5
	var oy := (sz.y - _map_h * scale) * 0.5
	# background
	_draw.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.06, 0.1, 0.08, 0.9), true)
	for y in range(_map_h):
		var row := str(_tiles[y])
		for x in range(mini(_map_w, row.length())):
			var ch := row.substr(x, 1)
			var col := Color(0.2, 0.45, 0.25, 1)
			match ch:
				"#":
					col = Color(0.08, 0.12, 0.1, 1)
				"=":
					col = Color(0.72, 0.62, 0.4, 1)
				"G":
					col = Color(0.25, 0.6, 0.28, 1)
				"W":
					col = Color(0.2, 0.45, 0.85, 1)
				">":
					col = Color(0.95, 0.85, 0.25, 1)
				"H":
					col = Color(0.95, 0.55, 0.75, 1)
				_:
					col = Color(0.22, 0.4, 0.28, 1)
			_draw.draw_rect(Rect2(ox + x * scale, oy + y * scale, scale + 0.4, scale + 0.4), col, true)
	# player
	if _player != null and is_instance_valid(_player):
		var cell := Vector2(_player.global_position.x / _tile, _player.global_position.y / _tile)
		var pp := Vector2(ox + cell.x * scale, oy + cell.y * scale)
		_draw.draw_circle(pp, maxf(2.2, scale * 0.65), Color(1.0, 0.25, 0.25, 1))
		_draw.draw_arc(pp, maxf(3.0, scale * 0.95), 0, TAU, 16, Color(1, 1, 1, 0.9), 1.2)


func _layout_corner() -> void:
	if _root == null:
		return
	var vr := get_viewport().get_visible_rect().size
	var w := float(VIEW_W + 12)
	var h := float(VIEW_H + 28)
	if _expanded:
		w = 260.0
		h = 220.0
	# 紧贴右上；左侧留给草莓熊圆钮
	_root.position = Vector2(vr.x - w - 8.0, 8.0)
	_root.size = Vector2(w, h)

