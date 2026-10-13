## 对话框
## 学习点：visible + await；手机可点面板或按 A/对话 推进
extends CanvasLayer

signal finished

@onready var panel: PanelContainer = $Panel
@onready var label: Label = $Panel/Margin/Label

var _lines: Array = []
var _index: int = 0
var _waiting: bool = false

func _ready() -> void:
	add_to_group("dialogue_box")
	visible = false
	layer = 20
	if panel:
		panel.gui_input.connect(_on_panel_gui_input)
		# 提示可点击
		var tip := Label.new()
		tip.name = "TapTip"
		tip.text = "点击继续 / 按 A"
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tip.add_theme_font_size_override("font_size", 11)
		tip.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.85))
		panel.add_child(tip)
		tip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		tip.offset_left = -140
		tip.offset_top = -22
		tip.offset_right = -8
		tip.offset_bottom = -4

func _process(_delta: float) -> void:
	if not visible or not _waiting:
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		_advance()

func _on_panel_gui_input(event: InputEvent) -> void:
	if not visible or not _waiting:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_advance()
		panel.accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_advance()
			panel.accept_event()

func play_lines(lines: Array) -> void:
	_lines = lines
	_index = 0
	visible = true
	_waiting = true
	_show_current()
	await finished

func _show_current() -> void:
	if _index >= _lines.size():
		visible = false
		_waiting = false
		finished.emit()
		return
	label.text = str(_lines[_index])

func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		visible = false
		_waiting = false
		finished.emit()
	else:
		_show_current()
