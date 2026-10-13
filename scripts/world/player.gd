## 玩家控制（四向行走图）
extends CharacterBody2D

@export var speed: float = 90.0
@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_ray: RayCast2D = $InteractRay

const SHEET := "res://assets/graphics/char_player_sheet.png"
const FALLBACK := "res://assets/graphics/player.png"
## 目标显示高度（与 NPC 接近，约 1.5 tile）
const TARGET_H := 24.0

var facing: Vector2 = Vector2.DOWN
var frozen: bool = false
var _walk_phase: float = 0.0
var _dir_row: int = 0  # 0下 1左 2右 3上
var _sheet_ok: bool = false
var _surf_notified: bool = false
var _on_water: bool = false

func _ready() -> void:
	add_to_group("player")
	_setup_sprite()
	_apply_dir_frame(0)

func _setup_sprite() -> void:
	if sprite == null:
		return
	var path := SHEET if ResourceLoader.exists(SHEET) else FALLBACK
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	_sheet_ok = sprite.texture != null and sprite.texture.get_width() >= 256
	if _sheet_ok:
		# 512x512 → 4x4 格（列=走帧，行=方向）
		sprite.hframes = 4
		sprite.vframes = 4
	else:
		sprite.hframes = 1
		sprite.vframes = 1
	sprite.centered = true
	sprite.flip_h = false
	# 按纹理单帧高度缩放到 TARGET_H，避免比 NPC 巨大
	var frame_h: float = 128.0
	if sprite.texture:
		frame_h = float(sprite.texture.get_height()) / float(maxi(1, sprite.vframes))
	var s: float = TARGET_H / maxf(1.0, frame_h)
	s = clampf(s, 0.12, 0.22)
	sprite.scale = Vector2(s, s)
	# 脚底略偏下，贴近地砖
	sprite.position = Vector2(0, -2)

func _physics_process(delta: float) -> void:
	if frozen or GameState.encounter_locked:
		velocity = Vector2.ZERO
		_apply_dir_frame(0)
		return
	if _ui_blocking():
		velocity = Vector2.ZERO
		_apply_dir_frame(0)
		return

	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		facing = dir.normalized()
		_update_dir_row()
		interact_ray.target_position = facing * 20.0
		_walk_phase += delta * 8.0
		var step: int = int(_walk_phase) % 4
		# 走帧：0 1 2 1 循环更自然
		var cycle: Array = [0, 1, 2, 1]
		_apply_dir_frame(cycle[step])
	else:
		_walk_phase = 0.0
		_apply_dir_frame(0)

	_update_surf_collision()
	velocity = dir * speed
	move_and_slide()
	_check_water_feedback()
	var ms := GameState.map_pixel_size
	if ms.x > 0.0 and ms.y > 0.0:
		global_position.x = clampf(global_position.x, 12.0, ms.x - 12.0)
		global_position.y = clampf(global_position.y, 12.0, ms.y - 12.0)
	# 进战已锁定站位时不要每帧覆盖，否则出战点会漂
	if not GameState.lock_pre_battle_pos:
		GameState.return_position = global_position
	# Y 排序，与装饰物一致
	z_index = int(clamp(global_position.y / 4.0, 2.0, 200.0))

	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("menu"):
		var menu := get_tree().get_first_node_in_group("pause_menu")
		if menu and menu.has_method("open_menu"):
			menu.open_menu()

func _unhandled_input(event: InputEvent) -> void:
	if _ui_blocking():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_P:
			var dexui := get_tree().get_first_node_in_group("dex_ui")
			if dexui and dexui.has_method("open_ui"):
				dexui.open_ui()
				get_viewport().set_input_as_handled()

func _ui_blocking() -> bool:
	for g in ["dialogue_box", "pause_menu", "starter_picker", "box_ui", "world_map_ui", "dex_ui", "bag_ui", "party_ui", "hero_ui", "distribution_ui"]:
		var n := get_tree().get_first_node_in_group(g)
		if n and n.visible:
			return true
	var act := get_tree().get_first_node_in_group("activity_ui")
	if act and act.has_node("GiftModal") and act.get_node("GiftModal").visible:
		return true
	return false

func _update_dir_row() -> void:
	# 以主轴决定朝向
	if absf(facing.x) > absf(facing.y):
		_dir_row = 2 if facing.x > 0.0 else 1  # 右 / 左
	else:
		_dir_row = 0 if facing.y > 0.0 else 3  # 下 / 上

func _apply_dir_frame(walk_col: int) -> void:
	if sprite == null:
		return
	if not _sheet_ok:
		# 单图：仅左右翻转
		sprite.flip_h = facing.x < 0.0 and absf(facing.x) >= absf(facing.y)
		sprite.frame = 0
		return
	sprite.flip_h = false
	var col: int = clampi(walk_col, 0, maxi(0, sprite.hframes - 1))
	var row: int = clampi(_dir_row, 0, maxi(0, sprite.vframes - 1))
	sprite.frame = row * sprite.hframes + col

func _try_interact() -> void:
	interact_ray.force_raycast_update()
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if _invoke_interact(col):
			return
	var best: Node = null
	var best_d := 28.0
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Node2D:
			var d: float = global_position.distance_to((n as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = n
	if best:
		_invoke_interact(best)

func _invoke_interact(col: Object) -> bool:
	var node: Node = col as Node
	if node == null:
		return false
	if node.has_method("on_interact"):
		node.call("on_interact", self)
		return true
	if node.get_parent() and node.get_parent().has_method("on_interact"):
		node.get_parent().call("on_interact", self)
		return true
	return false


func _update_surf_collision() -> void:
	## layer1=地形墙/NPC；layer2=水面
	## 可冲浪：只撞墙；不可冲浪：水面也挡
	if GameState.party_can_surf():
		collision_mask = 1
	else:
		collision_mask = 1 | 2


func _check_water_feedback() -> void:
	var water_hit := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c == null:
			continue
		var col := c.get_collider()
		if col != null and (col.is_in_group("water_tile") or int(col.collision_layer) & 2):
			water_hit = true
			break
	if water_hit and not GameState.party_can_surf():
		if Engine.get_process_frames() % 45 == 0:
			GameState.toast("水面无法步行。带上水系/飞行系精灵即可冲浪过海！")
	# 在水上且可冲浪：提示一次 + 轻微染色
	var pos := global_position
	var space := get_world_2d().direct_space_state
	var pq := PhysicsPointQueryParameters2D.new()
	pq.position = pos
	pq.collision_mask = 2
	pq.collide_with_areas = false
	pq.collide_with_bodies = true
	var hits := space.intersect_point(pq, 4)
	_on_water = hits.size() > 0 and GameState.party_can_surf()
	if sprite:
		if _on_water:
			sprite.modulate = Color(0.75, 0.9, 1.15, 1.0)
			if not _surf_notified:
				_surf_notified = true
				GameState.toast("冲浪！水系/飞行精灵载你驶过水面")
		else:
			sprite.modulate = Color.WHITE
