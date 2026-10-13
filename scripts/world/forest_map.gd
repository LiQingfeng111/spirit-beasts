## 翠绿森林：草系/虫系为主
extends Node2D

const COLS := 40.0
const ROWS := 36.0

func _ready() -> void:
	MapCommon.add_rect(self, Vector2.ZERO, Vector2(COLS * 16, ROWS * 16), Color(0.18, 0.45, 0.22), -10)
	MapCommon.add_border(self, COLS, ROWS, Color(0.08, 0.2, 0.08))
	MapCommon.add_rect(self, MapCommon.cell(18, 2), Vector2(3 * 16, 32 * 16), Color(0.45, 0.55, 0.3), -8)
	for y in range(4, 30, 3):
		for x in [4, 8, 12, 26, 30, 34]:
			var tex := "res://assets/graphics/obj_green_tree.png"
			if (x + y) % 2 == 0:
				tex = "res://assets/graphics/obj_teal_tree.png"
			MapCommon.add_sprite_obj(self, tex, MapCommon.cell(x, y), 0.42, true)
	for p in [Vector2(16, 10), Vector2(22, 14), Vector2(15, 20), Vector2(24, 22)]:
		MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_green_tree_bushy.png", MapCommon.cell(p.x, p.y), 0.4, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_ruin_pillar.png", MapCommon.cell(20, 16), 0.45, true)
	MapCommon.add_sprite_obj(self, "res://assets/graphics/obj_arena_plant.png", MapCommon.cell(20, 12), 0.3, false)
	MapCommon.make_grass_patch(self, 14, 8, 17, 14,
		PackedStringArray(["caterpie", "weedle", "pidgey", "oddish", "paras", "kakuna"]), 4, 10, 0.18, Color(0.1, 0.35, 0.12, 0.9))
	MapCommon.make_grass_patch(self, 22, 18, 26, 26,
		PackedStringArray(["metapod", "ivysaur", "venonat", "oddish", "gastly"]), 6, 12, 0.16)
	MapCommon.make_npc(self, "res://assets/graphics/char_young_girl.png", Vector2(19, 8), {
		"npc_name": "研究员",
		"lines": PackedStringArray([
			"森林深处有强大的草系与虫系宝可梦。",
			"妙蛙种子会进化成妙蛙草，再变成妙蛙花！"
		])
	})
	MapCommon.make_warp(self, Vector2(19, 34), "res://scenes/world/town.tscn", Vector2(240, 64), "↓ 回晨曦镇", Color(0.6, 0.5, 0.2, 0.8))
	# no world title
