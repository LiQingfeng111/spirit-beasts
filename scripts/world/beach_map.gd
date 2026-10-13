## 暖沙海滩：水/火混杂
extends Node2D

const COLS := 42.0
const ROWS := 30.0

func _ready() -> void:
	MapCommon.add_rect(self, Vector2.ZERO, Vector2(COLS * 16, ROWS * 16), Color(0.86, 0.78, 0.52), -10)
	MapCommon.add_rect(self, MapCommon.cell(0, 20), Vector2(COLS * 16, 10 * 16), Color(0.25, 0.55, 0.85), -9)
	MapCommon.add_border(self, COLS, ROWS, Color(0.55, 0.45, 0.25))
	MapCommon.add_rect(self, MapCommon.cell(18, 1), Vector2(3 * 16, 18 * 16), Color(0.9, 0.82, 0.55), -8)
	for x in [5, 10, 28, 34, 38]:
		MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_palm.png", MapCommon.cell(x, 8), 0.45, true)
	for x in [6, 14, 30]:
		MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_palm.png", MapCommon.cell(x, 14), 0.4, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_arena_water.png", MapCommon.cell(20, 16), 0.3, false)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_house_small_alt.png", MapCommon.cell(8, 6), 0.28, true)
	MapCommon.make_grass_patch(self, 12, 10, 16, 16,
		PackedStringArray(["squirtle", "seel", "magikarp", "pidgey", "growlithe"]), 4, 10, 0.16, Color(0.7, 0.65, 0.3, 0.75))
	MapCommon.make_grass_patch(self, 24, 11, 30, 17,
		PackedStringArray(["seel", "wartortle", "tentacool", "charmander", "psyduck"]), 6, 12, 0.15, Color(0.65, 0.6, 0.28, 0.75))
	MapCommon.make_npc(self, "res://assets/graphics/char_water_boss.png", Vector2(20, 12), {
		"npc_name": "冲浪客",
		"lines": PackedStringArray([
			"海滩上的小海豹和杰尼龟超可爱！",
			"听说鲤鱼王虽然弱，但很有缘分……"
		])
	})
	MapCommon.make_warp(self, Vector2(19, 2), "res://scenes/world/town.tscn", Vector2(240, 480), "↑ 回晨曦镇", Color(0.5, 0.7, 0.3, 0.8))
	# no world title
