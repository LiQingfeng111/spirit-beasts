## 踩上自动切图（旧场景用）
extends Area2D

@export var target_scene: String = ""
@export var spawn_position: Vector2 = Vector2(200, 200)
@export var prompt: String = "出口"

var _used: bool = false

func _ready() -> void:
	monitoring = true
	collision_layer = 1
	collision_mask = 1
	body_entered.connect(_on_body)

func _on_body(body: Node) -> void:
	if _used:
		return
	if not body.is_in_group("player"):
		return
	if target_scene == "":
		return
	if not GameState.can_warp():
		return
	_used = true
	if body.has_method("set"):
		body.set("frozen", true)
	GameState.return_position = spawn_position
	GameState.current_map = target_scene
	GameState.warp_lock_until = Time.get_ticks_msec() + 700
	get_tree().call_deferred("change_scene_to_file", target_scene)
