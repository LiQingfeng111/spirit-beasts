## 回复地砖 H
extends Area2D
var _cd: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body)

func _process(d: float) -> void:
	if _cd > 0.0:
		_cd -= d

func _on_body(body: Node) -> void:
	if _cd > 0.0:
		return
	if not body.is_in_group("player"):
		return
	_cd = 2.0
	GameState.heal_party()
	GameState.set_flag("used_heal_tile", true)
	GameState.toast("宝可梦恢复了精神！")
	GameState.request_autosave("heal")
	AudioBus.play_sfx("notice")
