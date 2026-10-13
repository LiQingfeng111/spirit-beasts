## 草丛：踩上去有概率遇敌
extends Area2D

@export var encounter_rate: float = 0.14
@export var species_table: PackedStringArray = ["caterpie", "oddish", "pidgey", "seel", "growlithe"]
@export var min_level: int = 3
@export var max_level: int = 8

var _cooldown: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta

func _on_body_entered(body: Node) -> void:
	if _cooldown > 0.0:
		return
	if not body.is_in_group("player"):
		return
	if not GameState.get_flag("got_starter"):
		return
	if not GameState.has_usable_mon():
		return
	if randf() > encounter_rate:
		return
	_cooldown = 1.5
	GameState.return_position = body.global_position
	GameState.current_map = get_tree().current_scene.scene_file_path
	var sid: String = species_table[randi_range(0, species_table.size() - 1)]
	var lv := randi_range(min_level, max_level)
	GameState.start_wild_battle(sid, lv)
