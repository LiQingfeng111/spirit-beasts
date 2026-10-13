## JSON 地图传送：切 map_id（延迟切换 + 冷却，避免传不进/来回弹）
extends Area2D

@export var target_map_id: String = ""
@export var target_cell: Vector2i = Vector2i(5, 5)
@export var prompt: String = "出口"

var _used: bool = false

func _ready() -> void:
	monitoring = true
	monitorable = true
	collision_layer = 1
	collision_mask = 1
	body_entered.connect(_on_body)

func _on_body(body: Node) -> void:
	if _used:
		return
	if target_map_id == "":
		return
	if not body.is_in_group("player"):
		return
	if not GameState.can_warp():
		return
	if GameState.encounter_locked:
		return
	_used = true
	# 先冻结玩家，防止同一帧多次触发
	if body.has_method("set"):
		body.set("frozen", true)
	GameState.go_to_map(target_map_id, target_cell)
