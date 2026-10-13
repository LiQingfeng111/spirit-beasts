## 世界地图虚线箭头指引：精确指向下一传送格 / 目标点
extends Node2D

var _pulse: float = 0.0

func _ready() -> void:
	z_index = 80
	add_to_group("path_guide")
	set_process(true)

func _process(delta: float) -> void:
	_pulse += delta
	if not GameState.nav_active:
		visible = false
		return
	if get_tree().get_first_node_in_group("player") == null:
		visible = false
		return
	# 每帧根据玩家位置刷新最近出口，箭头更跟手
	if Engine.get_process_frames() % 8 == 0:
		GameState.refresh_navigation_target()
	visible = true
	queue_redraw()

func _draw() -> void:
	if not GameState.nav_active:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var from_g: Vector2 = (player as Node2D).global_position + Vector2(0, -12)
	var to_g: Vector2 = GameState.nav_target_pos
	if to_g == Vector2.ZERO:
		# 无目标时朝屏幕上方示意
		to_g = from_g + Vector2(0, -80)
	var from := to_local(from_g)
	var to := to_local(to_g)
	var dist := from.distance_to(to)
	# 已非常接近目标：画地面光圈，不再拉长箭头
	if dist < 22.0:
		var r := 14.0 + sin(_pulse * 5.0) * 3.0
		draw_arc(to, r, 0.0, TAU, 28, Color(1.0, 0.9, 0.25, 0.95), 2.4, true)
		draw_circle(to, 3.5, Color(1.0, 0.85, 0.2, 0.85))
		return
	_draw_dashed_arrow(from, to, Color(1.0, 0.82, 0.15, 0.98))
	# 目标点脉冲环
	var rr := 10.0 + sin(_pulse * 4.2) * 2.5
	draw_arc(to, rr, 0.0, TAU, 24, Color(1.0, 0.95, 0.35, 0.9), 2.2, true)
	draw_circle(to, 3.0, Color(1.0, 0.5, 0.15, 0.9))

func _draw_dashed_arrow(from: Vector2, to: Vector2, col: Color) -> void:
	var delta := to - from
	var dist := delta.length()
	if dist < 4.0:
		return
	var dir := delta / dist
	var normal := Vector2(-dir.y, dir.x)
	var dash := 12.0
	var gap := 6.0
	var t := fmod(_pulse * 36.0, dash + gap)
	var d := -t
	while d < dist - 16.0:
		var a := from + dir * maxf(0.0, d)
		var b := from + dir * mini(dist - 16.0, d + dash)
		if a.distance_to(b) > 0.5:
			draw_line(a, b, col, 3.0, true)
			draw_line(a + normal * 1.2, b + normal * 1.2, Color(col.r, col.g, col.b, 0.2), 1.2, true)
		d += dash + gap
	# 箭头头部更大更醒目
	var tip := to
	var left := tip - dir * 14.0 + normal * 8.0
	var right := tip - dir * 14.0 - normal * 8.0
	draw_colored_polygon(PackedVector2Array([tip, left, right]), col)
	# 根部小圆，标明起点
	draw_circle(from, 2.5, Color(col.r, col.g, col.b, 0.7))
