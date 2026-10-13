## 种族数据
class_name SpeciesData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var element: String = "normal"
@export var element2: String = ""
@export var base_hp: int = 40
@export var base_atk: int = 40
@export var base_def: int = 40
@export var base_spa: int = 40
@export var base_spd: int = 40
@export var base_spe: int = 40
@export var front_texture: Texture2D
@export var back_texture: Texture2D
@export var icon_texture: Texture2D
@export var move_ids: PackedStringArray = []
@export var learnset: Dictionary = {}
@export var catch_rate: float = 0.35
@export var exp_yield: int = 40
@export var description: String = ""
@export var evolve_to: String = ""
@export var evolve_level: int = 0
@export var evolve_method: String = ""
@export var evolve_item: String = ""
## 多进化路径：[{to, method, level, item, note}, ...]
@export var evolutions: Array = []
@export var sprite_id: int = 0
@export var dex_num: int = 0
@export var region: String = ""
@export var category: String = ""
@export var is_legendary: bool = false

var _textures_loaded: bool = false

func ensure_textures() -> void:
	if _textures_loaded:
		return
	_textures_loaded = true
	if sprite_id <= 0 and id == "":
		return
	if front_texture == null:
		front_texture = DataDB.load_poke_texture("front", sprite_id, id)
	if back_texture == null:
		back_texture = DataDB.load_poke_texture("back", sprite_id, id)
		# 不要用正面顶替背面，战斗我方需要背面照
	if icon_texture == null:
		icon_texture = DataDB.load_poke_texture("icon", sprite_id, id)
		if icon_texture == null:
			icon_texture = front_texture
